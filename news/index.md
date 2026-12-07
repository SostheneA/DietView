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
- New article “Predator-prey relationships: food web, overlap and size”.
- One flat color per taxon is the only palette of
  [`dv_sunburst()`](https://sosthenea.github.io/DietView/reference/dv_sunburst.md),
  [`dv_build_html()`](https://sosthenea.github.io/DietView/reference/dv_build_html.md)
  and
  [`run_dietview()`](https://sosthenea.github.io/DietView/reference/run_dietview.md)
  ([`dv_palette()`](https://sosthenea.github.io/DietView/reference/dv_palette.md),
  which now sorts the labels so a taxon’s color does not depend on their
  order).
  [`dv_build_html()`](https://sosthenea.github.io/DietView/reference/dv_build_html.md)
  takes `colors`, as
  [`dv_sunburst()`](https://sosthenea.github.io/DietView/reference/dv_sunburst.md)
  does.
- Removed `dv_deploy()`: give `dv_build_html(output = )` a path in the
  folder you serve.
- Removed the survey-catch and benthic-community case studies, and the
  mentions of catch and community data: DietView describes predator
  diets, from stomachs, scat DNA or prey remains.

### Pruned: what does not describe a diet

- Removed the empty-stomach (vacuity) machinery: the `stomachs` and
  `empty_col` arguments of
  [`dv_prepare()`](https://sosthenea.github.io/DietView/reference/dv_prepare.md),
  the vacuity columns of
  [`dv_summary()`](https://sosthenea.github.io/DietView/reference/dv_summary.md),
  `dv_fo_table(denominator = "examined")`, `dv_matrix(include_empty = )`
  and the `ices_stomachs` dataset. Vacuity describes feeding activity,
  not diet; %FO is over the stomachs holding prey.
- Removed `dv_fo_table()`:
  [`dv_foodweb()`](https://sosthenea.github.io/DietView/reference/dv_foodweb.md)
  gives %FO (`pct_fo`) next to the other currencies, and the Shiny app’s
  frequency-of-occurrence tab uses it.
- Removed `dv_prey_accumulation()`: sampling sufficiency is outside the
  description of a diet.
- Removed `dv_iri()` (%IRI, %PSIRI): composite indices that mix
  currencies;
  [`dv_foodweb()`](https://sosthenea.github.io/DietView/reference/dv_foodweb.md)
  reports %FO, %N and %W side by side.
- Dashboard cards now show the predator’s Latin name. `knitr` moves to
  Suggests (photos are embedded without it).
- Removed `dv_palette_tree()`, `dv_threshold_sweep()` (a loop over
  [`dv_aggregate_threshold()`](https://sosthenea.github.io/DietView/reference/dv_aggregate_threshold.md)),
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

- [`dv_overlap()`](https://sosthenea.github.io/DietView/reference/dv_overlap.md)
  leaves out, with a warning, a group with nothing in the chosen
  currency (e.g. no weight recorded). It used to give it an all-zero
  diet, hence a Schoener index of 0.5 and a Pianka index of NaN against
  every other group.
- [`dv_validate()`](https://sosthenea.github.io/DietView/reference/dv_validate.md)
  warns on counts of 0: a prey record holds at least one individual, so
  an uncounted prey counts as 1.
- `sgsl_diet$prey_count` is 1, no longer 0, for the 2,469 records whose
  prey were not counted in the source: a prey present is at least one
  individual.
- [`dv_size_diet()`](https://sosthenea.github.io/DietView/reference/dv_size_diet.md)
  colors each prey as the sunburst and the dashboard do (the palette of
  every taxon of `prep`), no longer from the prey shown only.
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
  [`dv_build_html()`](https://sosthenea.github.io/DietView/reference/dv_build_html.md)
  writes in one call and the diet explorer website DietView grew out of,
  now computed by DietView.

### Scope: stomach contents

- Diets read from scat DNA and prey remains (the `weight_type` and
  `unit_label` arguments of
  [`dv_spec()`](https://sosthenea.github.io/DietView/reference/dv_spec.md),
  `dv_from_wide()`, `dv_parse_lineage()`, the `salish_seal_dna` data and
  their four articles), and the GBIF Backbone (`dv_taxonomy_gbif()`,
  `dv_prepare(taxonomy = "gbif")`) are developed in the `DietView_dev`
  branch, not released in 0.1.0.

### Taxonomy and resolution

- [`dv_resolution()`](https://sosthenea.github.io/DietView/reference/dv_resolution.md):
  the finest rank each record reaches, by any grouping, without needing
  a digestion column;
  [`dv_digestion_diagnostic()`](https://sosthenea.github.io/DietView/reference/dv_digestion_diagnostic.md)
  now builds on it, and the Shiny app shows a “Resolution” tab when
  there is no digestion column.
- WoRMS ranks with a qualifier, such as `"Phylum (Division)"` for plants
  and algae, are now read: Chlorophyta and other plant taxa keep their
  phylum. Run
  [`dv_cache_clear()`](https://sosthenea.github.io/DietView/reference/dv_cache_clear.md)
  once if lineages were cached by an earlier build.
- A WoRMS cache written by an earlier build, with time stamps in another
  format, no longer stops
  [`dv_taxonomy_worms()`](https://sosthenea.github.io/DietView/reference/dv_taxonomy_worms.md)
  or
  [`dv_prepare()`](https://sosthenea.github.io/DietView/reference/dv_prepare.md):
  such entries are treated as expired and looked up again.
- [`dv_prepare()`](https://sosthenea.github.io/DietView/reference/dv_prepare.md)
  gains `marine_only`, passed to
  [`dv_taxonomy_worms()`](https://sosthenea.github.io/DietView/reference/dv_taxonomy_worms.md):
  set it to `FALSE` to match freshwater or terrestrial prey names in
  WoRMS.
- `dv_digestion_diagnostic(by = )` names the split column after the
  covariate (e.g. `period`) instead of `by`.
- Lineage gaps are described in the hover text as absent from “the
  reference taxonomy”, not from WoRMS, since they also arise with
  lineage tables.
- `taxonomy = "table"` matches numeric prey keys whatever their storage
  type (a double `100000` now matches an integer `100000`).
