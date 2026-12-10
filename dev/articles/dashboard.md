# Building a self-contained diet dashboard

The
[`dv_export_dashboard()`](https://sosthenea.github.io/DietView/dev/reference/dv_export_dashboard.md)
function creates a dashboard that can be opened in a browser without an
R session. Its landing page lists the predators and their sample sizes,
with length ranges when available. Each predator has figures for the
selected measures, including prey-record shares and recorded mass. You
can compare groups using declared covariates and, where appropriate,
cross two grouping variables. A distinct-item view is available with
`bands = "count"`.

The data are the stomach contents of the September bottom-trawl survey
of the southern Gulf of St. Lawrence (Fisheries and Oceans Canada; see
[`?sgsl_diet`](https://sosthenea.github.io/DietView/dev/reference/sgsl_diet.md)).
The preparation chunks run; the chunks that write HTML files are shown
but not run, because a dashboard of this size takes a while to build.

## Preparing the data

The set-up is the one used in every vignette, restricted here to the
four predators with the most stomachs, so that each page has enough
stomachs per panel:

``` r

library(DietView)

# drop plants, algae and foraminifera (incidental) and nematodes (mostly parasites)
phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]

top <- c("Atlantic cod", "American plaice", "Yellowtail flounder", "Thorny skate")
dat <- dat[dat$predator_common %in% top, ]
```

### Length classes, predator by predator

Diets change with predator size, so length is the first stratum most
people want. One set of length classes does not fit four predators of
different sizes: a 25 cm yellowtail flounder is a mid-sized adult, a 25
cm cod a young fish. [`cut()`](https://rdrr.io/r/base/cut.html) makes
length classes from breaks you choose, so give each predator its own:

``` r

tapply(dat$length_cm, dat$predator_common, range, na.rm = TRUE)
#> $`American plaice`
#> [1]  3 50
#> 
#> $`Atlantic cod`
#> [1]  4 98
#> 
#> $`Thorny skate`
#> [1]  8.7 56.0
#> 
#> $`Yellowtail flounder`
#> [1] 12 34

breaks <- list(
  "Atlantic cod"        = c(0, 20, 30, 40, 50, 100),
  "American plaice"     = c(0, 20, 25, 30, 55),
  "Yellowtail flounder" = c(0, 20, 25, 35),
  "Thorny skate"        = c(0, 20, 30, 40, 60)
)
dat$length_class <- NA_character_
for (p in names(breaks)) {
  i <- dat$predator_common == p
  dat$length_class[i] <- as.character(cut(dat$length_cm[i], breaks[[p]],
                                          right = FALSE, include.lowest = TRUE))
}
```

Check the number of stomachs per class before you build anything; a
sunburst from a handful of stomachs is not worth drawing:

``` r

stom <- unique(dat[, c("stomach_id", "predator_common", "length_class",
                       "period", "area")])
lapply(split(stom$length_class, stom$predator_common), table, useNA = "ifany")
#> $`American plaice`
#> 
#>  [0,20) [20,25) [25,30) [30,55]    <NA> 
#>     317     375     390     304       3 
#> 
#> $`Atlantic cod`
#> 
#>   [0,20)  [20,30)  [30,40)  [40,50) [50,100]     <NA> 
#>      195      477      617      842      392       16 
#> 
#> $`Thorny skate`
#> 
#>  [0,20) [20,30) [30,40) [40,60]    <NA> 
#>     253     226     109     122       5 
#> 
#> $`Yellowtail flounder`
#> 
#>  [0,20) [20,25) [25,35] 
#>     177     326     220
```

The breaks above were chosen so that every class holds about a hundred
stomachs or more. Move them, or merge classes, where your data are
thinner. A few fish have no length; they appear as an `NA` class and
still count in the other panels.

### Period and area

The other two strata are the survey period and the area of the southern
Gulf. They are not balanced:

``` r

table(stom$predator_common, stom$period)
#>                      
#>                       2004-2006 2018-2019
#>   American plaice           951       438
#>   Atlantic cod             2096       443
#>   Thorny skate              579       136
#>   Yellowtail flounder       529       194
table(stom$predator_common, stom$area)
#>                      
#>                       Baie des Chaleurs Central Magdalen Shallows
#>   American plaice                    73      64              1184
#>   Atlantic cod                       99     153              2237
#>   Thorny skate                        0     298               416
#>   Yellowtail flounder                 4      12               637
#>                      
#>                       Northumberland
#>   American plaice                 68
#>   Atlantic cod                    50
#>   Thorny skate                     1
#>   Yellowtail flounder             70
```

Most stomachs (83%) come from the Magdalen Shallows. Thorny skate were
hardly sampled in Baie des Chaleurs or the Northumberland Strait, and
yellowtail flounder hardly in Baie des Chaleurs or the central Gulf. The
dashboard omits empty strata, so the skate page simply has fewer area
panels; panels with a handful of stomachs still appear, with their
count. On the global page, which pools the four predators, a comparison
across areas is also a comparison of whichever predators were sampled
there. The same goes for length: the global page puts every predator’s
class with the same label in one panel (`[0, 20)` holds small cod,
plaice, flounder and skate), so read length on the predator pages.

``` r

spec <- dv_spec(
  predator       = "predator_common",
  predator_latin = "predator_latin",
  stomach        = "stomach_id",
  prey_id        = "prey_aphia_id",
  prey_name      = "prey_name",
  weight         = "prey_weight_g",
  count          = "prey_count",
  digestion      = "digestion_label",
  covariates     = c("period", "area", "length_class")
)
prep <- dv_prepare(dat, spec, taxonomy = "table", lineage = sgsl_lineage,
                   verbose = FALSE)
prep
#> <dietview_prep>
#>   records   : 19093 
#>   stomachs  : 5366 
#>   predators : 4 
#>   ranks     : kingdom > phylum > class > order > family > genus > species 
#>   covariates: period, area, length_class 
#>   source    : table
```

## The simplest dashboard

Name the output file yourself. By default the build stays offline, so
the cards have no photo:

``` r

dv_export_dashboard(prep, output = file.path(tempdir(), "diet_dashboard.html"))
```

## Stratifying each band by covariates

`strata` picks the covariates that get their own row of sunbursts in
every band. `cross` adds crossed rows: `cross = list(c(inner, outer))`
gives one row per level of `outer`, with one sunburst per level of
`inner` in that row.

``` r

dv_export_dashboard(
  prep,
  output = file.path(tempdir(), "diet_dashboard.html"),
  strata = c("period", "area", "length_class"),
  cross  = list(c("length_class", "period")),   # length classes within periods
  bands  = c("count", "occurrence", "weight"),
  length_col = "length_cm"
)
```

In `bands`, `"count"` is the distinct prey items band, `"occurrence"`
the prey records band and `"weight"` the weight band. Crossing
multiplies the number of panels: five cod length classes in two periods
give up to ten sunbursts per band, and some of them rest on few stomachs
(see `stom` above). Each panel prints its stomach count; read it before
the sunburst. With these four predators and this crossing, the file
holds several hundred sunbursts. They are stored as data and drawn the
first time a predator’s tab is opened, so the file stays small: a
dashboard of all 40 survey predators with three strata weighs a few MB,
most of it the plotly.js library, and builds in seconds. With
`self_contained = FALSE`, plotly.js goes to a `lib` folder next to the
file instead, and the HTML itself is a few hundred kB.

To show individuals (%N) rather than records in the second band, add
`currency = "numbers"`. Prey that were not counted (fragments, digested
remains) count as one individual in `sgsl_diet`, a lower bound.

## Identification cards

Each predator card shows the common and Latin names (the
`predator_latin` column of the spec), the number of stomachs and, with
`length_col`, the length range, and can show a photo and a short
description. DietView looks for a photo in this order: a local file you
name in `species_info`, a local file in `image_dir` named after the
predator or its Latin name, then, if you ask for it, an openly licensed
photo from iNaturalist (`photo_source = "inaturalist"`) or from
Wikipedia and Wikimedia Commons (`photo_source = "wikipedia"`). The
photo is embedded in the HTML file, so the file stays complete on its
own. To control what is shown, supply your own description and photo:

``` r

info <- list(
  "Atlantic cod" = list(
    desc  = "Demersal gadid; in the southern Gulf it eats shrimps, crabs and fish.",
    photo = "images/atlantic_cod.jpg"
  )
)
dv_export_dashboard(prep, output = file.path(tempdir(), "diet_dashboard.html"),
              species_info = info, image_dir = "images")
```

To fill the cards from iNaturalist, the predators’ Latin names must be
in the spec; `sgsl_diet` has them in `predator_latin` (for example
*Gadus morhua*, *Hippoglossoides platessoides*). Then ask for that
source:

``` r

dv_export_dashboard(prep, output = file.path(tempdir(), "diet_dashboard.html"),
              strata = c("period", "area", "length_class"),
              length_col = "length_cm",
              photo_source = "inaturalist",
              image_dir = file.path(tempdir(), "dietview-images"))
```

This needs an internet connection. Only photos under CC0, CC BY or CC
BY-SA are used unless you widen `licenses`, and each card shows the
photographer and the license, linked to the photo’s page on iNaturalist.
Keep those credits: they are the condition under which the photos may be
reused. Check the credit line on each card before you share the file.

## Writing to a folder

To publish the dashboard, give `output` a path in the folder your web
platform serves.
[`dv_export_dashboard()`](https://sosthenea.github.io/DietView/dev/reference/dv_export_dashboard.md)
returns that path.

``` r

dir.create(file.path(tempdir(), "outputs"), showWarnings = FALSE)
dv_export_dashboard(prep, output = file.path(tempdir(), "outputs", "dietview_dashboard.html"),
              strata = c("period", "area", "length_class"),
              cross  = list(c("length_class", "period")),
              length_col = "length_cm")
```

The dashboard is a snapshot. It holds the data as they were when you
built it, opens in any browser and needs neither R nor an internet
connection. Say on the page, or next to it, where the data come from:
here the September bottom-trawl survey of the southern Gulf of
St. Lawrence, Fisheries and Oceans Canada.

## Exploring interactively: the Shiny app

[`run_dietview()`](https://sosthenea.github.io/DietView/dev/reference/run_dietview.md)
opens the same views in a Shiny app on your own machine: pick a
predator, size the wedges by records, weight or distinct prey items,
merge rare prey up their lineage with
[`dv_aggregate_rare_prey()`](https://sosthenea.github.io/DietView/dev/reference/dv_aggregate_rare_prey.md),
facet by one covariate or cross two, and read the rank table, the
frequency of occurrence (from
[`dv_foodweb()`](https://sosthenea.github.io/DietView/dev/reference/dv_foodweb.md))
and the digestion diagnostic at a chosen rank.

``` r

run_dietview(prep)                          # needs the 'shiny' package
run_dietview(prep, currency = "numbers")    # wedges sized by prey individuals
run_dietview(prep, na_strata = "show")      # an "NA" panel for missing strata
```

Its **Reproduce** tab writes an R script that rebuilds the current view
with exported functions only, and offers the script, the prepared data
it reads (`dietview_prep.rds`) and the current tables as downloads. Use
the app to explore; use
[`dv_export_dashboard()`](https://sosthenea.github.io/DietView/dev/reference/dv_export_dashboard.md)
for a file to archive, email or put on a web server, which the reader
opens without R.
