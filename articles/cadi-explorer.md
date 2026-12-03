# Rebuilding the CADI diet explorer with DietView

DietView grew out of a diet explorer built for the southern Gulf of
St. Lawrence: a static website, the CADI explorer, where a reader picks
one of the fish predators of the September bottom-trawl survey and sees
its diet as a sunburst, by period, size class or year, with the
digestion bias next to it. That site was written by hand around one
dataset. This article rebuilds it with the package functions only, on
the same data, which ship with DietView as `sgsl_diet` and
`sgsl_lineage`.

**[Open the explorer built by this
article](https://sosthenea.github.io/DietView/cadi-explorer/index.md)**
(an HTML file of a few MB; it opens in any browser).

The code below is the code that built it. The chunks that prepare the
data and draw single figures run when this page is built; the chunk that
writes the whole explorer is shown but not run here, because it takes a
minute and fetches photos online. The same code is kept as a script in
the package sources, `data-raw/cadi_explorer.R`.

## What the explorer shows, and which function makes it

| In the explorer | DietView |
|----|----|
| Home page: one card per predator, with stomachs, records and length range | `dv_build_html(length_col = )` |
| Identification card: photo, description, credits | [`dv_species_card_assets()`](https://sosthenea.github.io/DietView/reference/dv_species_card_assets.md), called by `dv_build_html(photo_source = )` |
| Diet sunburst, kingdom to species, unidentified material in white | [`dv_tree()`](https://sosthenea.github.io/DietView/reference/dv_tree.md), [`dv_sunburst()`](https://sosthenea.github.io/DietView/reference/dv_sunburst.md) |
| Currencies: distinct items, occurrence, weight | `bands = c("count", "occurrence", "weight")` |
| Panels by period, size class, length bin or year | `dv_spec(covariates = )`, `strata =` |
| Length bins within periods | `cross = list(c("size_bin", "period"))` |
| One color per taxon across all panels | [`dv_palette_tree()`](https://sosthenea.github.io/DietView/reference/dv_palette_tree.md), applied by [`dv_build_html()`](https://sosthenea.github.io/DietView/reference/dv_build_html.md) |
| Digestion bias: finest identified rank by digestion level | [`dv_digestion_diagnostic()`](https://sosthenea.github.io/DietView/reference/dv_digestion_diagnostic.md) |
| Per-predator length bins | [`dv_size_bins()`](https://sosthenea.github.io/DietView/reference/dv_size_bins.md) |

Two features of the hand-built site are not reproduced. The package
dashboard is in English only (the CADI site had French names and
descriptions), and it has no URL sharing of the current selection.
Everything else is there, and the explorer is now rebuilt by one
function call each time the data change.

One thing is deliberately different. The hand-built site sized its
weight view with the predator’s estimated weight (`pred_weight_est` in
the source table), repeated on every prey record of a stomach. Here the
weight view uses the prey weight, `prey_weight_g`, so the weight shares
are shares of prey biomass. The predator weight is kept in the data as
`weight_est_g`, as a predator variable.

## The data, and what to keep

``` r

library(DietView)

d0 <- sgsl_diet
phylum <- sgsl_lineage$phylum[match(d0$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
dat <- d0[d0$item_type != "plants_algae" & !phylum %in% "Nematoda", ]
```

| step | records | stomachs |
|:---|---:|---:|
| `sgsl_diet` as shipped | 42,126 | 15,854 |
| drop plants, algae and foraminifera (`item_type == "plants_algae"`) | 41,426 | 15,799 |
| drop phylum Nematoda (mostly parasites) | 40,538 | 15,733 |

The survey data hold stomachs with at least one prey; empty stomachs
were not kept. The explorer therefore describes the diet of fish that
had eaten, and it shows no vacuity and no frequency of occurrence over
all stomachs examined. The ICES case study shows how to add both when
the empty stomachs are known.

## Length bins, predator by predator

The CADI explorer used 10 cm bins by default and merged the bins that
held too few fish for fifteen predators. The same rules, with
[`dv_size_bins()`](https://sosthenea.github.io/DietView/reference/dv_size_bins.md):

``` r

default_breaks <- seq(0, 100, by = 10)
custom_breaks <- list(
  "Atlantic cod"              = c(0, 10, 20, 30, 40, 50, 60, 70, 100),
  "Alewife"                   = c(0, 20, 30, 40, 50, 60, 70, 80, 90, 100),
  "American plaice"           = c(0, 10, 20, 30, 40, 60, 70, 80, 90, 100),
  "Atlantic mackerel"         = c(0, 20, 30, 40, 50, 60, 70, 80, 90, 100),
  "Atlantic spiny lumpsucker" = c(0, 12),
  "Dusky snailfish"           = c(0, 10, 20, 40, 50, 60, 70, 80, 90, 100),
  "Greenland cod"             = c(0, 20, 30, 40, 60, 70, 80, 90, 100),
  "Greenland halibut"         = c(0, 10, 20, 30, 40, 50, 70, 80, 90, 100),
  "Laval's eelpout"           = c(0, 20, 30, 40, 50, 70, 80, 90, 100),
  "Marlin-spike grenadier"    = c(0, 10, 20, 40, 50, 60, 70, 80, 90, 100),
  "Sea raven"                 = c(0, 10, 20, 30, 60, 70, 80, 90, 100),
  "Shorthorn sculpin"         = c(0, 20, 30, 40, 50, 60, 70, 80, 90, 100),
  "Snakeblenny"               = c(0, 20, 30, 50, 60, 70, 80, 90, 100),
  "Vahl's eelpout"            = c(0, 10, 20, 30, 50, 60, 70, 80, 90, 100),
  "Winter flounder"           = c(0, 10, 20, 30, 50, 60, 70, 80, 90, 100)
)
dat$size_bin <- NA_character_
for (p in unique(dat$predator_common)) {
  br <- custom_breaks[[p]]
  if (is.null(br)) br <- default_breaks
  i <- dat$predator_common == p
  dat$size_bin[i] <- as.character(dv_size_bins(dat$length_cm[i], br))
}
c(records_without_bin = sum(is.na(dat$size_bin)),
  of_which_length_missing = sum(is.na(dat$size_bin) & is.na(dat$length_cm)))
#>     records_without_bin of_which_length_missing 
#>                     124                     124
```

Every length falls inside its predator’s breaks; the records without a
bin are fish whose length was not recorded. The data also carry
`size_class`, which splits each predator into juveniles and adults at
its length at maturity.

## Declare and prepare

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
  covariates     = c("period", "size_class", "size_bin", "year", "area")
)
prep <- dv_prepare(dat, spec, taxonomy = "table", lineage = sgsl_lineage,
                   verbose = FALSE)
prep
#> <dietview_prep>
#>   records   : 40538 
#>   stomachs  : 15733 
#>   predators : 40 
#>   ranks     : kingdom > phylum > class > order > family > genus > species 
#>   covariates: period, size_class, size_bin, year, area 
#>   source    : table
```

## The home page

The explorer opens on one card per predator. The numbers on the cards
are those of
[`dv_summary()`](https://sosthenea.github.io/DietView/reference/dv_summary.md):

``` r

s <- dv_summary(prep)
s <- s[order(-s$n_stomachs), ]
head(s, 10)
#>        predator_common n_stomachs n_records n_taxa records_per_stomach
#> 1         Atlantic cod       2539     11328    156                4.46
#> 2      American plaice       1389      2681    163                1.93
#> 3  Yellowtail flounder        723      2476    105                3.42
#> 4         Thorny skate        715      2608     98                3.65
#> 5              Capelin        609       767     26                1.26
#> 6        Daubed shanny        582      1013     39                1.74
#> 7    Moustache sculpin        527       994     64                1.89
#> 8     Longhorn sculpin        515      1163     92                2.26
#> 9      Winter flounder        501      1412    104                2.82
#> 10          White hake        478      1186     82                2.48
#>    total_weight
#> 1   20273.58689
#> 2    1705.98697
#> 3     461.12920
#> 4    2637.30761
#> 5      85.58546
#> 6      27.22120
#> 7      62.33090
#> 8    1582.35678
#> 9     623.29860
#> 10   5495.01960
```

4 of the 40 predators have fewer than 100 stomachs. Their pages are
worth having, because a rare predator is often the one nobody has looked
at, but their panels by length bin rest on few fish; each panel of the
explorer prints its stomach count.

## One predator, as on its page

A predator’s page shows the same tree in each currency, then one panel
per level of each covariate. For Atlantic cod, the weight band by
period:

``` r

pal <- dv_palette_tree(dv_tree(prep))   # one color per taxon, for every panel
cod <- prep$data[prep$data$predator_common == "Atlantic cod", ]
panel <- function(p) {
  x <- cod[cod$period == p, ]
  dv_sunburst(dv_build_tree(x, prep$ranks, weight_col = spec$weight),
              mode = "weight", colors = pal, title = paste("Atlantic cod,", p),
              subtitle = paste(length(unique(x$stomach_id)),
                               "stomachs; share of prey weight"))
}
panel("2004-2006")
```

``` r

panel("2018-2019")
```

The article on covariates reads these two panels in detail, and shows
that part of the difference between them is a difference in cod size.

## The digestion tab

``` r

dg <- dv_digestion_diagnostic(prep, by = "predator_common")
cod_dg <- dg[dg$predator_common == "Atlantic cod", ]
round(xtabs(p_records ~ finest_rank + digestion, data = cod_dg), 1)
#>             digestion
#> finest_rank  1 undigested 2 slight 3 intermediate 4 advanced not recorded
#>   Kingdom             0.0      0.0            0.0        0.0          0.0
#>   Phylum              1.2      0.8            2.1       30.5          5.5
#>   Class               8.4      9.3           25.1       40.2         41.8
#>   Order              13.5     21.9           20.2       19.9         15.4
#>   Family             15.5     25.2           28.2        5.8         18.7
#>   Genus               7.7      6.6            4.3        0.6          3.3
#>   Species            52.8     35.9           20.1        3.0         15.4
#>   Unresolved          0.9      0.3            0.0        0.0          0.0
```

The explorer shows this table for the selected predator, pooled or split
by a covariate. The vignette “Identification depth and digestion”
explains how to read it.

## Writing the explorer

One call writes the whole site: 40 predator pages plus a page that pools
them, three bands, four covariates, length bins crossed with periods,
and a card with a photo for each predator.

``` r

dv_build_html(
  prep,
  output       = "cadi-explorer/index.html",
  title        = "Taxonomic Prey Trees Explorer: southern Gulf of St. Lawrence",
  strata       = c("period", "size_class", "size_bin", "year"),
  cross        = list(c("size_bin", "period")),
  bands        = c("count", "occurrence", "weight"),
  length_col   = "length_cm",
  photo_source = c("inaturalist", "wikipedia"),   # openly licensed photos, with credits
  image_dir    = "cadi-explorer-images",   # keep the photos between builds
  self_contained = FALSE                   # plotly.js in a lib/ folder next to the page
)
```

`photo_source` looks each predator up by its Latin name on iNaturalist,
then, when iNaturalist has no photo under an accepted license, on
Wikimedia Commons. Only photos under CC0, CC BY or CC BY-SA are kept;
each card credits the photographer and links to the photo. A predator
with no acceptable photo gets a card without one. With
`self_contained = FALSE` the page loads plotly.js from a `lib/` folder
next to it, so the folder is what you publish. With the default
`self_contained = TRUE` you get one file to email or archive instead.

To publish the explorer, copy the folder to any web server, GitLab or
GitHub Pages, or an intranet share; there is nothing to run on the
server.
[`dv_deploy()`](https://sosthenea.github.io/DietView/reference/dv_deploy.md)
writes it into a folder of your choice in one step. For your own
exploration, `run_dietview(prep)` opens the same views in a Shiny app.

## What to say when you share it

- The data source: the September bottom-trawl survey of the southern
  Gulf of St. Lawrence, Fisheries and Oceans Canada (see
  [`?sgsl_diet`](https://sosthenea.github.io/DietView/reference/sgsl_diet.md)
  for the citation).
- What was removed before the explorer was built: plants, algae and
  foraminifera, and nematodes.
- The weight currency is prey wet weight.
- Each panel prints its number of stomachs; small panels are shown, not
  hidden.
