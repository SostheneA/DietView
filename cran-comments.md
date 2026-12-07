## Submission summary

This is a new submission of DietView (version 0.1.0), a package for
interactive, hierarchical visualization of predator diet data from stomach
contents.

## R CMD check results

0 errors | 0 warnings | 1 note

* This is a new submission.
* Possibly misspelled words in DESCRIPTION: "WoRMS" (World Register of Marine
  Species, cited with its DOI), "Pianka" and "Schoener" (authors of the
  overlap indices). All are correct.

## Test environments

The results below predate the December 2026 pruning of the package; rerun
win-builder (release and devel) before submitting and update them.

* Local: Windows 11 x64, R 4.5.2, `R CMD check --as-cran`:
  0 errors | 0 warnings | 1 note ("unable to verify current time", caused by
  the local network)
* win-builder, R-release (4.6.2, 2026-10-29 ucrt): 0 errors | 0 warnings |
  1 note (new submission; possibly misspelled words, see below)
* win-builder, R-devel (2026-11-17 r90926 ucrt): 0 errors | 0 warnings |
  1 note (new submission; possibly misspelled words, see below)

## Notes for the CRAN team

* "sunburst" in the Description is the name of a chart type, not a misspelling.
  'WoRMS', 'worrms', 'shiny' and 'plotly' are in single quotes as data source
  and software names.
* The suggested packages (worrms, shiny, DT, withr; rmarkdown for the
  vignettes) are used conditionally via requireNamespace(..., quietly = TRUE)
  in the code and testthat::skip_if_not_installed() in the tests; none is
  needed for the core pipeline.
* The optional taxonomy path (dv_taxonomy_worms(), dv_prepare(taxonomy =
  "worms")) and the optional species-card photo lookups
  (dv_species_card_assets(), dv_build_html(photo_source = )) access the
  internet. Their examples are not run, the tests mock every
  network call, and the executed vignettes run offline on bundled data. The
  lookup caches are written to tools::R_user_dir("DietView", "cache") only
  when the user calls these functions; cache_dir = NULL disables them.
* Bundled data: the ICES example data (ICES Stomach Content Database, via the
  MIT-licensed R package stomachr, CC BY 4.0) and the southern Gulf of St.
  Lawrence survey data (Fisheries and Oceans Canada, Open Government Licence -
  Canada). Both are documented with their source.
* The examples of dv_build_html() write their HTML file to tempdir().

## Reverse dependencies

None (new submission).
