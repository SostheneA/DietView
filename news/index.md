# Changelog

## DietView 0.1.0

First release. DietView describes predator diets from stomach-content
records, one row per prey record.

### Taxonomy

- [`dv_spec()`](https://sosthenea.github.io/DietView/reference/dv_spec.md)
  declares the column roles once;
  [`dv_validate()`](https://sosthenea.github.io/DietView/reference/dv_validate.md)
  checks a table against it (missing columns, negative or zero counts,
  non-numeric weights, stomach IDs shared by two predators).
- [`dv_prepare()`](https://sosthenea.github.io/DietView/reference/dv_prepare.md)
  attaches the taxonomic lineage from rank columns already in the data,
  from a frozen lineage table, or from WoRMS through ‘worrms’
  ([`dv_taxonomy_worms()`](https://sosthenea.github.io/DietView/reference/dv_taxonomy_worms.md):
  AphiaID first, then exact and fuzzy names, with unaccepted names
  followed to the valid taxon, cached and logged).
  [`dv_taxonomy_report()`](https://sosthenea.github.io/DietView/reference/dv_taxonomy_report.md)
  lists the matches to review,
  [`dv_lineage_check()`](https://sosthenea.github.io/DietView/reference/dv_lineage_check.md)
  flags inconsistent lineages and
  [`dv_cache_clear()`](https://sosthenea.github.io/DietView/reference/dv_cache_clear.md)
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

- [`dv_tree()`](https://sosthenea.github.io/DietView/reference/dv_tree.md)
  and
  [`dv_build_tree()`](https://sosthenea.github.io/DietView/reference/dv_build_tree.md)
  build the multi-rank tree: every record reaches every rank,
  unidentified material is an explicit `"NA"` category, and each rank
  sums to 100% in records (or individuals) and in weight.
  [`dv_rank_table()`](https://sosthenea.github.io/DietView/reference/dv_rank_table.md)
  gives the table of one rank.
- [`dv_sunburst()`](https://sosthenea.github.io/DietView/reference/dv_sunburst.md)
  draws the tree, with one flat color per taxon
  ([`dv_palette()`](https://sosthenea.github.io/DietView/reference/dv_palette.md)),
  the same in every panel.
- [`dv_resolution()`](https://sosthenea.github.io/DietView/reference/dv_resolution.md)
  and
  [`dv_digestion_diagnostic()`](https://sosthenea.github.io/DietView/reference/dv_digestion_diagnostic.md)
  report how deep the identification goes, overall, by any grouping and
  by digestion stage.

### Predator-prey relationships

- [`dv_foodweb()`](https://sosthenea.github.io/DietView/reference/dv_foodweb.md):
  predator x prey at any rank, with the frequency of occurrence and the
  shares of records, individuals and weight side by side, as a long
  table or a matrix.
- [`dv_overlap()`](https://sosthenea.github.io/DietView/reference/dv_overlap.md):
  Schoener’s or Pianka’s diet overlap between predators, or between
  strata of one predator. A group with nothing in the chosen currency is
  left out, with a warning.
- [`dv_size_diet()`](https://sosthenea.github.io/DietView/reference/dv_size_diet.md):
  diet by predator size class, as a table or as stacked bars.

### Description, aggregation and outputs

- [`dv_summary()`](https://sosthenea.github.io/DietView/reference/dv_summary.md)
  describes the sample of each predator;
  [`dv_aggregate_threshold()`](https://sosthenea.github.io/DietView/reference/dv_aggregate_threshold.md)
  merges rare prey up their lineage until every category reaches a
  stated number of stomachs;
  [`dv_matrix()`](https://sosthenea.github.io/DietView/reference/dv_matrix.md)
  exports a stomach x prey matrix for multivariate analysis.
- [`dv_build_html()`](https://sosthenea.github.io/DietView/reference/dv_build_html.md)
  writes a self-contained HTML dashboard with searchable predator cards;
  [`dv_species_card_assets()`](https://sosthenea.github.io/DietView/reference/dv_species_card_assets.md)
  gives each card a photo from a local file, iNaturalist or Wikimedia
  Commons, credited with its author and license.
  [`run_dietview()`](https://sosthenea.github.io/DietView/reference/run_dietview.md)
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
