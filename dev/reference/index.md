# Package index

## Package overview

What DietView is and how the pieces fit together.

- [`DietView`](https://sosthenea.github.io/DietView/dev/reference/DietView-package.md)
  [`DietView-package`](https://sosthenea.github.io/DietView/dev/reference/DietView-package.md)
  : DietView: reproducible, resolution-aware analysis of predator
  stomach-content data

## Example data

Stomach contents of the September bottom-trawl survey of the southern
Gulf of St. Lawrence (Fisheries and Oceans Canada, 2004-2006 and
2018-2019), used in most vignettes and articles; public stomach-content
data from the ICES Stomach Content Database (North Sea,
Skagerrak-Kattegat and Baltic Sea, 2020-2024), used in the ICES case
study; each with its frozen WoRMS lineage; the public DNA metabarcoding
diet of Salish Sea harbour seals (Thomas et al. 2022); and 185 beaked
redfish stomachs of the estuary and northern Gulf of St. Lawrence
examined both by eye and by COI DNA metabarcoding (Brown-Vuillemin et
al. 2025).

- [`sgsl_diet`](https://sosthenea.github.io/DietView/dev/reference/sgsl_diet.md)
  : Stomach contents of fishes of the southern Gulf of St. Lawrence
  (DFO, 2004-2019)
- [`sgsl_lineage`](https://sosthenea.github.io/DietView/dev/reference/sgsl_lineage.md)
  : Frozen WoRMS lineage for the southern Gulf of St. Lawrence data
- [`ices_diet`](https://sosthenea.github.io/DietView/dev/reference/ices_diet.md)
  : Stomach contents of North-East Atlantic fishes (ICES, 2020-2024)
- [`ices_lineage`](https://sosthenea.github.io/DietView/dev/reference/ices_lineage.md)
  : Frozen WoRMS lineage for the ICES example data
- [`ices_lineage_raw`](https://sosthenea.github.io/DietView/dev/reference/ices_lineage_raw.md)
  : Uncorrected WoRMS lineage for the ICES example data
- [`salish_seal_dna`](https://sosthenea.github.io/DietView/dev/reference/salish_seal_dna.md)
  : DNA metabarcoding diet of Salish Sea harbour seals
- [`salish_seal_lineage`](https://sosthenea.github.io/DietView/dev/reference/salish_seal_lineage.md)
  : Frozen WoRMS lineage for the Salish Sea harbour seal data
- [`gsl_redfish_sca`](https://sosthenea.github.io/DietView/dev/reference/gsl_redfish_sca.md)
  : Beaked redfish stomachs examined by eye and by DNA: visual
  examination
- [`gsl_redfish_dna`](https://sosthenea.github.io/DietView/dev/reference/gsl_redfish_dna.md)
  : Beaked redfish stomachs examined by eye and by DNA: COI
  metabarcoding reads
- [`gsl_redfish_lineage`](https://sosthenea.github.io/DietView/dev/reference/gsl_redfish_lineage.md)
  : Frozen WoRMS lineage for the redfish data

## 1 · Declare and validate your data

Describe once how your columns map to DietView’s roles. Nothing is
hard-coded; every other function reads this spec.

- [`dv_spec()`](https://sosthenea.github.io/DietView/dev/reference/dv_spec.md)
  : Declare how your columns map to DietView's roles
- [`dv_validate()`](https://sosthenea.github.io/DietView/dev/reference/dv_validate.md)
  : Check a long diet table against a spec before any work is done

## 1b · Bring other data shapes

Reshape wide sample-by-taxon tables (ASV/OTU tables, counts of prey
remains) into the long format, and split pipeline lineage strings into
rank columns.

- [`dv_wide_to_long()`](https://sosthenea.github.io/DietView/dev/reference/dv_wide_to_long.md)
  : Reshape a wide sample-by-taxon table into DietView's long format
- [`dv_parse_lineage()`](https://sosthenea.github.io/DietView/dev/reference/dv_parse_lineage.md)
  : Split a lineage string into rank columns

## 1c · Clean reads and compare methods

Remove host DNA, contaminants and low-abundance reads in a fixed, logged
order; then compare two methods applied to the same stomachs or scats
(visual examination and DNA, hard parts and DNA, two markers), or merge
two markers into one diet per sample.

- [`dv_filter_reads()`](https://sosthenea.github.io/DietView/dev/reference/dv_filter_reads.md)
  : Clean sequence reads before summarizing a DNA diet
- [`dv_merge_markers()`](https://sosthenea.github.io/DietView/dev/reference/dv_merge_markers.md)
  : Merge the reads of several DNA markers into one diet per sample
- [`dv_compare_methods()`](https://sosthenea.github.io/DietView/dev/reference/dv_compare_methods.md)
  : Compare two diet methods applied to the same sampling units

## 3b · Composition, diversity and sample adequacy

The standard diet indices in one table, diet breadth, and whether enough
stomachs were examined. Each returns a dv_result, with bootstrap
intervals on request.

- [`dv_composition()`](https://sosthenea.github.io/DietView/dev/reference/dv_composition.md)
  : Diet composition: %FO, %N, %W, IRI and %PSIRI in one table
- [`dv_diversity()`](https://sosthenea.github.io/DietView/dev/reference/dv_diversity.md)
  : Diet diversity and niche breadth
- [`dv_accumulation()`](https://sosthenea.github.io/DietView/dev/reference/dv_accumulation.md)
  : Prey accumulation and sample adequacy

## 5b · Reorganisation and robustness

How predator-prey links change between periods or areas, and whether a
result holds at another taxonomic rank.

- [`dv_turnover()`](https://sosthenea.github.io/DietView/dev/reference/dv_turnover.md)
  : Reorganisation of predator-prey links between periods, areas or
  groups
- [`dv_rank_sensitivity()`](https://sosthenea.github.io/DietView/dev/reference/dv_rank_sensitivity.md)
  : Does a result hold at another taxonomic rank?

## 5c · Network structure, prey size and selectivity

The shape of the predator-prey network, how large the prey are against
the predator, and which prey are eaten more than their availability.

- [`dv_network_metrics()`](https://sosthenea.github.io/DietView/dev/reference/dv_network_metrics.md)
  : Structure of predator-prey networks
- [`dv_prey_size()`](https://sosthenea.github.io/DietView/dev/reference/dv_prey_size.md)
  : Prey size against predator size
- [`dv_selectivity()`](https://sosthenea.github.io/DietView/dev/reference/dv_selectivity.md)
  : Prey selectivity: diet against what is available

## 5d · Consumption

Daily ration from stomach content mass and gastric evacuation, split
among the prey.

- [`dv_consumption()`](https://sosthenea.github.io/DietView/dev/reference/dv_consumption.md)
  : Daily food consumption from stomach contents

## 1d · Results

The metrics return a dv_result: a data.frame with the estimate, its
interval, the stomachs behind it and a record of how it was computed.

- [`print(`*`<dv_result>`*`)`](https://sosthenea.github.io/DietView/dev/reference/dv_result.md)
  [`dv_provenance()`](https://sosthenea.github.io/DietView/dev/reference/dv_result.md)
  : DietView results

## 2 · Attach and harmonize taxonomy

Resolve prey to the WoRMS classification (marine), the GBIF Backbone
(all kingdoms), or join your own lineage table, keeping unresolved prey
as an explicit unidentified category, logging every match for review and
checking the lineages for inconsistencies.

- [`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md)
  : Prepare a diet table for DietView (validate + add taxa)
- [`dv_taxonomy_worms()`](https://sosthenea.github.io/DietView/dev/reference/dv_taxonomy_worms.md)
  : Resolve prey to the WoRMS classification (id, exact name, then
  fuzzy)
- [`dv_taxonomy_gbif()`](https://sosthenea.github.io/DietView/dev/reference/dv_taxonomy_gbif.md)
  : Resolve prey to the GBIF Backbone Taxonomy (key, exact name, then
  fuzzy)
- [`dv_taxonomy_report()`](https://sosthenea.github.io/DietView/dev/reference/dv_taxonomy_report.md)
  : Review doubtful prey matches
- [`dv_check_lineage()`](https://sosthenea.github.io/DietView/dev/reference/dv_check_lineage.md)
  : Check a lineage for spelling variants and inconsistent placements
- [`dv_clear_cache()`](https://sosthenea.github.io/DietView/dev/reference/dv_clear_cache.md)
  : Delete the WoRMS and GBIF lookup caches

## 3 · Compute within-rank importance

Aggregate records into a multi-rank tree where each rank sums to 100
percent, unidentified records included, by prey records (or numbers) and
by weight.

- [`dv_tree()`](https://sosthenea.github.io/DietView/dev/reference/dv_tree.md)
  : Build the diet tree from a prepared dataset, using the columns in
  its spec
- [`dv_build_tree()`](https://sosthenea.github.io/DietView/dev/reference/dv_build_tree.md)
  : Build the multi-rank tree with within-rank importance
- [`dv_rank_table()`](https://sosthenea.github.io/DietView/dev/reference/dv_rank_table.md)
  : Importance table for one rank

## 4 · Draw figures

Render the multi-rank sunburst, one flat color per taxon.

- [`dv_sunburst()`](https://sosthenea.github.io/DietView/dev/reference/dv_sunburst.md)
  : Render a diet sunburst
- [`dv_palette()`](https://sosthenea.github.io/DietView/dev/reference/dv_palette.md)
  : Build a color dictionary for taxon labels

## 5 · Predator-prey relationships

Who eats whom, how much two diets overlap, and how a diet changes as the
predator grows.

- [`dv_foodweb()`](https://sosthenea.github.io/DietView/dev/reference/dv_foodweb.md)
  : Predator x prey food web at one taxonomic rank
- [`dv_overlap()`](https://sosthenea.github.io/DietView/dev/reference/dv_overlap.md)
  : Diet overlap between predators, or between strata of one predator
- [`dv_size_diet()`](https://sosthenea.github.io/DietView/dev/reference/dv_size_diet.md)
  : Diet by predator size class

## 6 · Identification resolution and the digestion bias

The finest rank each record reaches, overall or by any grouping
(predator, method, year), and split by digestion stage.

- [`dv_resolution()`](https://sosthenea.github.io/DietView/dev/reference/dv_resolution.md)
  : Identification resolution: the finest rank each record reaches
- [`dv_digestion_diagnostic()`](https://sosthenea.github.io/DietView/dev/reference/dv_digestion_diagnostic.md)
  : Identification resolution versus digestion level

## 7 · Share a dashboard or explore interactively

A self-contained HTML dashboard to share, and a Shiny explorer that also
writes an R script reproducing the view on screen.

- [`dv_export_dashboard()`](https://sosthenea.github.io/DietView/dev/reference/dv_export_dashboard.md)
  : Build a self-contained HTML diet dashboard
- [`dv_species_card_assets()`](https://sosthenea.github.io/DietView/dev/reference/dv_species_card_assets.md)
  : Resolve an identification photo and description for a predator
- [`run_dietview()`](https://sosthenea.github.io/DietView/dev/reference/run_dietview.md)
  : Launch the interactive DietView app

## 8 · Describe the sample, aggregate, export

Describe the sample, aggregate rare prey upward to a reproducible
threshold, and export the stomach by prey matrix for multivariate
analysis.

- [`dv_summary()`](https://sosthenea.github.io/DietView/dev/reference/dv_summary.md)
  : Describe the sampled diet dataset
- [`dv_aggregate_rare_prey()`](https://sosthenea.github.io/DietView/dev/reference/dv_aggregate_rare_prey.md)
  : Aggregate rare prey upward to a stomach-frequency threshold
- [`dv_diet_matrix()`](https://sosthenea.github.io/DietView/dev/reference/dv_diet_matrix.md)
  : Build a sampling-unit by prey-category matrix
