# Changelog

## DietView (development version)

### Diet data beyond stomach contents

- Brings in the fixes of the stable version: stomach IDs shared by two
  predators stop the validation; a prey_id that is not a whole number is
  not truncated; a predator or size class without any weight is `NA`,
  not a diet of zeros;
  [`dv_summary()`](https://sosthenea.github.io/DietView/dev/reference/dv_summary.md)
  reports `weight_coverage` and `count_coverage`;
  [`dv_overlap()`](https://sosthenea.github.io/DietView/dev/reference/dv_overlap.md)
  reports the identified `"coverage"` behind each index.

- [`dv_read_filter()`](https://sosthenea.github.io/DietView/dev/reference/dv_read_filter.md):
  a blank is subtracted once per sample and taxon (several ASVs of one
  taxon in a sample no longer receive it several times), and negative or
  infinite read counts are an error.

- [`dv_compare_methods()`](https://sosthenea.github.io/DietView/dev/reference/dv_compare_methods.md):
  a bootstrap resample in which an estimator is undefined is left out of
  its interval instead of being read as a diet of zeros; the summary
  reports the valid resamples of each estimator (`n_boot_valid_share_a`,
  `_share_b`, `_schoener`, `_jaccard`, and their minimum
  `n_boot_valid`). A method with no quantity at all has `NA` shares. The
  help says when a pooled read share equals the mean of the units’
  compositions.

- [`dv_read_filter()`](https://sosthenea.github.io/DietView/dev/reference/dv_read_filter.md):
  a taxon’s count in a blank is its total over the rows of that blank
  (several ASVs add up) before the largest blank is taken; records
  without a sample id are an error.

- New
  [`dv_read_filter()`](https://sosthenea.github.io/DietView/dev/reference/dv_read_filter.md):
  cleans a long table of reads in a fixed order and logs the records and
  reads each step removed: negative controls (`blanks`; the largest
  count of each taxon in a blank is subtracted everywhere), the
  predator’s own DNA, parasites and contaminants (`exclude`, by name or
  by rank), unassigned reads, shallow samples (`min_sample_reads`), taxa
  rare over the whole dataset (`min_taxon_share`) and low-abundance
  records (`min_reads`, `min_rra`). Exclusion comes before the
  thresholds, so they apply to the prey reads.

- New
  [`dv_compare_methods()`](https://sosthenea.github.io/DietView/dev/reference/dv_compare_methods.md):
  compares two methods applied to the same sampling units (visual
  examination and DNA metabarcoding of the same stomachs, hard parts and
  DNA of the same scats) at one rank: frequency of occurrence in each,
  units where both, only one or the other detect each prey, shares of
  the diet, Schoener overlap and mean per-unit Jaccard similarity;
  `by =` repeats it within strata (size classes, areas); `ci = TRUE`
  adds paired bootstrap intervals for every frequency, share and
  difference; `plot = TRUE` draws one method against the other, with the
  intervals as error bars. Labels are built from both datasets together,
  so a homonym is qualified the same way in both.

- New `weight_type = "proportion"` in
  [`dv_spec()`](https://sosthenea.github.io/DietView/dev/reference/dv_spec.md):
  diet proportions made by the user (for example their own combination
  of two DNA markers) are taken as they are and only checked, never
  rescaled. The new `merge_note` argument says how they were made; it is
  printed with the prepared data and shown in the dashboard and the
  Shiny app.

- New data `gsl_redfish_sca`, `gsl_redfish_dna` and
  `gsl_redfish_lineage`: 185 beaked redfish stomachs from the estuary
  and northern Gulf of St. Lawrence, examined by eye and by COI
  metabarcoding (Brown-Vuillemin et al. 2025, CC0), with nothing
  filtered from the reads.

- New articles “Two methods, the same stomachs” (the redfish case study,
  with a sensitivity to the read threshold, bootstrap intervals, the
  comparison by size class and a comparison with the published analysis)
  and “Which diet question, which DietView tool” (the needs documented
  in published diet studies, how to bring in a combination of several
  DNA markers, and what DietView does not do).

- [`dv_taxonomy_worms()`](https://sosthenea.github.io/DietView/dev/reference/dv_taxonomy_worms.md):
  when a name has several accepted WoRMS records and one is an animal,
  the animal is kept (`"Rossia"` is a bobtail squid and a diatom); the
  record stays flagged as a homonym. A species written with its subgenus
  (`"Boreomysis (Boreomysis) arctica"`) is labelled without it. When the
  WoRMS batch name service fails, the names are looked up one by one
  before being reported as failed.

## DietView 0.1.0

- Initial CRAN release.

### Focus: predator-prey relationships

- New
  [`dv_foodweb()`](https://sosthenea.github.io/DietView/dev/reference/dv_foodweb.md):
  the predator x prey food web at any rank, as a long table or a matrix,
  with frequency of occurrence and the shares of records, individuals
  and weight side by side.
- New
  [`dv_overlap()`](https://sosthenea.github.io/DietView/dev/reference/dv_overlap.md):
  diet overlap between predators, or between strata of one predator
  (periods, size classes), with Schoener’s or Pianka’s index;
  unidentified material is left out by default.
- New
  [`dv_size_diet()`](https://sosthenea.github.io/DietView/dev/reference/dv_size_diet.md):
  diet composition by predator size class, as a table or as stacked
  bars, one panel per predator.
- New article “Predator-prey relationships: food web, overlap and size”.
- One flat color per taxon is the only palette of
  [`dv_sunburst()`](https://sosthenea.github.io/DietView/dev/reference/dv_sunburst.md),
  [`dv_build_html()`](https://sosthenea.github.io/DietView/dev/reference/dv_build_html.md)
  and
  [`run_dietview()`](https://sosthenea.github.io/DietView/dev/reference/run_dietview.md)
  ([`dv_palette()`](https://sosthenea.github.io/DietView/dev/reference/dv_palette.md),
  which now sorts the labels so a taxon’s color does not depend on their
  order).
  [`dv_build_html()`](https://sosthenea.github.io/DietView/dev/reference/dv_build_html.md)
  takes `colors`, as
  [`dv_sunburst()`](https://sosthenea.github.io/DietView/dev/reference/dv_sunburst.md)
  does.
- Removed `dv_deploy()`: give `dv_build_html(output = )` a path in the
  folder you serve.
- Removed the survey-catch and benthic-community case studies, and the
  mentions of catch and community data: DietView describes predator
  diets, from stomachs, scat DNA or prey remains.

### Pruned: what does not describe a diet

- Removed the empty-stomach (vacuity) machinery: the `stomachs` and
  `empty_col` arguments of
  [`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md),
  the vacuity columns of
  [`dv_summary()`](https://sosthenea.github.io/DietView/dev/reference/dv_summary.md),
  `dv_fo_table(denominator = "examined")`, `dv_matrix(include_empty = )`
  and the `ices_stomachs` dataset. Vacuity describes feeding activity,
  not diet; %FO is over the stomachs holding prey.
- Removed `dv_fo_table()`:
  [`dv_foodweb()`](https://sosthenea.github.io/DietView/dev/reference/dv_foodweb.md)
  gives %FO (`pct_fo`) next to the other currencies, and the Shiny app’s
  frequency-of-occurrence tab uses it.
- Removed `dv_prey_accumulation()`: sampling sufficiency is outside the
  description of a diet.
- Removed `dv_iri()` (%IRI, %PSIRI): composite indices that mix
  currencies;
  [`dv_foodweb()`](https://sosthenea.github.io/DietView/dev/reference/dv_foodweb.md)
  reports %FO, %N and %W side by side.
- Dashboard cards now show the predator’s Latin name. `knitr` moves to
  Suggests (photos are embedded without it).
- Removed `dv_palette_tree()`, `dv_threshold_sweep()` (a loop over
  [`dv_aggregate_threshold()`](https://sosthenea.github.io/DietView/dev/reference/dv_aggregate_threshold.md)),
  and `dv_add_period()` and `dv_size_bins()` (use
  [`cut()`](https://rdrr.io/r/base/cut.html)).
- `dv_script()` is internal: it writes the script of the Shiny app’s
  Reproduce tab.
- Documentation: the articles “A guided tour”, “Exploring and
  aggregating”, “Covariate stratification”, “Adapting DietView”,
  “Within-rank importance”, “Species identification cards” and “The
  interactive Shiny explorer” are folded into the remaining vignettes
  (the cards and the app now have sections of the dashboard vignette).

### Fixes

- [`dv_overlap()`](https://sosthenea.github.io/DietView/dev/reference/dv_overlap.md)
  leaves out, with a warning, a group with nothing in the chosen
  currency (e.g. no weight recorded). It used to give it an all-zero
  diet, hence a Schoener index of 0.5 and a Pianka index of NaN against
  every other group.
- [`dv_validate()`](https://sosthenea.github.io/DietView/dev/reference/dv_validate.md)
  warns on counts of 0: a prey record holds at least one individual, so
  an uncounted prey counts as 1.
- `sgsl_diet$prey_count` is 1, no longer 0, for the 2,469 records whose
  prey were not counted in the source: a prey present is at least one
  individual.
- [`dv_size_diet()`](https://sosthenea.github.io/DietView/dev/reference/dv_size_diet.md)
  colors each prey as the sunburst and the dashboard do (the palette of
  every taxon of `prep`), no longer from the prey shown only; two prey
  drawn together never share a color.
- The sunburst of “Getting started” is drawn on the website only, so the
  installed package stays under 5 MB.

### Example data

- New datasets `sgsl_diet` and `sgsl_lineage`: 42,126 prey records from
  15,854 stomachs of 40 fish species from the September bottom-trawl
  survey of the southern Gulf of St. Lawrence (Fisheries and Oceans
  Canada, 2004-2006 and 2018-2019), with their frozen WoRMS lineage. The
  vignettes “Getting started”, “Identification depth and digestion” and
  “Building a self-contained diet dashboard” now use them. The ICES data
  stay for the ICES case study.
- New article “Rebuilding the CADI diet explorer with DietView”: five
  commercial fish of the survey, shown as two explorers published with
  the pkgdown site, the dashboard
  [`dv_build_html()`](https://sosthenea.github.io/DietView/dev/reference/dv_build_html.md)
  writes in one call and the diet explorer website DietView grew out of,
  now computed by DietView.

### Beyond stomach contents

- `dv_prepare(taxonomy = "gbif")` and the new
  [`dv_taxonomy_gbif()`](https://sosthenea.github.io/DietView/dev/reference/dv_taxonomy_gbif.md)
  resolve prey against the GBIF Backbone Taxonomy (all kingdoms), for
  terrestrial and freshwater diets. Same rules as WoRMS: key, exact
  name, then fuzzy name, a per-prey provenance log, an on-disk cache and
  [`dv_taxonomy_report()`](https://sosthenea.github.io/DietView/dev/reference/dv_taxonomy_report.md).
  GBIF adds two review flags: `"higherrank"` matches and
  `low_confidence`. No new dependency.
- [`dv_parse_lineage()`](https://sosthenea.github.io/DietView/dev/reference/dv_parse_lineage.md)
  splits lineage strings from metabarcoding pipelines (QIIME 2, DADA2,
  SILVA, MIDORI, BOLD, BLAST) into rank columns, so the reference
  taxonomy used for assignment (NCBI, SILVA, BOLD…) can be kept with
  `taxonomy = "columns"`.
- [`dv_from_wide()`](https://sosthenea.github.io/DietView/dev/reference/dv_from_wide.md)
  reshapes wide sample-by-taxon tables (ASV/OTU tables, counts of prey
  remains) into the long format and joins sample metadata.
- `dv_spec(weight_type = )`: `"mass"` (default), `"reads"` (pooled read
  share) or `"rra"` (relative read abundance, the mean over samples of
  per-sample read proportions). Labels of the weight views follow.
- [`dv_resolution()`](https://sosthenea.github.io/DietView/dev/reference/dv_resolution.md):
  the finest rank each record reaches, by any grouping, without needing
  a digestion column (the identification-resolution diagnostic for DNA
  data);
  [`dv_digestion_diagnostic()`](https://sosthenea.github.io/DietView/dev/reference/dv_digestion_diagnostic.md)
  now builds on it, and the Shiny app shows a “Resolution” tab when
  there is no digestion column.
- `dv_spec(unit_label = )`: names the sampling unit (“scat”, “pellet”,
  “sample”…) in messages, printouts, the dashboard and the Shiny app.
  Argument and column names are unchanged.
- New example data: `salish_seal_dna` and `salish_seal_lineage`, the DNA
  metabarcoding diet of 4,625 Salish Sea harbour seal scats (Thomas et
  al. 2022, CC0).
- [`dv_cache_clear()`](https://sosthenea.github.io/DietView/dev/reference/dv_cache_clear.md)
  gains `source = c("all", "worms", "gbif")`.
- WoRMS ranks with a qualifier, such as `"Phylum (Division)"` for plants
  and algae, are now read: Chlorophyta and other plant taxa keep their
  phylum. Run
  [`dv_cache_clear()`](https://sosthenea.github.io/DietView/dev/reference/dv_cache_clear.md)
  once if lineages were cached by an earlier build.
- A WoRMS or GBIF cache written by an earlier build, with time stamps in
  another format, no longer stops
  [`dv_taxonomy_worms()`](https://sosthenea.github.io/DietView/dev/reference/dv_taxonomy_worms.md),
  [`dv_taxonomy_gbif()`](https://sosthenea.github.io/DietView/dev/reference/dv_taxonomy_gbif.md)
  or
  [`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md):
  such entries are treated as expired and looked up again.
- New article: “Beyond stomachs: diets from scat DNA and prey remains”.
- [`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md)
  gains `marine_only`, passed to
  [`dv_taxonomy_worms()`](https://sosthenea.github.io/DietView/dev/reference/dv_taxonomy_worms.md):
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
