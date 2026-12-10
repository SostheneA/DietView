# DietView: reproducible, resolution-aware analysis of predator stomach-content data

DietView takes a long table of diet records (one row per prey record in
a stomach, scat or sample; visual identifications, DNA barcodes or
metabarcoding reads), harmonizes the prey names against WoRMS or GBIF
(or a lineage table you supply), and shows the whole diet at every rank,
for example as an interactive multi-rank sunburst. Sequence reads are
cleaned in a logged order with
[`dv_filter_reads()`](https://sosthenea.github.io/DietView/dev/reference/dv_filter_reads.md),
and two methods applied to the same units are compared with
[`dv_compare_methods()`](https://sosthenea.github.io/DietView/dev/reference/dv_compare_methods.md).
Every record reaches every rank: a record identified only to a coarse
rank is kept as an explicit unidentified category below that rank, so
each ring accounts for all the material examined and a parent equals the
sum of its children. Diet is summarized as shares of prey records (or
numbers) and of weight at every rank, alongside the classical frequency
of occurrence. Any declared covariate (period, year, size class, length
bins, region, ...) can stratify the views, and
[`dv_digestion_diagnostic()`](https://sosthenea.github.io/DietView/dev/reference/dv_digestion_diagnostic.md)
describes how identification depth changes with digestion state.
Predator-prey links are summarized by
[`dv_foodweb()`](https://sosthenea.github.io/DietView/dev/reference/dv_foodweb.md)
(who eats whom),
[`dv_overlap()`](https://sosthenea.github.io/DietView/dev/reference/dv_overlap.md)
(diet overlap) and
[`dv_size_diet()`](https://sosthenea.github.io/DietView/dev/reference/dv_size_diet.md)
(diet by predator size).

## Details

Main entry points:
[`dv_spec()`](https://sosthenea.github.io/DietView/dev/reference/dv_spec.md),
[`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md),
[`dv_filter_reads()`](https://sosthenea.github.io/DietView/dev/reference/dv_filter_reads.md),
[`dv_tree()`](https://sosthenea.github.io/DietView/dev/reference/dv_tree.md),
[`dv_build_tree()`](https://sosthenea.github.io/DietView/dev/reference/dv_build_tree.md),
[`dv_sunburst()`](https://sosthenea.github.io/DietView/dev/reference/dv_sunburst.md),
[`dv_resolution()`](https://sosthenea.github.io/DietView/dev/reference/dv_resolution.md),
[`dv_digestion_diagnostic()`](https://sosthenea.github.io/DietView/dev/reference/dv_digestion_diagnostic.md),
[`dv_foodweb()`](https://sosthenea.github.io/DietView/dev/reference/dv_foodweb.md),
[`dv_compare_methods()`](https://sosthenea.github.io/DietView/dev/reference/dv_compare_methods.md),
[`dv_export_dashboard()`](https://sosthenea.github.io/DietView/dev/reference/dv_export_dashboard.md),
[`run_dietview()`](https://sosthenea.github.io/DietView/dev/reference/run_dietview.md).

## See also

Useful links:

- <https://github.com/SostheneA/DietView>

- <https://sosthenea.github.io/DietView/>

- Report bugs at <https://github.com/SostheneA/DietView/issues>

## Author

**Maintainer**: Sosthène A. V. Akia <akiasosthene@gmail.com>

Authors:

- Sosthène A. V. Akia <akiasosthene@gmail.com>

Other contributors:

- His Majesty the King in Right of Canada (Represented by the Minister
  of the Department of Fisheries and Oceans) \[copyright holder\]

- CADI Gulf Center \[contributor\]
