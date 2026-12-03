# DietView <img src="man/figures/logo.png" align="right" height="130" alt="DietView logo" />

<!-- badges: start -->
[![R-CMD-check](https://github.com/SostheneA/DietView/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/SostheneA/DietView/actions/workflows/R-CMD-check.yaml)
[![pkgdown](https://github.com/SostheneA/DietView/actions/workflows/pkgdown.yaml/badge.svg)](https://sosthenea.github.io/DietView/)
[![Lifecycle: experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
[![License: MIT](https://img.shields.io/badge/license-MIT-green.svg)](https://opensource.org/licenses/MIT)
<!-- badges: end -->

> Interactive, hierarchical visualization of predator diet data

**What did the predator eat, at every taxonomic rank, without discarding what
could not be identified?**

A stomach may hold a shrimp identified to species, a fish fragment identified
only as a teleost, and material nobody could identify. DietView keeps all of it.
It places each prey record in its taxonomic lineage, shows the diet at every
rank from kingdom to species with the unidentified material as an explicit
category, and shows how identification and digestion shape what can be said
about predator-prey links.

From the same table it answers the questions of diet studies: who eats whom
(the predator x prey food web), how much two diets overlap, how a diet changes
as the predator grows, how each prey ranks by frequency of occurrence,
numbers, weight, %IRI or %PSIRI, and how deep the identification goes. The
results can be shared as a standalone HTML dashboard. The same workflow reads
diets from scat DNA and from prey remains in scats and pellets. See the
[documentation site](https://sosthenea.github.io/DietView/) for worked
examples.

## Table of contents

- [Overview](#overview)
- [Documentation](#documentation)
- [Installation](#installation)
- [Basic use](#basic-use)
- [The explicit-NA philosophy](#the-explicit-na-philosophy)
- [Function reference](#function-reference)
- [Input format](#input-format)
- [Beyond stomach contents](#beyond-stomach-contents)
- [Getting help](#getting-help)
- [Citation](#citation)
- [Related work](#related-work)

## Overview

DietView starts with a long table: one row for each recorded prey category
within a sampling unit. A specification describes the columns, leaving the
original data unchanged. The package provides:

- **taxonomy on demand**: resolve prey against WoRMS by AphiaID
  (preferred) or name, following unaccepted names to their valid
  AphiaID, with exact matching first, then WoRMS TAXAMATCH for
  misspellings, and a provenance log to review; resolve terrestrial and
  freshwater prey against the GBIF Backbone with the same rules; or join
  a lineage table for a fully offline, reproducible run;
- **within-rank importance** in two currencies (prey records and
  weight), where every taxonomic rank sums to 100 % and unidentified
  prey is an explicit **NA** category rather than a dropped row;
- **predator-prey relationships**: the predator x prey food web at any
  rank in four currencies (`dv_foodweb()`), diet overlap between
  predators or strata with Schoener's or Pianka's index (`dv_overlap()`),
  diet by predator size class (`dv_size_diet()`), and %IRI and %PSIRI
  (`dv_iri()`);
- **covariate stratification** by any user-declared columns (period,
  year, size class, length bins, region, …), plus helpers to derive
  periods and length bins;
- an **identification-resolution diagnostic**: the finest rank each
  record reaches, by predator, method or any covariate, and by digestion
  stage, to show how identification degrades with digestion;
- **diets from other evidence**: wide sample-by-taxon tables (ASV/OTU
  tables, counts of prey remains) and pipeline lineage strings (QIIME 2, SILVA,
  MIDORI, BOLD) come in with
  [`dv_from_wide()`](https://sosthenea.github.io/DietView/reference/dv_from_wide.html)
  and
  [`dv_parse_lineage()`](https://sosthenea.github.io/DietView/reference/dv_parse_lineage.html);
  sequence reads are declared as such and summarized as relative read
  abundance (RRA);
- **interactive sunbursts** (plotly), with one flat color per taxon kept
  the same in every panel, so strata can be compared at a glance;
- three **outputs**: a [Shiny](https://shiny.posit.co/) explorer, a
  self-contained HTML dashboard (searchable, sortable predator cards,
  with optional ID photos from iNaturalist or Wikimedia Commons, each
  credited with its author and license), or plain plotly figures;
- **exploration & reproducible aggregation**: sample summaries,
  prey-accumulation curves for sampling sufficiency, classical per-rank
  frequency of occurrence, threshold-based aggregation that collapses
  rare prey upward to a reproducible resolution (pooled, cross-predator,
  and per-predator), and a stomach by prey matrix export for multivariate diet analysis.

The package ships real data to learn on. `sgsl_diet` holds 42,126 prey
records from 15,854 stomachs of 40 fish species caught during the September
bottom-trawl survey of the southern Gulf of St. Lawrence by Fisheries and
Oceans Canada (2004-2006 and 2018-2019), with its frozen WoRMS
classification `sgsl_lineage`; most vignettes use it. See
[`?sgsl_diet`](https://sosthenea.github.io/DietView/reference/sgsl_diet.html).
The package also ships `ices_diet` (9,639 prey
records from 4,231 stomachs of 22 fish species, North Sea,
Skagerrak-Kattegat and Baltic Sea, 2020-2024), `ices_stomachs` (every
sampled stomach, empty ones included) and `ices_lineage` (their frozen
WoRMS classification). Source: ICES Stomach Content Database, ICES,
Copenhagen; extract distributed with the R package stomachr (Lindmark
2026). See
[`?ices_diet`](https://sosthenea.github.io/DietView/reference/ices_diet.html).
For DNA-based diet, it also ships `salish_seal_dna`, the metabarcoding
diet of 4,625 harbour seal scats from the Salish Sea (Thomas et
al. 2022, *Scientific Data*, CC0), with its frozen WoRMS lineage
`salish_seal_lineage`.

## Documentation

### Complete workflows by data type

The southern Gulf of St. Lawrence and ICES stomach-content examples and the
Salish Sea harbour seal example use real data. The ASV and
morphological-remains examples use simulated data to illustrate complete
workflows. DNA detections and relative read abundance (RRA) describe molecular
observations of a diet, not consumed biomass.

| Type of input | Complete worked example | Source |
|---|---|---|
| Fish stomach contents | [Southern Gulf of St. Lawrence: the CADI explorer](https://sosthenea.github.io/DietView/articles/cadi-explorer.html) | Real data (DFO) |
| Fish stomach contents, with empty stomachs | [ICES case study](https://sosthenea.github.io/DietView/articles/case-study-ices.html) | Real, public data |
| Scat metabarcoding | [Salish Sea harbour seal DNA](https://sosthenea.github.io/DietView/articles/case-study-dna-seals.html) | Published data |
| Raw ASV / OTU counts | [ASV-to-RRA pipeline](https://sosthenea.github.io/DietView/articles/case-study-asv-pipeline.html) | Simulated |
| Pellets, scats, regurgitates | [Morphological prey remains](https://sosthenea.github.io/DietView/articles/case-study-morphological-remains.html) | Simulated |

Start with the [workflow selection and reporting guide](https://sosthenea.github.io/DietView/articles/reporting-by-data-type.html) to choose a sampling unit, denominator, taxonomic rank and defensible measure.


All guides and case studies are available on the
[documentation site](https://sosthenea.github.io/DietView/). Examples using
published data are identified as such, and simulated exercises are labelled
throughout. Their tables and figures are generated from the data specified in
each vignette.

### Start here

|  | Article | What it covers |
|----|----|----|
| 1 | [Getting started](https://sosthenea.github.io/DietView/articles/getting-started.html) | the whole pipeline, end to end, offline |
| 2 | [Data model & input contract](https://sosthenea.github.io/DietView/articles/data-model.html) | one row per prey record; mapping your columns |

### Case studies on stomach contents

|  | Article | What it covers |
|----|----|----|
| 3 | [Rebuilding the CADI diet explorer](https://sosthenea.github.io/DietView/articles/cadi-explorer.html) | five commercial fish of the southern Gulf of St. Lawrence, as two explorers: what `dv_build_html()` gives in one call ([open it](https://sosthenea.github.io/DietView/cadi-explorer-package/)) and a full website built on DietView ([open it](https://sosthenea.github.io/DietView/cadi-explorer/)) |
| 4 | [Case study: a complete analysis of public ICES stomach data](https://sosthenea.github.io/DietView/articles/case-study-ices.html) | a full worked analysis of the bundled ICES data, from the raw records to figures and a dashboard |

### Core concepts

|  | Article | What it covers |
|----|----|----|
| 5 | [Within-rank importance & explicit NA](https://sosthenea.github.io/DietView/articles/within-rank-na.html) | why each rank sums to 100 %, NA included |
| 6 | [Covariate stratification](https://sosthenea.github.io/DietView/articles/covariates.html) | periods, size bins, and crossing two covariates |
| 7 | [Digestion identification bias](https://sosthenea.github.io/DietView/articles/digestion.html) | how identification degrades with digestion |
| 8 | [WoRMS taxonomy](https://sosthenea.github.io/DietView/articles/taxonomy-worms.html) | matching, provenance, and reviewing fuzzy hits |
| 8b | [Beyond stomachs](https://sosthenea.github.io/DietView/articles/other-data.html) | diets from scat DNA (harbour seals), RRA, ASV tables, prey remains, GBIF |
| 9 | [Predator-prey relationships](https://sosthenea.github.io/DietView/articles/predator-prey.html) | food web, diet overlap, diet by size class, %IRI and %PSIRI |
| 9b | [Exploring & aggregating diet data](https://sosthenea.github.io/DietView/articles/exploration.html) | sample summary, prey-accumulation, true %FO, threshold aggregation, stomach x prey matrix |
| 10 | [A known diet](https://sosthenea.github.io/DietView/articles/known-diet.html) | a simulated survey: what keeping or dropping unidentified prey does |

### Outputs and extension

|  | Article | What it covers |
|----|----|----|
| 11 | [Self-contained dashboard](https://sosthenea.github.io/DietView/articles/dashboard.html) | bands, strata, crossed rows, one file to ship |
| 12 | [Species identification cards](https://sosthenea.github.io/DietView/articles/species-cards.html) | photos from iNaturalist, licenses and credits, offline mode |
| 13 | [Interactive Shiny explorer](https://sosthenea.github.io/DietView/articles/shiny-app.html) | pooled or per-predator, faceted and crossed |
| 14 | [Adapting DietView to your survey](https://sosthenea.github.io/DietView/articles/extending.html) | custom ranks, colors, offline taxonomy |

> ### 📘 Technical reference: the package companion
>
> The full narrative of **what DietView contains and why**: design
> principles, architecture, data structures, and every function with its
> internal logic. Distinct from the journal article (which argues *why*
> the package matters) and from the [function
> reference](https://sosthenea.github.io/DietView/reference/index.html)
> (the API).
>
> **[Read it
> online](https://sosthenea.github.io/DietView/articles/technical-reference.html)**
> · **[Download the
> PDF](https://sosthenea.github.io/DietView/DietView-technical-reference.pdf)**

## Installation

Install DietView from GitHub:

``` r

# install.packages("pak")
pak::pak("SostheneA/DietView")
```

Optional features need a few more packages: `worrms` (WoRMS taxonomy)
and `shiny` + `DT` (interactive app). GBIF taxonomy needs no extra
package, only internet access. The HTML dashboard needs neither
`rmarkdown` nor pandoc.

``` r

install.packages(c("worrms", "shiny", "DT"))
```

## Basic use

A minimal, fully offline workflow on the bundled ICES stomach data (a
long table of prey records plus a frozen lineage lookup, so no internet
is required):

``` r

library(DietView)

# 1. base long table: one row per prey record, NO taxonomy columns
#    (drop non-food items and nematodes, which are mostly parasites, not prey)
phylum <- ices_lineage$phylum[match(ices_diet$prey_aphia_id, ices_lineage$prey_aphia_id)]
dat <- ices_diet[ices_diet$item_type != "non_food" & !phylum %in% "Nematoda", ]

# 2. declare column roles once (nothing is hard-coded)
spec <- dv_spec(
  predator       = "predator_common",
  predator_latin = "predator_latin",
  stomach        = "stomach_id",
  prey_id        = "prey_aphia_id",
  prey_name      = "prey_name",
  weight         = "prey_weight_g",
  count          = "prey_count",
  digestion      = "digestion_label",
  covariates     = c("region", "year", "quarter")
)

# 3. attach taxonomy -- offline via a lineage table ...
prep <- dv_prepare(dat, spec, taxonomy = "table", lineage = ices_lineage,
                   verbose = FALSE)

#    ... or live from WoRMS (needs 'worrms' + internet; results are cached):
# prep <- dv_prepare(dat, spec, taxonomy = "worms")

# 4. metrics: within-rank importance (NA included; each rank sums to 100 %)
tree <- dv_tree(prep)
dv_rank_table(tree, "Class")

# 5. figures + digestion diagnostic, here for Atlantic cod
cod <- dv_prepare(dat[dat$predator_common == "Atlantic cod", ], spec,
                  taxonomy = "table", lineage = ices_lineage, verbose = FALSE)
dv_sunburst(dv_tree(cod), mode = "occurrence", title = "Atlantic cod")
dv_digestion_diagnostic(cod, by = "region")

# 6. explore, check sampling sufficiency, aggregate, and export
dv_summary(prep)                                  # stomachs, records, taxa per predator
dv_prey_accumulation(cod, permutations = 50, seed = 1)  # cumulative prey curve
dv_fo_table(cod, rank = "class")                  # classical per-rank %FO

agg  <- dv_aggregate_threshold(cod, threshold = 10)    # prey in < 10 stomachs move up a rank
m    <- dv_matrix(agg, currency = "occurrence")        # stomach x prey matrix

# 7. predator-prey relationships
dv_foodweb(prep, rank = "class", format = "matrix")  # who eats whom, % of prey weight
dv_overlap(prep, rank = "family")                    # Schoener's diet overlap
dv_iri(cod, rank = "family")                         # %IRI and %PSIRI

# 8. write a standalone HTML dashboard (one file, opens in any browser)
dv_build_html(cod, output = file.path(tempdir(), "cod_dashboard.html"),
              strata = c("region", "quarter"),
              length_col = "length_cm")

# or explore interactively
run_dietview(prep)
```

See [Getting started with
DietView](https://sosthenea.github.io/DietView/articles/getting-started.html)
for the rendered walk-through.

## The explicit-NA philosophy

Where identification stops, or WoRMS has no finer rank, DietView keeps
the deeper rank columns as `NA` and shows them as an explicit **“NA”**
category (white in the sunburst). Two consequences follow:

- within-rank percentages still sum to **100 %**, so nothing is quietly
  rebased onto the identified fraction only;
- identification gaps stay **visible** instead of being hidden inside a
  functional grouping.

The digestion diagnostic makes this concrete. On real surveys, records
identified to species become rarer as digestion advances, and more of
them stop at a coarse rank or stay unresolved; the diagnostic shows by
how much, instead of hiding it.

## Function reference

| Step | Functions |
|----|----|
| declare & validate | [`dv_spec()`](https://sosthenea.github.io/DietView/reference/dv_spec.html), [`dv_validate()`](https://sosthenea.github.io/DietView/reference/dv_validate.html) |
| other data shapes | [`dv_from_wide()`](https://sosthenea.github.io/DietView/reference/dv_from_wide.html), [`dv_parse_lineage()`](https://sosthenea.github.io/DietView/reference/dv_parse_lineage.html) |
| attach taxonomy | [`dv_prepare()`](https://sosthenea.github.io/DietView/reference/dv_prepare.html), [`dv_taxonomy_worms()`](https://sosthenea.github.io/DietView/reference/dv_taxonomy_worms.html), [`dv_taxonomy_gbif()`](https://sosthenea.github.io/DietView/reference/dv_taxonomy_gbif.html), [`dv_taxonomy_report()`](https://sosthenea.github.io/DietView/reference/dv_taxonomy_report.html), [`dv_lineage_check()`](https://sosthenea.github.io/DietView/reference/dv_lineage_check.html), [`dv_cache_clear()`](https://sosthenea.github.io/DietView/reference/dv_cache_clear.html) |
| covariates | [`dv_add_period()`](https://sosthenea.github.io/DietView/reference/dv_add_period.html), [`dv_size_bins()`](https://sosthenea.github.io/DietView/reference/dv_size_bins.html) |
| metrics | [`dv_tree()`](https://sosthenea.github.io/DietView/reference/dv_tree.html), [`dv_build_tree()`](https://sosthenea.github.io/DietView/reference/dv_build_tree.html), [`dv_rank_table()`](https://sosthenea.github.io/DietView/reference/dv_rank_table.html) |
| figures | [`dv_sunburst()`](https://sosthenea.github.io/DietView/reference/dv_sunburst.html), [`dv_palette()`](https://sosthenea.github.io/DietView/reference/dv_palette.html), [`dv_palette_tree()`](https://sosthenea.github.io/DietView/reference/dv_palette_tree.html) |
| predator-prey relationships | [`dv_foodweb()`](https://sosthenea.github.io/DietView/reference/dv_foodweb.html), [`dv_overlap()`](https://sosthenea.github.io/DietView/reference/dv_overlap.html), [`dv_size_diet()`](https://sosthenea.github.io/DietView/reference/dv_size_diet.html), [`dv_iri()`](https://sosthenea.github.io/DietView/reference/dv_iri.html) |
| identification resolution | [`dv_resolution()`](https://sosthenea.github.io/DietView/reference/dv_resolution.html), [`dv_digestion_diagnostic()`](https://sosthenea.github.io/DietView/reference/dv_digestion_diagnostic.html) |
| species cards | [`dv_species_card_assets()`](https://sosthenea.github.io/DietView/reference/dv_species_card_assets.html) |
| dashboards & app | [`dv_build_html()`](https://sosthenea.github.io/DietView/reference/dv_build_html.html), [`run_dietview()`](https://sosthenea.github.io/DietView/reference/run_dietview.html), [`dv_script()`](https://sosthenea.github.io/DietView/reference/dv_script.html) |
| explore & aggregate | [`dv_summary()`](https://sosthenea.github.io/DietView/reference/dv_summary.html), [`dv_prey_accumulation()`](https://sosthenea.github.io/DietView/reference/dv_prey_accumulation.html), [`dv_fo_table()`](https://sosthenea.github.io/DietView/reference/dv_fo_table.html), [`dv_aggregate_threshold()`](https://sosthenea.github.io/DietView/reference/dv_aggregate_threshold.html), [`dv_threshold_sweep()`](https://sosthenea.github.io/DietView/reference/dv_threshold_sweep.html), [`dv_matrix()`](https://sosthenea.github.io/DietView/reference/dv_matrix.html) |

## Input format

One row = **one prey record in one stomach**. Column names are free; you
map them to DietView roles once via
[`dv_spec()`](https://sosthenea.github.io/DietView/reference/dv_spec.html).
The bundled `ices_diet` table is in this format: one row per prey
record, with the stomach-level variables (predator, length, haul,
region, year, …) repeated on each row, and its lineage lookup is
`ices_lineage` (ICES Stomach Content Database, ICES, Copenhagen; extract
distributed with the R package stomachr, Lindmark 2026; see
[`?ices_diet`](https://sosthenea.github.io/DietView/reference/ices_diet.html)).
The data dictionary (`inst/extdata/dietview_data_dictionary.md`) also
documents the small 24-record example `dietview_example.csv` (base
table) and `dietview_example_lineage.csv` (lineage lookup), kept for
tests and quick checks of the mechanics.

## Beyond stomach contents

A diet can also be read from prey DNA in scats, or from hard remains in
scats, pellets and regurgitates. Each record is still a prey taxon in the
sampling unit of one predator; declare what the quantity is and what a unit
is, and every figure, table and dashboard follows:

``` r

# DNA metabarcoding of harbour seal scats (bundled, CC0)
spec <- dv_spec(predator = "predator", stomach = "sample_id",
                prey_name = "prey_label", weight = "diet_fraction",
                weight_type = "rra",            # relative read abundance, not mass
                unit_label = "scat",            # "scats", not "stomachs", everywhere
                covariates = c("season", "year", "site"))
seal <- dv_prepare(salish_seal_dna, spec, taxonomy = "table",
                   lineage = salish_seal_lineage)
dv_rank_table(dv_tree(seal), "Family")          # pct_w is the mean RRA
dv_resolution(seal, by = "lab")                 # where identification stops

# an ASV table straight from a pipeline
long <- dv_from_wide(asv_table, id_cols = c("asv", "taxonomy"), meta = samples,
                     collapse_by = "taxonomy")
long <- dv_parse_lineage(long, "taxonomy")      # "k__Animalia; p__..." -> rank columns

# terrestrial or freshwater prey
prep <- dv_prepare(dat, spec, taxonomy = "gbif", kingdom = "Animalia")
```

`weight_type = "reads"` gives the pooled share of reads instead.
Biomarker methods such as stable isotopes or fatty acids estimate source
contributions rather than identifying prey, and are out of scope. See
the article [Beyond
stomachs](https://sosthenea.github.io/DietView/articles/other-data.html).

## Getting help

For bugs or feature requests, please use the [issue
tracker](https://github.com/SostheneA/DietView/issues).

## Citation

``` r

citation("DietView")
```

## Related work

DietView describes diets and predator-prey links; it does not model diet
composition, fit selectivity or estimate consumption. It complements
multivariate diet analyses (for example with `vegan`), to which
[`dv_matrix()`](https://sosthenea.github.io/DietView/reference/dv_matrix.html)
hands a stomach x prey matrix, the WoRMS toolchain (`worrms`), metabarcoding
pipelines (QIIME 2, DADA2), whose outputs
[`dv_from_wide()`](https://sosthenea.github.io/DietView/reference/dv_from_wide.html)
and
[`dv_parse_lineage()`](https://sosthenea.github.io/DietView/reference/dv_parse_lineage.html)
read, and interactive graphics via `plotly` and `htmlwidgets`. The
sunburst and dashboard design follow the southern Gulf of St. Lawrence
(sGSL) diet dashboard it generalizes.
