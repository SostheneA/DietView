# Changelog

## DietView 0.2.0

DietView describes predator diets from stomach contents, scats, pellets,
DNA metabarcoding, volumes or the outputs of mixing models, one row per
prey record. This version adds the standard diet metrics, each with its
uncertainty and its provenance, and a single data contract shared by
every function. It fits no model that needs biological parameters from
outside the data.

### Interpretation of missing measurements

- Food-web matrices retain missing values for prey recorded without a
  measurement. Absent prey have zero share in measured diets.
- Jaccard overlap uses recorded prey even when their mass or count is
  missing. Its coverage is the fraction of records identified at the
  chosen rank.
- Invalid group labels that would overwrite food-web outputs and invalid
  sample-size thresholds for overlap now produce explicit errors.
- [`dv_selectivity()`](https://sosthenea.github.io/DietView/dev/reference/dv_selectivity.md):
  a prey recorded in the stomachs but never weighed (or counted) gets
  `NA` indices, with a warning, instead of a diet share of 0 read as
  avoidance.
- [`dv_size_diet()`](https://sosthenea.github.io/DietView/dev/reference/dv_size_diet.md)
  chooses its currency as
  [`dv_foodweb()`](https://sosthenea.github.io/DietView/dev/reference/dv_foodweb.md)
  does (weight, else counts, else records), so it works on data without
  weights.

### Diet metrics

Every metric returns a `dv_result`: a data.frame with the group columns,
`metric`, `estimate`, `n_stomachs` and `coverage`, percentile bootstrap
intervals `lo`, `hi` on request (stomachs, or the sets of `boot_unit`,
resampled within each group), and a record of how it was computed,
printed as a header and returned by
[`dv_provenance()`](https://sosthenea.github.io/DietView/dev/reference/dv_result.md)
(as a list, or as a table to write next to a CSV file).

- [`dv_composition()`](https://sosthenea.github.io/DietView/dev/reference/dv_composition.md):
  %FO, %N, %W, %records, IRI and %IRI (Pinkas et al.
  1971. and %PSIRI (Brown et al. 2012), per predator, `by` group and
        prey; `by_stage = TRUE` splits each prey by life stage.
- [`dv_diversity()`](https://sosthenea.github.io/DietView/dev/reference/dv_diversity.md):
  richness, Shannon, Simpson, Hill numbers of order 1 and 2 (`hill_2` is
  the inverse Simpson index and Levins’ B), Pielou evenness and the
  standardised Levins breadth.
- [`dv_accumulation()`](https://sosthenea.github.io/DietView/dev/reference/dv_accumulation.md):
  exact sample-based rarefaction, Chao2 and completeness, sample
  coverage for incidence data (Chao & Jost 2012) and the slope at the
  end of the curve.
- `dv_overlap(format = "long")`: one row per pair of diets with
  intervals; Morisita-Horn and Jaccard join Schoener and Pianka.
- [`dv_network_metrics()`](https://sosthenea.github.io/DietView/dev/reference/dv_network_metrics.md):
  size, connectance, link density, generality and vulnerability of the
  predator-prey network, plain and weighted (Bersier et al. 2002);
  `weighting = "diet"` (default) gives every predator the same weight
  whatever its number of stomachs.
- [`dv_turnover()`](https://sosthenea.github.io/DietView/dev/reference/dv_turnover.md):
  dissimilarity of the predator-prey links between periods or areas
  (Poisot et al. 2012), split into rewiring and species turnover with
  the common-denominator partition of Fruend (2021) by default, with
  every link and its fate.
- [`dv_rank_sensitivity()`](https://sosthenea.github.io/DietView/dev/reference/dv_rank_sensitivity.md):
  runs a metric at several ranks, to check that a result holds at a
  coarser rank where more material is identified.
- [`dv_selectivity()`](https://sosthenea.github.io/DietView/dev/reference/dv_selectivity.md):
  Ivlev, Jacobs, Chesson (Manly’s alpha) and Strauss indices against a
  table of prey availability supplied by the user, on the prey of that
  table, with `diet_matched`, the share of the diet it covers.
- [`dv_prey_size()`](https://sosthenea.github.io/DietView/dev/reference/dv_prey_size.md):
  prey size and the prey-to-predator size ratio, descriptive statistics
  only, with the points for any model fitted elsewhere.

No interval is given where the bootstrap is biased: counts of taxa or
links (richness, the unweighted network metrics,
[`dv_accumulation()`](https://sosthenea.github.io/DietView/dev/reference/dv_accumulation.md))
and
[`dv_turnover()`](https://sosthenea.github.io/DietView/dev/reference/dv_turnover.md),
because a resample misses the rare prey. The help of each metric gives
the small-sample bias and the coverage of its intervals measured by
simulation on diets of known composition.

### Kinds of diet data

`dv_spec(weight_type = )` declares once what the quantity of each record
is, and each result is computed only where it is meaningful for it:

- `"mass"` (default) and `"volume"` (%V; IRI in its volumetric form);
- `"reads"` (pooled share of reads) and `"rra"` (relative read abundance
  per sample; Deagle et al. 2019); a read count of 0 is a taxon not
  detected, removed by
  [`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md),
  and a sample with no detection is set aside;
- `"proportion"`: diet proportions made by the user, taken as they are,
  with `merge_note` to say how;
- `"estimated"`: contributions estimated upstream by an isotope or
  fatty-acid mixing model (MixSIAR, QFASA). Nothing built on prey
  presence is computed from them (%FO, records, IRI, %PSIRI, richness,
  accumulation, turnover, Jaccard, occurrence matrices, method
  comparisons, threshold aggregation); trees, sunbursts, the dashboard
  and the app show the contributions only. The model’s uncertainty stays
  in its output.

`unit_label` names the sampling unit (“scat”, “pellet”) in every
message, figure and dashboard, and `n_pooled` declares samples that pool
several stomachs (the pool stays the unit of %FO).

### Data contract

- A missing weight or count is “not measured”, never 0: shares are
  shares of the measured records, a prey never measured in a group is
  `NA`, and the results say how many records were not measured.
- A taxon keeps one lineage: a missing ancestor is filled from the other
  records of the same taxon when they agree, and a label is a homonym
  only when its lineages contradict each other.
- A stomach split over two groups (a covariate that varies within it)
  counts once in each group’s denominator.
- `dv_prepare(empty = )` sets aside empty stomachs and `exclude =` the
  items that are not food;
  [`dv_summary()`](https://sosthenea.github.io/DietView/dev/reference/dv_summary.md)
  reports both, and the samples with no DNA detection, apart.
- Refused with a clear message: records without a predator, a declared
  quantity whose column is absent, duplicated ranks, one column with two
  roles, estimated contributions that are missing or all 0, negative or
  infinite weights, an empty or missing bootstrap unit, `n_boot`, `conf`
  or `seed` that are not single valid numbers.

### Other data shapes and DNA

- [`dv_wide_to_long()`](https://sosthenea.github.io/DietView/dev/reference/dv_wide_to_long.md)
  reshapes ASV/OTU tables, counts of prey remains and mixing-model
  outputs into the long format;
  [`dv_parse_lineage()`](https://sosthenea.github.io/DietView/dev/reference/dv_parse_lineage.md)
  splits pipeline lineage strings into rank columns.
- [`dv_filter_reads()`](https://sosthenea.github.io/DietView/dev/reference/dv_filter_reads.md)
  cleans reads in a fixed, logged order (negative controls, host DNA and
  contaminants, unassigned reads, shallow samples, rare taxa,
  low-abundance records).
- [`dv_compare_methods()`](https://sosthenea.github.io/DietView/dev/reference/dv_compare_methods.md)
  compares two methods applied to the same units (visual and DNA diets
  of the same stomachs), with paired bootstrap intervals.
- `dv_prepare(taxonomy = "gbif")` resolves prey against the GBIF
  Backbone Taxonomy (terrestrial and freshwater prey), with the same log
  and cache as WoRMS. Prey names are cleaned before they are sent to
  WoRMS or GBIF (“sp.”, all-capital names, notes in brackets, two taxa
  in one label), and a fuzzy match is kept only when it is the same kind
  of name.

### Breaking changes

- [`dv_foodweb()`](https://sosthenea.github.io/DietView/dev/reference/dv_foodweb.md),
  [`dv_overlap()`](https://sosthenea.github.io/DietView/dev/reference/dv_overlap.md)
  and
  [`dv_size_diet()`](https://sosthenea.github.io/DietView/dev/reference/dv_size_diet.md):
  a prey never weighed (or counted) in a group now has a share of `NA`,
  not 0, and the shares of the other prey are shares of the measured
  material.
- [`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md)
  stops on records without a predator (they were silently left out of
  every metric).
- [`dv_build_tree()`](https://sosthenea.github.io/DietView/dev/reference/dv_build_tree.md):
  `pct_w` is `NA` for a node none of whose records has a weight.
- [`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md)
  fills a missing ancestor from the other records of the same taxon when
  they agree, so a taxon is no longer split in two; tables and sunbursts
  can show fewer, merged taxa.
- [`dv_spec()`](https://sosthenea.github.io/DietView/dev/reference/dv_spec.md)
  refuses duplicated ranks and one column given two roles.

### Documentation

- New article “Diet metrics and their uncertainty”.
- README, DESCRIPTION and the articles describe the kinds of data
  DietView reads, including mixing-model outputs, and what it does not
  do.
- The help of the metrics gives their formulas, references and
  denominators, and, where simulations showed one, their small-sample
  bias.

### Validation

- Every metric was checked on simulated diets with a known truth,
  against `vegan` and `bipartite` where they compute the same quantity,
  on the bundled data, and on open data from other studies (volumetric
  diets of *Herichthys minckleyi*, Magalhaes et al. 2015; MixSIAR fits
  of cladocerans and wolves; QFASA example estimates, which are mock
  data made for that package).

## DietView 0.1.0

### Maintenance fixes

Found by the independent audits of December 2026; the same fixes are in
the development version.

- `dv_foodweb(format = "matrix")`: a prey recorded but never weighed (or
  counted) has a missing cell, not 0; absent prey stay at 0.
- [`dv_foodweb()`](https://sosthenea.github.io/DietView/dev/reference/dv_foodweb.md),
  [`dv_overlap()`](https://sosthenea.github.io/DietView/dev/reference/dv_overlap.md)
  and
  [`dv_size_diet()`](https://sosthenea.github.io/DietView/dev/reference/dv_size_diet.md)
  refuse a grouping column named like one of their output columns, and
  [`dv_overlap()`](https://sosthenea.github.io/DietView/dev/reference/dv_overlap.md)
  refuses a `min_stomachs` that is not a positive whole number.
- [`dv_size_diet()`](https://sosthenea.github.io/DietView/dev/reference/dv_size_diet.md)
  chooses its currency as
  [`dv_foodweb()`](https://sosthenea.github.io/DietView/dev/reference/dv_foodweb.md)
  does (weight, else counts, else records), so it works on data without
  weights.
- A missing weight or count is “not measured”, not 0: in
  [`dv_foodweb()`](https://sosthenea.github.io/DietView/dev/reference/dv_foodweb.md),
  [`dv_overlap()`](https://sosthenea.github.io/DietView/dev/reference/dv_overlap.md)
  and
  [`dv_size_diet()`](https://sosthenea.github.io/DietView/dev/reference/dv_size_diet.md)
  the shares are shares of the measured records, and a prey never
  weighed (or counted) in a group gets `NA`.
  [`dv_build_tree()`](https://sosthenea.github.io/DietView/dev/reference/dv_build_tree.md)
  gives `pct_w = NA` to a node none of whose records has a weight.
- A taxon keeps one lineage:
  [`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md)
  fills a missing ancestor from the other records of the same taxon when
  they agree (Gadidae with an unknown phylum was a second Gadidae), and
  a label is qualified as a homonym only when its lineages contradict
  each other.
- [`dv_foodweb()`](https://sosthenea.github.io/DietView/dev/reference/dv_foodweb.md)
  and
  [`dv_overlap()`](https://sosthenea.github.io/DietView/dev/reference/dv_overlap.md)
  default to counts or records when the data have no weight, instead of
  stopping; a table with no identified prey returns no row (the matrix
  stops with a message).
- Refused with a clear message: records without a predator (they were
  left out of every summary), duplicated ranks, one column with two
  roles, negative or infinite weights or counts in
  [`dv_build_tree()`](https://sosthenea.github.io/DietView/dev/reference/dv_build_tree.md),
  a `by` column of
  [`dv_resolution()`](https://sosthenea.github.io/DietView/dev/reference/dv_resolution.md)
  named like an output column, an invalid `max_dist` in
  [`dv_check_lineage()`](https://sosthenea.github.io/DietView/dev/reference/dv_check_lineage.md).
- An AphiaID stored as a factor or as text is read by its label (it was
  sent to WoRMS as the factor’s level code); a key table without a name
  or id column is accepted.
- Strata (sunburst facets, dashboard bands, the reproduction script)
  follow the natural order of their levels: factor levels, numbers 1, 2,
  10.
- The help of `ices_diet` says that only the 4,231 stomachs with food
  (of 8,886 in the ICES export) are shipped.

### Original release

First release. DietView describes predator diets from stomach-content
records, one row per prey record.

### Taxonomy

- [`dv_spec()`](https://sosthenea.github.io/DietView/dev/reference/dv_spec.md)
  declares the column roles once;
  [`dv_validate()`](https://sosthenea.github.io/DietView/dev/reference/dv_validate.md)
  checks a table against it (missing columns, negative or zero counts,
  non-numeric weights, covariates that change within a stomach) and
  stops on stomach IDs shared by two predators, which would merge two
  stomachs. A prey_id that is not a positive whole number is ignored and
  the record is matched by name, never truncated to another AphiaID.
- [`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md)
  attaches the taxonomic lineage from rank columns already in the data,
  from a frozen lineage table, or from WoRMS through ‘worrms’
  ([`dv_taxonomy_worms()`](https://sosthenea.github.io/DietView/dev/reference/dv_taxonomy_worms.md):
  AphiaID first, then exact and fuzzy names, with unaccepted names
  followed to the valid taxon, cached and logged).
  [`dv_taxonomy_report()`](https://sosthenea.github.io/DietView/dev/reference/dv_taxonomy_report.md)
  lists the matches to review,
  [`dv_check_lineage()`](https://sosthenea.github.io/DietView/dev/reference/dv_check_lineage.md)
  flags inconsistent lineages and
  [`dv_clear_cache()`](https://sosthenea.github.io/DietView/dev/reference/dv_clear_cache.md)
  empties the cache. When a name has several accepted WoRMS records and
  one is an animal, the animal is kept (`"Rossia"` is a bobtail squid
  and a diatom) and the record stays flagged as a homonym; a species
  written with its subgenus is labelled without it; when the batch name
  service fails, the names are looked up one by one before being
  reported as failed.
- A rank absent from the reference taxonomy between two identified ranks
  is labeled `"<parent> (no <rank>)"` instead of being shown as
  unidentified.

### Diet composition

- [`dv_tree()`](https://sosthenea.github.io/DietView/dev/reference/dv_tree.md)
  and
  [`dv_build_tree()`](https://sosthenea.github.io/DietView/dev/reference/dv_build_tree.md)
  build the multi-rank tree: every record reaches every rank,
  unidentified material is an explicit `"NA"` category, and each rank
  sums to 100% in records (or individuals) and in weight.
  [`dv_rank_table()`](https://sosthenea.github.io/DietView/dev/reference/dv_rank_table.md)
  gives the table of one rank.
- [`dv_sunburst()`](https://sosthenea.github.io/DietView/dev/reference/dv_sunburst.md)
  draws the tree, with one flat color per taxon
  ([`dv_palette()`](https://sosthenea.github.io/DietView/dev/reference/dv_palette.md)),
  the same in every panel.
- [`dv_resolution()`](https://sosthenea.github.io/DietView/dev/reference/dv_resolution.md)
  and
  [`dv_digestion_diagnostic()`](https://sosthenea.github.io/DietView/dev/reference/dv_digestion_diagnostic.md)
  report how deep the identification goes, overall, by any grouping and
  by digestion stage.

### Predator-prey relationships

- [`dv_foodweb()`](https://sosthenea.github.io/DietView/dev/reference/dv_foodweb.md):
  predator x prey at any rank, with the frequency of occurrence and the
  shares of records, individuals and weight side by side, as a long
  table or a matrix. In the matrix, 0 means a prey that was not eaten
  and a row of `NA` a predator for which the currency was not recorded.
- [`dv_overlap()`](https://sosthenea.github.io/DietView/dev/reference/dv_overlap.md):
  Schoener’s or Pianka’s diet overlap between predators, or between
  strata of one predator. A group with nothing in the chosen currency is
  left out, with a warning. The attribute `"coverage"` gives the share
  of each diet identified at the rank, the material the index rests on.
- [`dv_size_diet()`](https://sosthenea.github.io/DietView/dev/reference/dv_size_diet.md):
  diet by predator size class, as a table or as stacked bars; a size
  class with nothing recorded in the currency is left out of the figure,
  with a warning. The prey keep the colors of the sunburst, except that
  two prey drawn together never share one.

### Description, aggregation and outputs

- [`dv_summary()`](https://sosthenea.github.io/DietView/dev/reference/dv_summary.md)
  describes the sample of each predator, with the share of records that
  have a measured weight or count (`weight_coverage`, `count_coverage`):
  weight and number shares are shares of what was measured;
  [`dv_aggregate_rare_prey()`](https://sosthenea.github.io/DietView/dev/reference/dv_aggregate_rare_prey.md)
  merges rare prey up their lineage until every category reaches a
  stated number of stomachs;
  [`dv_diet_matrix()`](https://sosthenea.github.io/DietView/dev/reference/dv_diet_matrix.md)
  exports a stomach x prey matrix for multivariate analysis.
- [`dv_export_dashboard()`](https://sosthenea.github.io/DietView/dev/reference/dv_export_dashboard.md)
  writes a self-contained HTML dashboard with searchable predator cards;
  [`dv_species_card_assets()`](https://sosthenea.github.io/DietView/dev/reference/dv_species_card_assets.md)
  gives each card a photo from a local file, iNaturalist or Wikimedia
  Commons, credited with its author and license.
  [`run_dietview()`](https://sosthenea.github.io/DietView/dev/reference/run_dietview.md)
  opens a Shiny explorer whose Reproduce tab writes an R script that
  rebuilds the view on screen.

### Data

- `sgsl_diet` and `sgsl_lineage`: 42,126 prey records from 15,854
  stomachs of 40 fish species, September bottom-trawl survey of the
  southern Gulf of St. Lawrence (Fisheries and Oceans Canada, 2004-2006
  and 2018-2019). The 2,469 prey not counted in the source count as one
  individual.
- `ices_diet`, `ices_lineage` and `ices_lineage_raw`: a public extract
  of the ICES Stomach Content Database (North Sea, Skagerrak-Kattegat
  and Baltic Sea, 2020-2024).

### Scope

- Diets read from scat DNA and prey remains, the GBIF backbone and wide
  sample-by-taxon tables are developed in the `DietView_dev` branch.
