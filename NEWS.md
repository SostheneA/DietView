# DietView 0.1.0

## Maintenance fixes

Found by the independent audits of December 2026; the same fixes are in the
development version.

* `dv_foodweb(format = "matrix")`: a prey recorded but never weighed (or
  counted) has a missing cell, not 0; absent prey stay at 0.
* `dv_foodweb()`, `dv_overlap()` and `dv_size_diet()` refuse a grouping column
  named like one of their output columns, and `dv_overlap()` refuses a
  `min_stomachs` that is not a positive whole number.
* `dv_size_diet()` chooses its currency as `dv_foodweb()` does (weight, else
  counts, else records), so it works on data without weights.
* A missing weight or count is "not measured", not 0: in `dv_foodweb()`,
  `dv_overlap()` and `dv_size_diet()` the shares are shares of the measured
  records, and a prey never weighed (or counted) in a group gets `NA`.
  `dv_build_tree()` gives `pct_w = NA` to a node none of whose records has a
  weight.
* A taxon keeps one lineage: `dv_prepare()` fills a missing ancestor from the
  other records of the same taxon when they agree (Gadidae with an unknown
  phylum was a second Gadidae), and a label is qualified as a homonym only
  when its lineages contradict each other.
* `dv_foodweb()` and `dv_overlap()` default to counts or records when the
  data have no weight, instead of stopping; a table with no identified prey
  returns no row (the matrix stops with a message).
* Refused with a clear message: records without a predator (they were left
  out of every summary), duplicated ranks, one column with two roles,
  negative or infinite weights or counts in `dv_build_tree()`, a `by`
  column of `dv_resolution()` named like an output column, an invalid
  `max_dist` in `dv_check_lineage()`.
* An AphiaID stored as a factor or as text is read by its label (it was
  sent to WoRMS as the factor's level code); a key table without a name or
  id column is accepted.
* Strata (sunburst facets, dashboard bands, the reproduction script) follow
  the natural order of their levels: factor levels, numbers 1, 2, 10.
* The help of `ices_diet` says that only the 4,231 stomachs with food (of
  8,886 in the ICES export) are shipped.

## Original release

First release. DietView describes predator diets from stomach-content records,
one row per prey record.

## Taxonomy

* `dv_spec()` declares the column roles once; `dv_validate()` checks a table
  against it (missing columns, negative or zero counts, non-numeric weights,
  covariates that change within a stomach) and stops on stomach IDs shared by
  two predators, which would merge two stomachs. A prey_id that is not a
  positive whole number is ignored and the record is matched by name, never
  truncated to another AphiaID.
* `dv_prepare()` attaches the taxonomic lineage from rank columns already in
  the data, from a frozen lineage table, or from WoRMS through 'worrms'
  (`dv_taxonomy_worms()`: AphiaID first, then exact and fuzzy names, with
  unaccepted names followed to the valid taxon, cached and logged).
  `dv_taxonomy_report()` lists the matches to review, `dv_check_lineage()`
  flags inconsistent lineages and `dv_clear_cache()` empties the cache.
  When a name has several accepted WoRMS records and one is an animal, the
  animal is kept (`"Rossia"` is a bobtail squid and a diatom) and the record
  stays flagged as a homonym; a species written with its subgenus is
  labelled without it; when the batch name service fails, the names are
  looked up one by one before being reported as failed.
* A rank absent from the reference taxonomy between two identified ranks is
  labeled `"<parent> (no <rank>)"` instead of being shown as unidentified.

## Diet composition

* `dv_tree()` and `dv_build_tree()` build the multi-rank tree: every record
  reaches every rank, unidentified material is an explicit `"NA"` category,
  and each rank sums to 100% in records (or individuals) and in weight.
  `dv_rank_table()` gives the table of one rank.
* `dv_sunburst()` draws the tree, with one flat color per taxon
  (`dv_palette()`), the same in every panel.
* `dv_resolution()` and `dv_digestion_diagnostic()` report how deep the
  identification goes, overall, by any grouping and by digestion stage.

## Predator-prey relationships

* `dv_foodweb()`: predator x prey at any rank, with the frequency of
  occurrence and the shares of records, individuals and weight side by side,
  as a long table or a matrix. In the matrix, 0 means a prey that was not
  eaten and a row of `NA` a predator for which the currency was not recorded.
* `dv_overlap()`: Schoener's or Pianka's diet overlap between predators, or
  between strata of one predator. A group with nothing in the chosen
  currency is left out, with a warning. The attribute `"coverage"` gives the
  share of each diet identified at the rank, the material the index rests on.
* `dv_size_diet()`: diet by predator size class, as a table or as stacked
  bars; a size class with nothing recorded in the currency is left out of the
  figure, with a warning. The prey keep the colors of the sunburst, except
  that two prey drawn together never share one.

## Description, aggregation and outputs

* `dv_summary()` describes the sample of each predator, with the share of
  records that have a measured weight or count (`weight_coverage`,
  `count_coverage`): weight and number shares are shares of what was
  measured;
  `dv_aggregate_rare_prey()` merges rare prey up their lineage until every
  category reaches a stated number of stomachs; `dv_diet_matrix()` exports a
  stomach x prey matrix for multivariate analysis.
* `dv_export_dashboard()` writes a self-contained HTML dashboard with searchable
  predator cards; `dv_species_card_assets()` gives each card a photo from a
  local file, iNaturalist or Wikimedia Commons, credited with its author and
  license. `run_dietview()` opens a Shiny explorer whose Reproduce tab writes
  an R script that rebuilds the view on screen.

## Data

* `sgsl_diet` and `sgsl_lineage`: 42,126 prey records from 15,854 stomachs of
  40 fish species, September bottom-trawl survey of the southern Gulf of St.
  Lawrence (Fisheries and Oceans Canada, 2004-2006 and 2018-2019). The 2,469
  prey not counted in the source count as one individual.
* `ices_diet`, `ices_lineage` and `ices_lineage_raw`: a public extract of the
  ICES Stomach Content Database (North Sea, Skagerrak-Kattegat and Baltic Sea,
  2020-2024).

## Scope

* Diets read from scat DNA and prey remains, the GBIF backbone and wide
  sample-by-taxon tables are developed in the `DietView_dev` branch.
