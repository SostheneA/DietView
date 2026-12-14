# DietView

> Reproducible, resolution-aware analysis of predator stomach-content
> data

**From raw diet records, visual or DNA, to results that are clean,
comparable and traceable, at every taxonomic rank.**

A stomach may hold a shrimp identified to species, a fish fragment
identified only as a teleost, and material nobody could identify. A DNA
extract yields reads of the prey, but also of the predator, its
parasites and contaminants, and many reads stop at the genus because
several species match equally well. DietView turns both into the same
kind of table and keeps everything visible:

- it **harmonizes the names** against WoRMS or GBIF (synonyms followed,
  misspellings and homonyms flagged, every match logged for review), so
  visual and DNA identifications share one taxonomy;
- it **cleans sequence reads** in a fixed, logged order (negative
  controls, host DNA, contaminants, shallow samples, read thresholds);
- it **places each record in its lineage** and shows the diet at every
  rank, with the material not identified at a rank as an explicit
  category, and reports where identification stops;
- it **compares methods** applied to the same stomachs or scats (visual
  and DNA, two markers), with bootstrap intervals.

From the same table it answers the questions of diet studies: who eats
whom (the predator x prey food web), how much two diets overlap, how a
diet changes as the predator grows, how each prey ranks by frequency of
occurrence, numbers, weight or relative read abundance, and how deep the
identification goes. The interactive sunburst is one of its outputs; the
results can also be shared as a standalone HTML dashboard or explored in
a Shiny app. The same workflow reads stomach contents, DNA from stomachs
and scats, and prey remains in scats and pellets. See the [documentation
site](https://sosthenea.github.io/DietView/dev/) for worked examples.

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

DietView starts with a long table: one row for each recorded prey
category within a sampling unit. A specification describes the columns,
leaving the original data unchanged. The package provides:

- **taxonomy on demand**: resolve prey against WoRMS by AphiaID
  (preferred) or name, following unaccepted names to their valid
  AphiaID, with exact matching first, then WoRMS TAXAMATCH for
  misspellings, and a provenance log to review; resolve terrestrial and
  freshwater prey against the GBIF Backbone with the same rules; or join
  a lineage table for a fully offline, reproducible run;
- **within-rank importance** in records (or individuals) and in weight,
  where every taxonomic rank sums to 100 % and unidentified prey is an
  explicit **NA** category rather than a dropped row;
- **diet metrics with their uncertainty**: %FO, %N, %W, IRI and %PSIRI
  ([`dv_composition()`](https://sosthenea.github.io/DietView/dev/reference/dv_composition.md)),
  diet breadth
  ([`dv_diversity()`](https://sosthenea.github.io/DietView/dev/reference/dv_diversity.md)),
  sample adequacy
  ([`dv_accumulation()`](https://sosthenea.github.io/DietView/dev/reference/dv_accumulation.md)),
  the structure and turnover of predator-prey networks
  ([`dv_network_metrics()`](https://sosthenea.github.io/DietView/dev/reference/dv_network_metrics.md),
  [`dv_turnover()`](https://sosthenea.github.io/DietView/dev/reference/dv_turnover.md)),
  selectivity against an availability table you supply
  ([`dv_selectivity()`](https://sosthenea.github.io/DietView/dev/reference/dv_selectivity.md))
  and prey size
  ([`dv_prey_size()`](https://sosthenea.github.io/DietView/dev/reference/dv_prey_size.md)),
  each with bootstrap intervals on request and a record of how it was
  computed;
- **predator-prey relationships**: the predator x prey food web at any
  rank in four currencies
  ([`dv_foodweb()`](https://sosthenea.github.io/DietView/dev/reference/dv_foodweb.md)),
  diet overlap between predators or strata with Schoener’s, Pianka’s,
  Morisita-Horn’s or Jaccard’s index
  ([`dv_overlap()`](https://sosthenea.github.io/DietView/dev/reference/dv_overlap.md)),
  and diet by predator size class
  ([`dv_size_diet()`](https://sosthenea.github.io/DietView/dev/reference/dv_size_diet.md));
- **one data contract**: the quantity of each record is declared once
  (mass, volume, reads, RRA, proportions, or contributions estimated by
  a mixing model), each metric is computed only where it is meaningful
  for it, and a missing weight is never read as 0;
- **covariate stratification** by any user-declared columns (period,
  year, size class, length bins, region, …), plus helpers to derive
  periods and length bins;
- an **identification-resolution diagnostic**: the finest rank each
  record reaches, by predator, method or any covariate, and by digestion
  stage, to show how identification degrades with digestion;
- **diets from other evidence**: wide sample-by-taxon tables (ASV/OTU
  tables, counts of prey remains) and pipeline lineage strings (QIIME 2,
  SILVA, MIDORI, BOLD) come in with
  [`dv_wide_to_long()`](https://sosthenea.github.io/DietView/dev/reference/dv_wide_to_long.html)
  and
  [`dv_parse_lineage()`](https://sosthenea.github.io/DietView/dev/reference/dv_parse_lineage.html);
  sequence reads are declared as such and summarized as relative read
  abundance (RRA);
- **clean reads, then compare methods**: host DNA, parasites,
  contaminants and low-abundance reads are removed in a fixed, logged
  order
  ([`dv_filter_reads()`](https://sosthenea.github.io/DietView/dev/reference/dv_filter_reads.html)),
  and two methods applied to the same stomachs or scats (visual
  examination and DNA, hard parts and DNA) are compared unit by unit,
  within strata and with bootstrap intervals
  ([`dv_compare_methods()`](https://sosthenea.github.io/DietView/dev/reference/dv_compare_methods.html));
  proportions you computed yourself (a combination of several DNA
  markers) come in as they are, with a note on how they were made
  (`dv_spec(weight_type = "proportion", merge_note = )`);
- **interactive sunbursts** (plotly), with one flat color per taxon kept
  the same in every panel, so strata can be compared at a glance;
- three **outputs**: a [Shiny](https://shiny.posit.co/) explorer, a
  self-contained HTML dashboard (searchable, sortable predator cards,
  with optional ID photos from iNaturalist or Wikimedia Commons, each
  credited with its author and license), or plain plotly figures;
- **sample description & reproducible aggregation**: sample summaries,
  threshold-based aggregation that collapses rare prey upward to a
  reproducible resolution (pooled, cross-predator, and per-predator),
  and a stomach by prey matrix export for multivariate diet analysis.

The package ships real data to learn on. `sgsl_diet` holds 42,126 prey
records from 15,854 stomachs of 40 fish species caught during the
September bottom-trawl survey of the southern Gulf of St. Lawrence by
Fisheries and Oceans Canada (2004-2006 and 2018-2019), with its frozen
WoRMS classification `sgsl_lineage`; most vignettes use it. See
[`?sgsl_diet`](https://sosthenea.github.io/DietView/dev/reference/sgsl_diet.html).
The package also ships `ices_diet` (9,639 prey records from 4,231
stomachs of 22 fish species, North Sea, Skagerrak-Kattegat and Baltic
Sea, 2020-2024) and `ices_lineage` (their frozen WoRMS classification).
Source: ICES Stomach Content Database, ICES, Copenhagen; extract
distributed with the R package stomachr (Lindmark 2026). See
[`?ices_diet`](https://sosthenea.github.io/DietView/dev/reference/ices_diet.html).
For DNA-based diet, it also ships `salish_seal_dna`, the metabarcoding
diet of 4,625 harbour seal scats from the Salish Sea (Thomas et
al. 2022, *Scientific Data*, CC0), with its frozen WoRMS lineage
`salish_seal_lineage`. To compare methods, it ships `gsl_redfish_sca`
and `gsl_redfish_dna`: the same 185 beaked redfish stomachs of the
estuary and northern Gulf of St. Lawrence, examined by eye and by COI
DNA metabarcoding (Brown-Vuillemin et al. 2025, *Environmental DNA*,
CC0), with their frozen WoRMS lineage `gsl_redfish_lineage`.

## Documentation

### Complete workflows by data type

The southern Gulf of St. Lawrence and ICES stomach-content examples, the
northern Gulf redfish example and the Salish Sea harbour seal example
use real data. The ASV and morphological-remains examples use simulated
data to illustrate complete workflows. DNA detections and relative read
abundance (RRA) describe molecular observations of a diet, not consumed
biomass.

| Type of input | Complete worked example | Source |
|----|----|----|
| Fish stomach contents | [Southern Gulf of St. Lawrence: the CADI explorer](https://sosthenea.github.io/DietView/dev/articles/cadi-explorer.html) | Real data (DFO) |
| Fish stomach contents | [ICES case study](https://sosthenea.github.io/DietView/dev/articles/case-study-ices.html) | Real, public data |
| Same stomachs, visual and DNA | [Two methods, the same stomachs: redfish](https://sosthenea.github.io/DietView/dev/articles/case-study-redfish-methods.html) | Published data |
| Scat metabarcoding | [Salish Sea harbour seal DNA](https://sosthenea.github.io/DietView/dev/articles/case-study-dna-seals.html) | Published data |
| Raw ASV / OTU counts | [ASV-to-RRA pipeline](https://sosthenea.github.io/DietView/dev/articles/case-study-asv-pipeline.html) | Simulated |
| Pellets, scats, regurgitates | [Morphological prey remains](https://sosthenea.github.io/DietView/dev/articles/case-study-morphological-remains.html) | Simulated |

Start with the [workflow selection and reporting
guide](https://sosthenea.github.io/DietView/dev/articles/reporting-by-data-type.html)
to choose a sampling unit, denominator, taxonomic rank and defensible
measure, and see [which diet question, which DietView
tool](https://sosthenea.github.io/DietView/dev/articles/diet-methods-needs.html)
for the needs documented in published diet studies and what DietView
does not do.

All guides and case studies are available on the [documentation
site](https://sosthenea.github.io/DietView/dev/). Examples using
published data are identified as such, and simulated exercises are
labeled throughout. Their tables and figures are generated from the data
specified in each vignette.

### Start here

|  | Article | What it covers |
|----|----|----|
| 1 | [Getting started](https://sosthenea.github.io/DietView/dev/articles/getting-started.html) | the whole pipeline, end to end, offline |
| 2 | [Data model & input contract](https://sosthenea.github.io/DietView/dev/articles/data-model.html) | one row per prey record; mapping your columns |

### Case studies on stomach contents

|  | Article | What it covers |
|----|----|----|
| 3 | [Rebuilding the CADI diet explorer](https://sosthenea.github.io/DietView/dev/articles/cadi-explorer.html) | five commercial fish of the southern Gulf of St. Lawrence, as two explorers: what [`dv_export_dashboard()`](https://sosthenea.github.io/DietView/dev/reference/dv_export_dashboard.md) gives in one call ([open it](https://sosthenea.github.io/DietView/dev/cadi-explorer-package/)) and a full website built on DietView ([open it](https://sosthenea.github.io/DietView/dev/cadi-explorer/)) |
| 4 | [Case study: a complete analysis of public ICES stomach data](https://sosthenea.github.io/DietView/dev/articles/case-study-ices.html) | a full worked analysis of the bundled ICES data, from the raw records to figures and a dashboard |

### Core concepts

|  | Article | What it covers |
|----|----|----|
| 5 | [Digestion identification bias](https://sosthenea.github.io/DietView/dev/articles/digestion.html) | how identification degrades with digestion |
| 6 | [WoRMS taxonomy](https://sosthenea.github.io/DietView/dev/articles/taxonomy-worms.html) | matching, provenance, and reviewing fuzzy hits |
| 7 | [Beyond stomachs](https://sosthenea.github.io/DietView/dev/articles/other-data.html) | diets from scat DNA (harbour seals), RRA, ASV tables, prey remains, GBIF |
| 8 | [Predator-prey relationships](https://sosthenea.github.io/DietView/dev/articles/predator-prey.html) | food web, diet overlap, diet by size class |
| 9 | [A known diet](https://sosthenea.github.io/DietView/dev/articles/known-diet.html) | a simulated survey: what keeping or dropping unidentified prey does |
| 10 | [Diet metrics and their uncertainty](https://sosthenea.github.io/DietView/dev/articles/diet-metrics.html) | %FO, %N, %W, IRI, %PSIRI, diversity, sample adequacy, overlap, networks, turnover, selectivity, with bootstrap intervals and what each kind of data allows |

### Outputs

|  | Article | What it covers |
|----|----|----|
| 11 | [Self-contained dashboard and Shiny app](https://sosthenea.github.io/DietView/dev/articles/dashboard.html) | bands, strata, crossed rows, predator cards, one file to ship; the interactive explorer |

> ### 📘 Technical reference: the package companion
>
> The full narrative of **what DietView contains and why**: design
> principles, architecture, data structures, and every function with its
> internal logic. Distinct from the journal article (which argues *why*
> the package matters) and from the [function
> reference](https://sosthenea.github.io/DietView/dev/reference/index.html)
> (the API).
>
> **[Read it
> online](https://sosthenea.github.io/DietView/dev/articles/technical-reference.html)**
> · **[Download the
> PDF](https://sosthenea.github.io/DietView/dev/DietView-technical-reference.pdf)**

## Installation

This is the **development version** of DietView (branch `DietView_dev`).
It adds DNA metabarcoding, read cleaning, method comparison and other
data types to the stable version, and its interface may still change.
Install it from GitHub:

``` r


# install.packages("pak")
pak::pak("SostheneA/DietView@DietView_dev")
```

The stable version, which covers stomach-content diets, is installed
with `pak::pak("SostheneA/DietView")`, and documented at
<https://sosthenea.github.io/DietView/>.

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

# 6. describe the sample, aggregate, and export
dv_summary(prep)                                  # stomachs, records, taxa per predator

agg  <- dv_aggregate_rare_prey(cod, threshold = 10)    # prey in < 10 stomachs move up a rank
m    <- dv_diet_matrix(agg, currency = "occurrence")        # stomach x prey matrix

# 7. diet metrics, each with its provenance (and intervals with ci = TRUE)
dv_composition(prep, rank = "family", by = "region") # %FO, %N, %W, IRI, %PSIRI
dv_diversity(prep, rank = "family")                  # breadth: Hill numbers, Levins
dv_accumulation(prep, rank = "family")               # enough stomachs? Chao2, coverage

# 8. predator-prey relationships
dv_foodweb(prep, rank = "class")                     # who eats whom: %FO, %records, %N, %W
dv_foodweb(prep, rank = "class", format = "matrix")  # as a predator x prey matrix
dv_overlap(prep, rank = "family")                    # Schoener's diet overlap
dv_network_metrics(prep, rank = "family")            # structure of the network

# 9. write a standalone HTML dashboard (one file, opens in any browser)
dv_export_dashboard(cod, output = file.path(tempdir(), "cod_dashboard.html"),
              strata = c("region", "quarter"),
              length_col = "length_cm")

# or explore interactively
run_dietview(prep)
```

See [Getting started with
DietView](https://sosthenea.github.io/DietView/dev/articles/getting-started.html)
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
| declare & validate | [`dv_spec()`](https://sosthenea.github.io/DietView/dev/reference/dv_spec.html), [`dv_validate()`](https://sosthenea.github.io/DietView/dev/reference/dv_validate.html) |
| other data shapes | [`dv_wide_to_long()`](https://sosthenea.github.io/DietView/dev/reference/dv_wide_to_long.html), [`dv_parse_lineage()`](https://sosthenea.github.io/DietView/dev/reference/dv_parse_lineage.html) |
| clean reads & compare methods | [`dv_filter_reads()`](https://sosthenea.github.io/DietView/dev/reference/dv_filter_reads.html), [`dv_compare_methods()`](https://sosthenea.github.io/DietView/dev/reference/dv_compare_methods.html) |
| attach taxonomy | [`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.html), [`dv_taxonomy_worms()`](https://sosthenea.github.io/DietView/dev/reference/dv_taxonomy_worms.html), [`dv_taxonomy_gbif()`](https://sosthenea.github.io/DietView/dev/reference/dv_taxonomy_gbif.html), [`dv_taxonomy_report()`](https://sosthenea.github.io/DietView/dev/reference/dv_taxonomy_report.html), [`dv_check_lineage()`](https://sosthenea.github.io/DietView/dev/reference/dv_check_lineage.html), [`dv_clear_cache()`](https://sosthenea.github.io/DietView/dev/reference/dv_clear_cache.html) |
| diet metrics | [`dv_composition()`](https://sosthenea.github.io/DietView/dev/reference/dv_composition.html), [`dv_diversity()`](https://sosthenea.github.io/DietView/dev/reference/dv_diversity.html), [`dv_accumulation()`](https://sosthenea.github.io/DietView/dev/reference/dv_accumulation.html), [`dv_network_metrics()`](https://sosthenea.github.io/DietView/dev/reference/dv_network_metrics.html), [`dv_turnover()`](https://sosthenea.github.io/DietView/dev/reference/dv_turnover.html), [`dv_rank_sensitivity()`](https://sosthenea.github.io/DietView/dev/reference/dv_rank_sensitivity.html), [`dv_selectivity()`](https://sosthenea.github.io/DietView/dev/reference/dv_selectivity.html), [`dv_prey_size()`](https://sosthenea.github.io/DietView/dev/reference/dv_prey_size.html), [`dv_provenance()`](https://sosthenea.github.io/DietView/dev/reference/dv_result.html) |
| trees | [`dv_tree()`](https://sosthenea.github.io/DietView/dev/reference/dv_tree.html), [`dv_build_tree()`](https://sosthenea.github.io/DietView/dev/reference/dv_build_tree.html), [`dv_rank_table()`](https://sosthenea.github.io/DietView/dev/reference/dv_rank_table.html) |
| figures | [`dv_sunburst()`](https://sosthenea.github.io/DietView/dev/reference/dv_sunburst.html), [`dv_palette()`](https://sosthenea.github.io/DietView/dev/reference/dv_palette.html) |
| predator-prey relationships | [`dv_foodweb()`](https://sosthenea.github.io/DietView/dev/reference/dv_foodweb.html), [`dv_overlap()`](https://sosthenea.github.io/DietView/dev/reference/dv_overlap.html), [`dv_size_diet()`](https://sosthenea.github.io/DietView/dev/reference/dv_size_diet.html) |
| identification resolution | [`dv_resolution()`](https://sosthenea.github.io/DietView/dev/reference/dv_resolution.html), [`dv_digestion_diagnostic()`](https://sosthenea.github.io/DietView/dev/reference/dv_digestion_diagnostic.html) |
| dashboards & app | [`dv_export_dashboard()`](https://sosthenea.github.io/DietView/dev/reference/dv_export_dashboard.html), [`dv_species_card_assets()`](https://sosthenea.github.io/DietView/dev/reference/dv_species_card_assets.html), [`run_dietview()`](https://sosthenea.github.io/DietView/dev/reference/run_dietview.html) |
| describe, aggregate & export | [`dv_summary()`](https://sosthenea.github.io/DietView/dev/reference/dv_summary.html), [`dv_aggregate_rare_prey()`](https://sosthenea.github.io/DietView/dev/reference/dv_aggregate_rare_prey.html), [`dv_diet_matrix()`](https://sosthenea.github.io/DietView/dev/reference/dv_diet_matrix.html) |

## Input format

One row = **one prey record in one stomach**. Column names are free; you
map them to DietView roles once via
[`dv_spec()`](https://sosthenea.github.io/DietView/dev/reference/dv_spec.html).
The bundled `ices_diet` table is in this format: one row per prey
record, with the stomach-level variables (predator, length, haul,
region, year, …) repeated on each row, and its lineage lookup is
`ices_lineage` (ICES Stomach Content Database, ICES, Copenhagen; extract
distributed with the R package stomachr, Lindmark 2026; see
[`?ices_diet`](https://sosthenea.github.io/DietView/dev/reference/ices_diet.html)).
The data dictionary (`inst/extdata/dietview_data_dictionary.md`) also
documents the small 24-record example `dietview_example.csv` (base
table) and `dietview_example_lineage.csv` (lineage lookup), kept for
tests and quick checks of the mechanics.

## Beyond stomach contents

A diet can also be read from prey DNA in scats, or from hard remains in
scats, pellets and regurgitates. Each record is still a prey taxon in
the sampling unit of one predator; declare what the quantity is and what
a unit is, and every figure, table and dashboard follows:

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
long <- dv_wide_to_long(asv_table, id_cols = c("asv", "taxonomy"), meta = samples,
                     collapse_by = "taxonomy")
long <- dv_parse_lineage(long, "taxonomy")      # "k__Animalia; p__..." -> rank columns
long <- dv_filter_reads(long, "sample", "reads",  # blanks, host DNA, contaminants, < 1 %
                       blanks = c("EXT_BLANK", "PCR_BLANK"),
                       exclude = c("Phoca", "Homo sapiens", "Fungi"),
                       min_sample_reads = 1000, min_rra = 0.01)

# visual examination and DNA of the same stomachs (bundled, CC0)
dv_compare_methods(visual_prep, dna_prep, rank = "order",
                   labels = c("Visual", "DNA"), by = "size_class", ci = TRUE)

# your own combination of two markers, taken as it is
spec <- dv_spec(predator = "predator", stomach = "sample_id", prey_name = "prey_label",
                weight = "diet_fraction", weight_type = "proportion",
                merge_note = "16S and COI combined (Thomas et al. 2022)")

# terrestrial or freshwater prey
prep <- dv_prepare(dat, spec, taxonomy = "gbif", kingdom = "Animalia")
```

`weight_type = "reads"` gives the pooled share of reads instead.
`weight_type = "volume"` reads prey volume (%V, volumetric IRI). Stable
isotopes and fatty acids do not identify prey: DietView does not fit
mixing models, but the contributions a model estimated upstream
(MixSIAR, QFASA) can be read with `weight_type = "estimated"`, for
shares, diversity, overlap and weighted network metrics; results built
on prey presence are refused, and the model’s uncertainty stays in the
model output. See the article [Beyond
stomachs](https://sosthenea.github.io/DietView/dev/articles/other-data.html).

## Getting help

For bugs or feature requests, please use the [issue
tracker](https://github.com/SostheneA/DietView/issues).

## Citation

``` r


citation("DietView")
```

## Related work

DietView describes diets and predator-prey links; it does not fit mixing
models or estimate consumption, and its selectivity indices need an
availability table measured by the user. It complements multivariate
diet analyses (for example with `vegan`), to which
[`dv_diet_matrix()`](https://sosthenea.github.io/DietView/dev/reference/dv_diet_matrix.html)
hands a stomach x prey matrix, the WoRMS toolchain (`worrms`),
metabarcoding pipelines (QIIME 2, DADA2), whose outputs
[`dv_wide_to_long()`](https://sosthenea.github.io/DietView/dev/reference/dv_wide_to_long.html)
and
[`dv_parse_lineage()`](https://sosthenea.github.io/DietView/dev/reference/dv_parse_lineage.html)
read, and interactive graphics via `plotly` and `htmlwidgets`. The
sunburst and dashboard design follow the southern Gulf of St. Lawrence
(sGSL) diet dashboard it generalizes.
