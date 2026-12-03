# Package index

## Package overview

What DietView is and how the pieces fit together.

- [`DietView`](https://sosthenea.github.io/DietView/reference/DietView-package.md)
  [`DietView-package`](https://sosthenea.github.io/DietView/reference/DietView-package.md)
  : DietView: interactive, hierarchical visualization of predator diet
  data

## Example data

Stomach contents of the September bottom-trawl survey of the southern
Gulf of St. Lawrence (Fisheries and Oceans Canada, 2004-2006 and
2018-2019), used in most vignettes and articles; public stomach-content
data from the ICES Stomach Content Database (North Sea,
Skagerrak-Kattegat and Baltic Sea, 2020-2024), with empty stomachs, used
in the ICES case study; each with its frozen WoRMS lineage; and the
public DNA metabarcoding diet of Salish Sea harbour seals (Thomas et
al. 2022).

- [`sgsl_diet`](https://sosthenea.github.io/DietView/reference/sgsl_diet.md)
  : Stomach contents of fishes of the southern Gulf of St. Lawrence
  (DFO, 2004-2019)
- [`sgsl_lineage`](https://sosthenea.github.io/DietView/reference/sgsl_lineage.md)
  : Frozen WoRMS lineage for the southern Gulf of St. Lawrence data
- [`ices_diet`](https://sosthenea.github.io/DietView/reference/ices_diet.md)
  : Stomach contents of North-East Atlantic fishes (ICES, 2020-2024)
- [`ices_stomachs`](https://sosthenea.github.io/DietView/reference/ices_stomachs.md)
  : Sampled stomachs of the ICES example data, empty ones included
- [`ices_lineage`](https://sosthenea.github.io/DietView/reference/ices_lineage.md)
  : Frozen WoRMS lineage for the ICES example data
- [`ices_lineage_raw`](https://sosthenea.github.io/DietView/reference/ices_lineage_raw.md)
  : Uncorrected WoRMS lineage for the ICES example data
- [`salish_seal_dna`](https://sosthenea.github.io/DietView/reference/salish_seal_dna.md)
  : DNA metabarcoding diet of Salish Sea harbour seals
- [`salish_seal_lineage`](https://sosthenea.github.io/DietView/reference/salish_seal_lineage.md)
  : Frozen WoRMS lineage for the Salish Sea harbour seal data

## 1 · Declare and validate your data

Describe once how your columns map to DietView’s roles. Nothing is
hard-coded; every other function reads this spec.

- [`dv_spec()`](https://sosthenea.github.io/DietView/reference/dv_spec.md)
  : Declare how your columns map to DietView's roles
- [`dv_validate()`](https://sosthenea.github.io/DietView/reference/dv_validate.md)
  : Check a long diet table against a spec before any work is done

## 1b · Bring other data shapes

Reshape wide sample-by-taxon tables (ASV/OTU tables, counts of prey
remains) into the long format, and split pipeline lineage strings into
rank columns.

- [`dv_from_wide()`](https://sosthenea.github.io/DietView/reference/dv_from_wide.md)
  : Reshape a wide sample-by-taxon table into DietView's long format
- [`dv_parse_lineage()`](https://sosthenea.github.io/DietView/reference/dv_parse_lineage.md)
  : Split a lineage string into rank columns

## 2 · Attach taxonomy

Resolve prey to the WoRMS classification (marine), the GBIF Backbone
(all kingdoms), or join your own lineage table, keeping unresolved prey
as an explicit unidentified category and logging every match for review.

- [`dv_prepare()`](https://sosthenea.github.io/DietView/reference/dv_prepare.md)
  : Prepare a diet table for DietView (validate + add taxa)
- [`dv_taxonomy_worms()`](https://sosthenea.github.io/DietView/reference/dv_taxonomy_worms.md)
  : Resolve prey to the WoRMS classification (id, exact name, then
  fuzzy)
- [`dv_taxonomy_gbif()`](https://sosthenea.github.io/DietView/reference/dv_taxonomy_gbif.md)
  : Resolve prey to the GBIF Backbone Taxonomy (key, exact name, then
  fuzzy)
- [`dv_taxonomy_report()`](https://sosthenea.github.io/DietView/reference/dv_taxonomy_report.md)
  : Review doubtful prey matches
- [`dv_lineage_check()`](https://sosthenea.github.io/DietView/reference/dv_lineage_check.md)
  : Check a lineage for spelling variants and inconsistent placements
- [`dv_cache_clear()`](https://sosthenea.github.io/DietView/reference/dv_cache_clear.md)
  : Delete the WoRMS and GBIF lookup caches

## 3 · Build covariates

Derive periods and length bins to stratify the views.

- [`dv_add_period()`](https://sosthenea.github.io/DietView/reference/dv_add_period.md)
  : Derive a period covariate from year
- [`dv_size_bins()`](https://sosthenea.github.io/DietView/reference/dv_size_bins.md)
  : Build per-group length bins

## 4 · Compute within-rank importance

Aggregate records into a multi-rank tree where each rank sums to 100
percent, unidentified records included, by prey records (or numbers) and
by weight.

- [`dv_tree()`](https://sosthenea.github.io/DietView/reference/dv_tree.md)
  : Build the diet tree from a prepared dataset, using the columns in
  its spec
- [`dv_build_tree()`](https://sosthenea.github.io/DietView/reference/dv_build_tree.md)
  : Build the multi-rank tree with within-rank importance
- [`dv_rank_table()`](https://sosthenea.github.io/DietView/reference/dv_rank_table.md)
  : Importance table for one rank

## 5 · Draw figures

Render the multi-rank sunburst. One flat color per taxon by default
(dv_palette()); dv_palette_tree() shades each phylum instead.

- [`dv_sunburst()`](https://sosthenea.github.io/DietView/reference/dv_sunburst.md)
  : Render a diet sunburst
- [`dv_palette()`](https://sosthenea.github.io/DietView/reference/dv_palette.md)
  : Build a color dictionary for taxon labels
- [`dv_palette_tree()`](https://sosthenea.github.io/DietView/reference/dv_palette_tree.md)
  : Colors that follow the taxonomic hierarchy

## 6 · Identification resolution and the digestion bias

The finest rank each record reaches, overall or by any grouping
(predator, method, year), and split by digestion stage.

- [`dv_resolution()`](https://sosthenea.github.io/DietView/reference/dv_resolution.md)
  : Identification resolution: the finest rank each record reaches
- [`dv_digestion_diagnostic()`](https://sosthenea.github.io/DietView/reference/dv_digestion_diagnostic.md)
  : Identification resolution versus digestion level

## 7 · Species identification cards

- [`dv_species_card_assets()`](https://sosthenea.github.io/DietView/reference/dv_species_card_assets.md)
  : Resolve an identification photo and description for a predator

## 7b · Predator-prey relationships

Who eats whom, how much two diets overlap, how a diet changes as the
predator grows, and the composite indices (%IRI, %PSIRI) of the diet
literature.

- [`dv_foodweb()`](https://sosthenea.github.io/DietView/reference/dv_foodweb.md)
  : Predator x prey food web at one taxonomic rank
- [`dv_overlap()`](https://sosthenea.github.io/DietView/reference/dv_overlap.md)
  : Diet overlap between predators, or between strata of one predator
- [`dv_size_diet()`](https://sosthenea.github.io/DietView/reference/dv_size_diet.md)
  : Diet by predator size class
- [`dv_iri()`](https://sosthenea.github.io/DietView/reference/dv_iri.md)
  : Index of relative importance (%IRI) and prey-specific %PSIRI

## 

Share a dashboard or explore interactively

A self-contained HTML dashboard to share, a Shiny explorer to work in,
and an R script that reproduces one view.

- [`dv_build_html()`](https://sosthenea.github.io/DietView/reference/dv_build_html.md)
  : Build a self-contained HTML diet dashboard
- [`run_dietview()`](https://sosthenea.github.io/DietView/reference/run_dietview.md)
  : Launch the interactive DietView app
- [`dv_script()`](https://sosthenea.github.io/DietView/reference/dv_script.md)
  : Write a reproducible R script for one DietView analysis

## 

Explore, aggregate, and export

Describe the sample, check sampling sufficiency, report classical
frequency of occurrence, aggregate rare prey upward to a reproducible
threshold, and export the sampling-unit by prey-category matrix for
downstream multivariate analysis.

- [`dv_summary()`](https://sosthenea.github.io/DietView/reference/dv_summary.md)
  : Describe the sampled diet dataset
- [`dv_prey_accumulation()`](https://sosthenea.github.io/DietView/reference/dv_prey_accumulation.md)
  : Prey accumulation (cumulative prey) curve for sample sufficiency
- [`dv_fo_table()`](https://sosthenea.github.io/DietView/reference/dv_fo_table.md)
  : Frequency of occurrence per rank (the Buckland Table B1 layout)
- [`dv_aggregate_threshold()`](https://sosthenea.github.io/DietView/reference/dv_aggregate_threshold.md)
  : Aggregate rare prey upward to a stomach-frequency threshold
- [`dv_threshold_sweep()`](https://sosthenea.github.io/DietView/reference/dv_threshold_sweep.md)
  : Count diet categories across a sweep of thresholds
- [`dv_matrix()`](https://sosthenea.github.io/DietView/reference/dv_matrix.md)
  : Build a sampling-unit by prey-category matrix
