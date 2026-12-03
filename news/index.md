# Changelog

## DietView 0.1.0

- Initial CRAN release.

### Focus: predator-prey relationships

- New
  [`dv_foodweb()`](https://sosthenea.github.io/DietView/reference/dv_foodweb.md):
  the predator x prey food web at any rank, as a long table or a matrix,
  with frequency of occurrence and the shares of records, individuals
  and weight side by side.
- New
  [`dv_overlap()`](https://sosthenea.github.io/DietView/reference/dv_overlap.md):
  diet overlap between predators, or between strata of one predator
  (periods, size classes), with Schoener’s or Pianka’s index;
  unidentified material is left out by default.
- New
  [`dv_size_diet()`](https://sosthenea.github.io/DietView/reference/dv_size_diet.md):
  diet composition by predator size class, as a table or as stacked
  bars, one panel per predator.
- New
  [`dv_iri()`](https://sosthenea.github.io/DietView/reference/dv_iri.md):
  %IRI (Pinkas et al. 1971) and %PSIRI (Brown et al. 2012).
- New article “Predator-prey relationships: food web, overlap, size and
  %IRI”.
- One flat color per taxon is now the default of
  [`dv_sunburst()`](https://sosthenea.github.io/DietView/reference/dv_sunburst.md),
  [`dv_build_html()`](https://sosthenea.github.io/DietView/reference/dv_build_html.md),
  [`run_dietview()`](https://sosthenea.github.io/DietView/reference/run_dietview.md)
  and
  [`dv_script()`](https://sosthenea.github.io/DietView/reference/dv_script.md)
  ([`dv_palette()`](https://sosthenea.github.io/DietView/reference/dv_palette.md),
  which now sorts the labels so a taxon’s color does not depend on their
  order).
  [`dv_palette_tree()`](https://sosthenea.github.io/DietView/reference/dv_palette_tree.md),
  the shading by lineage, is the alternative.
  [`dv_build_html()`](https://sosthenea.github.io/DietView/reference/dv_build_html.md)
  takes `colors`, as
  [`dv_sunburst()`](https://sosthenea.github.io/DietView/reference/dv_sunburst.md)
  does.
- Removed `dv_deploy()`: give `dv_build_html(output = )` a path in the
  folder you serve.
- Removed the survey-catch and benthic-community case studies, and the
  mentions of catch and community data: DietView describes predator
  diets, from stomachs, scat DNA or prey remains.

### Example data

- New datasets `sgsl_diet` and `sgsl_lineage`: 42,126 prey records from
  15,854 stomachs of 40 fish species from the September bottom-trawl
  survey of the southern Gulf of St. Lawrence (Fisheries and Oceans
  Canada, 2004-2006 and 2018-2019), with their frozen WoRMS lineage. The
  vignettes “Getting started”, “Identification depth and digestion” and
  “Building a self-contained diet dashboard”, and the articles on
  covariates, species cards, the Shiny app and the guided tour, now use
  them. The ICES data stay for the ICES case study and the articles that
  need empty stomachs.
- New article “Rebuilding the CADI diet explorer with DietView”: five
  commercial fish of the survey, shown as two explorers published with
  the pkgdown site, the dashboard
  [`dv_build_html()`](https://sosthenea.github.io/DietView/reference/dv_build_html.md)
  writes in one call and the diet explorer website DietView grew out of,
  now computed by DietView.

### Beyond stomach contents

- `dv_prepare(taxonomy = "gbif")` and the new
  [`dv_taxonomy_gbif()`](https://sosthenea.github.io/DietView/reference/dv_taxonomy_gbif.md)
  resolve prey against the GBIF Backbone Taxonomy (all kingdoms), for
  terrestrial and freshwater diets. Same rules as WoRMS: key, exact
  name, then fuzzy name, a per-prey provenance log, an on-disk cache and
  [`dv_taxonomy_report()`](https://sosthenea.github.io/DietView/reference/dv_taxonomy_report.md).
  GBIF adds two review flags: `"higherrank"` matches and
  `low_confidence`. No new dependency.
- [`dv_parse_lineage()`](https://sosthenea.github.io/DietView/reference/dv_parse_lineage.md)
  splits lineage strings from metabarcoding pipelines (QIIME 2, DADA2,
  SILVA, MIDORI, BOLD, BLAST) into rank columns, so the reference
  taxonomy used for assignment (NCBI, SILVA, BOLD…) can be kept with
  `taxonomy = "columns"`.
- [`dv_from_wide()`](https://sosthenea.github.io/DietView/reference/dv_from_wide.md)
  reshapes wide sample-by-taxon tables (ASV/OTU tables, counts of prey
  remains) into the long format and joins sample metadata.
- `dv_spec(weight_type = )`: `"mass"` (default), `"reads"` (pooled read
  share) or `"rra"` (relative read abundance, the mean over samples of
  per-sample read proportions). Labels of the weight views follow.
- [`dv_resolution()`](https://sosthenea.github.io/DietView/reference/dv_resolution.md):
  the finest rank each record reaches, by any grouping, without needing
  a digestion column (the identification-resolution diagnostic for DNA
  data);
  [`dv_digestion_diagnostic()`](https://sosthenea.github.io/DietView/reference/dv_digestion_diagnostic.md)
  now builds on it, and the Shiny app shows a “Resolution” tab when
  there is no digestion column.
- `dv_spec(unit_label = )`: names the sampling unit (“scat”, “pellet”,
  “sample”…) in messages, printouts, the dashboard and the Shiny app.
  Argument and column names are unchanged.
- New example data: `salish_seal_dna` and `salish_seal_lineage`, the DNA
  metabarcoding diet of 4,625 Salish Sea harbour seal scats (Thomas et
  al. 2022, CC0).
- [`dv_cache_clear()`](https://sosthenea.github.io/DietView/reference/dv_cache_clear.md)
  gains `source = c("all", "worms", "gbif")`.
- WoRMS ranks with a qualifier, such as `"Phylum (Division)"` for plants
  and algae, are now read: Chlorophyta and other plant taxa keep their
  phylum. Run
  [`dv_cache_clear()`](https://sosthenea.github.io/DietView/reference/dv_cache_clear.md)
  once if lineages were cached by an earlier build.
- A WoRMS or GBIF cache written by an earlier build, with time stamps in
  another format, no longer stops
  [`dv_taxonomy_worms()`](https://sosthenea.github.io/DietView/reference/dv_taxonomy_worms.md),
  [`dv_taxonomy_gbif()`](https://sosthenea.github.io/DietView/reference/dv_taxonomy_gbif.md)
  or
  [`dv_prepare()`](https://sosthenea.github.io/DietView/reference/dv_prepare.md):
  such entries are treated as expired and looked up again.
- New article: “Beyond stomachs: diets from scat DNA and prey remains”.
- [`dv_prepare()`](https://sosthenea.github.io/DietView/reference/dv_prepare.md)
  gains `marine_only`, passed to
  [`dv_taxonomy_worms()`](https://sosthenea.github.io/DietView/reference/dv_taxonomy_worms.md):
  set it to `FALSE` to match freshwater or terrestrial prey names in
  WoRMS.
- `dv_digestion_diagnostic(by = )` names the split column after the
  covariate (e.g. `period`) instead of `by`.
- Lineage gaps are described in the hover text as absent from “the
  reference taxonomy”, not from WoRMS, since they also arise with GBIF
  and lineage tables.
- `taxonomy = "table"` matches numeric prey keys whatever their storage
  type (a double `100000` now matches an integer `100000`).
- Messages about sampling units follow `unit_label` (“scat”, “sample”…).
