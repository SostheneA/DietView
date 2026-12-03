# The interactive Shiny explorer

The [Shiny](https://shiny.posit.co/) explorer lets you examine a
prepared diet dataset before selecting the figures and summaries to
report. Launch it with
[`run_dietview()`](https://sosthenea.github.io/DietView/reference/run_dietview.md)
in an interactive R session. The examples in this guide are displayed
but not run during vignette building; the app requires `shiny` and uses
`DT` for its data table.

``` r

install.packages(c("shiny", "DT"))
```

``` r

library(DietView)

# the southern Gulf of St. Lawrence survey data that ship with the package (see ?sgsl_diet)
# drop plants, algae and foraminifera (incidental) and nematodes (mostly parasites)
phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]

spec <- dv_spec(
  predator       = "predator_common",
  predator_latin = "predator_latin",
  stomach        = "stomach_id",
  prey_id        = "prey_aphia_id",
  prey_name      = "prey_name",
  weight         = "prey_weight_g",
  count          = "prey_count",
  digestion      = "digestion_label",
  covariates     = c("period", "size_class", "area")
)
prep <- dv_prepare(dat, spec, taxonomy = "table", lineage = sgsl_lineage,
                   verbose = FALSE)

run_dietview(prep)
```

The data are the stomach contents of the September bottom-trawl survey
of the southern Gulf of St. Lawrence (Fisheries and Oceans Canada): 40
fish predators sampled in 2004-2006 and 2018-2019. The app opens on all
predators pooled; pick “Atlantic cod” and facet by `period`, then cross
with `size_class`, for a first comparison. `size_class` splits each
predator into juveniles and adults at its length at maturity; for finer
length classes, add a column before
[`dv_prepare()`](https://sosthenea.github.io/DietView/reference/dv_prepare.md)
and declare it, as in the article on covariates:

``` r

cod <- dat[dat$predator_common == "Atlantic cod", ]
cod$size_bin <- dv_size_bins(cod$length_cm, breaks = c(0, 20, 35, 50, 100))
spec_cod <- dv_spec(predator = "predator_common", stomach = "stomach_id",
                    prey_id = "prey_aphia_id", prey_name = "prey_name",
                    weight = "prey_weight_g", count = "prey_count",
                    digestion = "digestion_label",
                    covariates = c("period", "area", "size_bin"))
run_dietview(dv_prepare(cod, spec_cod, taxonomy = "table",
                        lineage = sgsl_lineage, verbose = FALSE))
```

A few cod have no recorded length, so their records have no `size_bin`.
By default the app leaves them out of the panels when you facet by
`size_bin` (they stay in the unfaceted view);
`run_dietview(prep, na_strata = "show")` draws them in a separate “NA”
panel instead, as `dv_build_html(na_strata = "show")` does in the
dashboard. That `NA` is a missing stratum, not an unidentified prey.

`run_dietview(prep, currency = "numbers")` sizes the record view by the
number of individuals (`prey_count`) instead of the number of records.
Every record of the survey data has a count, so the view then shows the
share of prey individuals; prey eaten in large numbers, such as
copepods, grow in it.

## What the app offers

- a predator selector, with “(all predators)” to pool every predator;
- a choice of what sizes the wedges: prey records (% of all records),
  weight (% of total weight) or the number of distinct prey items;
- a reporting-resolution selector: the full hierarchy, or rare prey
  merged up their lineage with
  [`dv_aggregate_threshold()`](https://sosthenea.github.io/DietView/reference/dv_aggregate_threshold.md)
  in one of its three variants (pooled; pooled cross-predator, with a
  minimum number of predators; per predator), with the threshold as a
  number of stomachs;
- a covariate to facet by, which draws one sunburst per level, and a
  second covariate to cross with the first, which draws one sunburst per
  combination;
- a rank selector for the tables.

The tabs show the sunburst, the rank table (shares of records and weight
at the chosen rank, unidentified rows included), the frequency of
occurrence at that rank
([`dv_fo_table()`](https://sosthenea.github.io/DietView/reference/dv_fo_table.md))
and, when the spec declares a digestion column, the digestion diagnostic
([`dv_digestion_diagnostic()`](https://sosthenea.github.io/DietView/reference/dv_digestion_diagnostic.md)).

Pooled aggregations are computed on all predators before one is
selected, so a category means the same thing in every predator’s view.
Per-predator aggregation counts stomachs within each predator, so its
categories differ between predators.

## Reproducing a view

The **Reproduce** tab shows the R script that rebuilds the current view,
as written by
[`dv_script()`](https://sosthenea.github.io/DietView/reference/dv_script.md),
and offers the script, the prepared data it reads (`dietview_prep.rds`)
and the current tables (CSV) as downloads. The script uses exported
functions only, so it runs without the app, and its header records the
date, the DietView and R versions, the taxonomy source, the reporting
resolution and the column specification. The same script can be written
without the app:

``` r

s <- dv_script(prep, predator = "Atlantic cod", mode = "weight",
               aggregation = list(threshold = 8, scope = "pooled"))
s
```

## The app or the dashboard?

Use the app to explore on your own machine. Use
[`dv_build_html()`](https://sosthenea.github.io/DietView/reference/dv_build_html.md)
or
[`dv_deploy()`](https://sosthenea.github.io/DietView/reference/dv_deploy.md)
to write a single HTML file that you can archive, email or put on a web
server, and that the reader opens without R.
