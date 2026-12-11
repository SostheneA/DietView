# Rebuilding the CADI diet explorer with DietView

[Case study 01
overview](https://sosthenea.github.io/DietView/dev/articles/stomach-content-analysis.md)
· [Quantitative ICES
workflow](https://sosthenea.github.io/DietView/dev/articles/stomach-content-ices.md)

DietView grew out of a diet explorer built for the southern Gulf of
St. Lawrence: a static website, the CADI explorer, where a reader picks
a fish predator of the September bottom-trawl survey and sees its diet
as a sunburst, by period, size class or year, with the digestion bias
and the food web next to it. That site was written by hand around one
dataset, with its own computations.

This article rebuilds it twice, from the same data (`sgsl_diet` and
`sgsl_lineage`, shipped with the package) and the same five commercial
predators:

1.  **[The package
    alone](https://sosthenea.github.io/DietView/dev/cadi-explorer-package/index.md)**:
    the dashboard that
    [`dv_export_dashboard()`](https://sosthenea.github.io/DietView/dev/reference/dv_export_dashboard.md)
    writes in one call, with no code of our own around it. This is what
    any user gets from DietView.
2.  **[The CADI
    explorer](https://sosthenea.github.io/DietView/dev/cadi-explorer/index.md)**:
    the CADI front end (bilingual, home cards, food web, digestion tab,
    R code under each view), with every number computed by DietView.
    This is what can be built on top of the package.

Open the two side by side: the diet shown for a predator is the same in
both, because it comes from the same `prep` and the same DietView trees.
What changes is the page around it.

## Five commercial predators

The survey sampled 40 fish species. The two explorers keep five
commercial ones, the most sampled: Atlantic cod, American plaice,
yellowtail flounder, winter flounder and white hake. The pages stay
light, and the example stays readable; removing the `commercial` line
rebuilds both on all 40 predators.

``` r

library(DietView)

d0 <- sgsl_diet
phylum <- sgsl_lineage$phylum[match(d0$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
d2 <- d0[d0$item_type != "plants_algae" & !phylum %in% "Nematoda", ]
commercial <- c("Atlantic cod", "American plaice", "Yellowtail flounder",
                "Winter flounder", "White hake")
dat <- d2[d2$predator_common %in% commercial, ]
```

| step | records | stomachs | predators |
|:---|---:|---:|---:|
| `sgsl_diet` as shipped | 42,126 | 15,854 | 40 |
| drop plants, algae and foraminifera (`item_type == "plants_algae"`) | 41,426 | 15,799 | 40 |
| drop phylum Nematoda (mostly parasites) | 40,538 | 15,733 | 40 |
| keep the five commercial predators | 19,083 | 5,630 | 5 |

The survey data hold stomachs with at least one prey; empty stomachs
were not kept. The explorers therefore describe the diet of fish that
had eaten, and frequency of occurrence is over the stomachs holding
prey.

## Length bins, predator by predator

The CADI explorer used 10 cm bins by default and merged the bins that
held too few fish. Three of the five predators had merged bins; the same
rules, with [`cut()`](https://rdrr.io/r/base/cut.html):

``` r

custom_breaks <- list(
  "Atlantic cod"    = c(0, 10, 20, 30, 40, 50, 60, 70, 100),
  "American plaice" = c(0, 10, 20, 30, 40, 60, 70, 80, 90, 100),
  "Winter flounder" = c(0, 10, 20, 30, 50, 60, 70, 80, 90, 100)
)
dat$size_bin <- NA_character_
for (p in unique(dat$predator_common)) {
  br <- custom_breaks[[p]]
  if (is.null(br)) br <- seq(0, 100, by = 10)
  i <- dat$predator_common == p
  dat$size_bin[i] <- as.character(cut(dat$length_cm[i], br, right = FALSE,
                                     include.lowest = TRUE))
}
dat$year <- as.character(dat$year)
c(records_without_bin = sum(is.na(dat$size_bin)),
  of_which_length_missing = sum(is.na(dat$size_bin) & is.na(dat$length_cm)))
#>     records_without_bin of_which_length_missing 
#>                      77                      77
```

Every length falls inside its predator’s breaks; the records without a
bin are fish whose length was not recorded. The data also carry
`size_class`, which splits each predator into juveniles and adults at
its length at maturity.

## Declare and prepare

This `prep` feeds both explorers.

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
                   gaps = "label", verbose = FALSE)
prep
#> <dietview_prep>
#>   records   : 19083 
#>   stomachs  : 5630 
#>   predators : 5 
#>   ranks     : kingdom > phylum > class > order > family > genus > species 
#>   covariates: period, size_class, size_bin, year, area 
#>   source    : table
```

`gaps = "label"` names the ranks that WoRMS does not define for a group
(for example the order of the polychaete family Maldanidae): they show
as a gray “Polychaeta (no order)” wedge, not as unidentified material,
which stays white.

## 1. What the package gives: `dv_export_dashboard()`

**[Open the package
explorer](https://sosthenea.github.io/DietView/dev/cadi-explorer-package/index.md)**

One call writes the whole dashboard:

``` r

dv_export_dashboard(
  prep,
  output       = "cadi-explorer-package/index.html",
  title        = "Diet of five commercial fish: southern Gulf of St. Lawrence",
  strata       = c("period", "size_class", "size_bin", "year", "area"),
  cross        = list(c("size_bin", "period")),
  bands        = c("count", "occurrence", "weight"),
  length_col   = "length_cm",
  photo_source = c("inaturalist", "wikipedia"),
  licenses     = c("cc0", "cc-by", "cc-by-sa", "cc-by-nc", "cc-by-nc-sa"),
  self_contained = FALSE
)
```

What the page holds, with no code beyond that call:

- a landing grid of predator cards, searchable and sortable: stomach
  count, length range and Latin name, photo with its author and license,
  and a short description;
- one tab per predator, with three bands of sunbursts (distinct prey
  items, prey records, prey weight);
- in each band, the pooled sunburst, then one row per covariate (period,
  size class, length bin, year, area), then length bins crossed with
  period;
- the stomach count of every panel, and one color per taxon on every
  panel.

Colors: the CADI app’s colors, DietView’s default: one flat d3 color per
taxon at every rank
([`dv_palette()`](https://sosthenea.github.io/DietView/dev/reference/dv_palette.md));
unidentified material stays white and lineage gaps light gray.

The page needs no server: it opens from the disk, works offline, and
with the default `self_contained = TRUE` it is a single file to email or
archive. It is the shortest path from a diet table to something a
colleague can browse, and it runs the same way on any dataset that
[`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md)
accepts.

## 2. What you can build on it: the CADI explorer

**[Open the CADI
explorer](https://sosthenea.github.io/DietView/dev/cadi-explorer/index.md)**
(English and French)

The CADI explorer keeps its own front end, but it no longer computes
anything itself: a script calls DietView and writes the results as JSON,
and the page reads them. Each part of the page maps to a DietView
function:

| In the explorer | DietView |
|----|----|
| Home: one card per predator, with stomachs and length range per period | [`dv_summary()`](https://sosthenea.github.io/DietView/dev/reference/dv_summary.md) |
| Identification card: photo, description, credits | [`dv_species_card_assets()`](https://sosthenea.github.io/DietView/dev/reference/dv_species_card_assets.md) |
| Diet sunbursts, kingdom to species, unidentified material in white, lineage gaps in gray | [`dv_build_tree()`](https://sosthenea.github.io/DietView/dev/reference/dv_build_tree.md), `dv_prepare(gaps = "label")` |
| Currencies: distinct items, occurrence, number, weight | `dv_build_tree(weight_col = , count_col = )` |
| Panels by period, area, size class, length bin or year, and two covariates crossed | `dv_spec(covariates = )` |
| Within-rank importance table, with CSV export | [`dv_rank_table()`](https://sosthenea.github.io/DietView/dev/reference/dv_rank_table.md) |
| Colors: one flat color per taxon, the same on every page | [`dv_palette()`](https://sosthenea.github.io/DietView/dev/reference/dv_palette.md) |
| Digestion bias: finest identified rank by digestion level | [`dv_digestion_diagnostic()`](https://sosthenea.github.io/DietView/dev/reference/dv_digestion_diagnostic.md) |
| Food web: predator x prey shares at any rank, as heatmap, sankey, network… | [`dv_build_tree()`](https://sosthenea.github.io/DietView/dev/reference/dv_build_tree.md) and [`dv_rank_table()`](https://sosthenea.github.io/DietView/dev/reference/dv_rank_table.md) per predator |
| Length bins, predator by predator | [`cut()`](https://rdrr.io/r/base/cut.html) |
| “Reproduce this view in R”, under each view | the calls for the current selection |

What it adds to the package dashboard is the page, not the analysis: a
bilingual interface with French vernacular names, a home page by period,
a choice of currency and covariates on screen, the importance table, the
digestion tab, the food web across predators, and the R code that
reproduces each view.

The browser redraws the sunbursts and the importance table from the prey
records, so that a reader can switch currency and covariates without a
server. It does so with a JavaScript port of
[`dv_build_tree()`](https://sosthenea.github.io/DietView/dev/reference/dv_build_tree.md);
at each build, a check compares its tables with
[`dv_rank_table()`](https://sosthenea.github.io/DietView/dev/reference/dv_rank_table.md)
and
[`dv_digestion_diagnostic()`](https://sosthenea.github.io/DietView/dev/reference/dv_digestion_diagnostic.md)
for every predator and every rank, and they must agree.

Four things differ from the hand-built CADI site, on purpose:

- **Weight is prey weight.** The hand-built site sized its weight view
  with the predator’s estimated weight (`pred_weight_est` in the source
  table), repeated on every prey record of a stomach. Here it is the
  prey wet weight, `prey_weight_g`, so the weight shares are shares of
  prey biomass.
- **Plants, algae, foraminifera and nematodes are removed**, as in every
  DietView article.
- **Lineage gaps are labeled**, as described above.
- **Photos are openly licensed.** Each predator photo comes from
  iNaturalist or Wikimedia Commons under a Creative Commons license,
  with its credit on the card; photos under “all rights reserved” are
  not used.

### The home page

The cards of the home page give the numbers of
[`dv_summary()`](https://sosthenea.github.io/DietView/dev/reference/dv_summary.md):

``` r

s <- dv_summary(prep)
s[order(-s$n_stomachs), ]
#>       predator_common n_stomachs n_records n_taxa records_per_stomach
#> 1        Atlantic cod       2539     11328    156                4.46
#> 2     American plaice       1389      2681    163                1.93
#> 3 Yellowtail flounder        723      2476    105                3.42
#> 4     Winter flounder        501      1412    104                2.82
#> 5          White hake        478      1186     82                2.48
#>   total_weight weight_coverage count_coverage
#> 1   20273.5869             100            100
#> 2    1705.9870             100            100
#> 3     461.1292             100            100
#> 4     623.2986             100            100
#> 5    5495.0196             100            100
```

### One predator, as on its page

A predator’s page shows the same tree in each currency, then one panel
per level of each covariate. For Atlantic cod, the weight band by period
(the same panels are in the weight band of the package explorer):

``` r

pal <- dv_palette(dv_tree(prep)$label)   # one color per taxon, for every panel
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

Part of the difference between the two panels is a difference in cod
size:
[`dv_size_diet()`](https://sosthenea.github.io/DietView/dev/reference/dv_size_diet.md)
shows the diet by length class.

### The digestion tab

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

## How the two explorers are built

Both are folders of static files, and their sources are in the package
repository, in `data-raw/cadi_explorer/` (they are not part of the
installed package):

| File | Role |
|----|----|
| `build_package.R` | explorer 1: the cleaning, [`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md) and [`dv_export_dashboard()`](https://sosthenea.github.io/DietView/dev/reference/dv_export_dashboard.md) |
| `export_sgsl.R` | explorer 2: the same cleaning and [`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md), then every DietView call above, written to JSON |
| `write_page.R` | explorer 2: writes the page skeleton (`index.html`) from R with htmltools |
| `app.js`, `app.css`, `dietview.js` | explorer 2: the CADI front end and its browser engine |
| `fr_names.csv` | explorer 2: French vernacular names of the Gulf taxa, from the CADI app |
| `check_engine.mjs` | explorer 2: compares the browser engine with DietView, predator by predator |
| `build.R` | explorer 2: runs everything and writes the site |

From the root of the package sources:

``` r

# explorer 1 -> pkgdown/assets/cadi-explorer-package/
source("data-raw/cadi_explorer/build_package.R")
# explorer 2 -> pkgdown/assets/cadi-explorer/
source("data-raw/cadi_explorer/build.R")
```

``` bash
# explorer 2: the browser engine against DietView (needs Node.js)
node data-raw/cadi_explorer/check_engine.mjs pkgdown/assets/cadi-explorer data-raw/cadi_explorer/r_reference.json
# preview
python3 -m http.server -d pkgdown/assets/cadi-explorer 8000
```

pkgdown copies both folders to the root of the site. To publish them
elsewhere, copy them to any web server, GitLab or GitHub Pages, or an
intranet share: there is nothing to run on the server. The CADI explorer
reads its data with `fetch()`, so it has to be served; opening its
`index.html` from the disk does not work. The package explorer has no
such limit.

|  | Package explorer | CADI explorer |
|----|----|----|
| Code to write | one call | an export script and a front end |
| Output | one HTML file (or one file and a `lib` folder) | a folder of HTML, JS, CSS and JSON |
| Opens from the disk | yes | no, it has to be served |
| Diet sunbursts by covariate, cards with photos | yes | yes |
| Currency and covariates chosen on screen | no, all panels are drawn | yes |
| Importance table, digestion tab, food web | no (in R: [`dv_rank_table()`](https://sosthenea.github.io/DietView/dev/reference/dv_rank_table.md), [`dv_digestion_diagnostic()`](https://sosthenea.github.io/DietView/dev/reference/dv_digestion_diagnostic.md)) | yes |
| French interface | no | yes |
| Other datasets | any [`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md) output | change the cleaning and [`dv_spec()`](https://sosthenea.github.io/DietView/dev/reference/dv_spec.md) in `export_sgsl.R` |

## What to say when you share them

- The data source: the September bottom-trawl survey of the southern
  Gulf of St. Lawrence, Fisheries and Oceans Canada (see
  [`?sgsl_diet`](https://sosthenea.github.io/DietView/dev/reference/sgsl_diet.md)
  for the citation).
- What was kept: five commercial predators; plants, algae, foraminifera
  and nematodes removed.
- The weight currency is prey wet weight.
- Each panel prints its number of stomachs; small panels are shown, not
  hidden.
- Each photo keeps its credit and license.
