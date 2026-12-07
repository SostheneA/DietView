# DietView 0.1.0

First release. DietView describes predator diets from stomach-content records,
one row per prey record.

## Taxonomy

* `dv_spec()` declares the column roles once; `dv_validate()` checks a table
  against it (missing columns, negative or zero counts, non-numeric weights,
  stomach IDs shared by two predators).
* `dv_prepare()` attaches the taxonomic lineage from rank columns already in
  the data, from a frozen lineage table, or from WoRMS through 'worrms'
  (`dv_taxonomy_worms()`: AphiaID first, then exact and fuzzy names, with
  unaccepted names followed to the valid taxon, cached and logged).
  `dv_taxonomy_report()` lists the matches to review, `dv_lineage_check()`
  flags inconsistent lineages and `dv_cache_clear()` empties the cache.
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
  as a long table or a matrix.
* `dv_overlap()`: Schoener's or Pianka's diet overlap between predators, or
  between strata of one predator. A group with nothing in the chosen
  currency is left out, with a warning.
* `dv_size_diet()`: diet by predator size class, as a table or as stacked
  bars.

## Description, aggregation and outputs

* `dv_summary()` describes the sample of each predator;
  `dv_aggregate_threshold()` merges rare prey up their lineage until every
  category reaches a stated number of stomachs; `dv_matrix()` exports a
  stomach x prey matrix for multivariate analysis.
* `dv_build_html()` writes a self-contained HTML dashboard with searchable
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
