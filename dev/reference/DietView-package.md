# DietView: reproducible, resolution-aware analysis of predator stomach-content data

DietView takes a long table of diet records (one row per prey record in
a stomach, scat, pellet or sample: visual identifications, DNA barcodes
or metabarcoding reads, volumes, or contributions estimated upstream by
a mixing model), harmonizes the prey names against WoRMS or GBIF (or a
lineage table you supply), and shows the whole diet at every rank. The
quantity of each record is declared once with `dv_spec(weight_type = )`,
and every result is computed only where it is meaningful for it. Every
record reaches every rank: a record identified only to a coarse rank is
kept as an explicit unidentified category below that rank, so each ring
of a sunburst accounts for all the material examined.

## Details

Descriptive metrics return a
[dv_result](https://sosthenea.github.io/DietView/dev/reference/dv_result.md)
with its provenance and, on request, bootstrap intervals:
[`dv_composition()`](https://sosthenea.github.io/DietView/dev/reference/dv_composition.md)
(%FO, %N, %W, IRI, %PSIRI),
[`dv_diversity()`](https://sosthenea.github.io/DietView/dev/reference/dv_diversity.md),
[`dv_accumulation()`](https://sosthenea.github.io/DietView/dev/reference/dv_accumulation.md),
[`dv_overlap()`](https://sosthenea.github.io/DietView/dev/reference/dv_overlap.md),
[`dv_network_metrics()`](https://sosthenea.github.io/DietView/dev/reference/dv_network_metrics.md),
[`dv_turnover()`](https://sosthenea.github.io/DietView/dev/reference/dv_turnover.md),
[`dv_selectivity()`](https://sosthenea.github.io/DietView/dev/reference/dv_selectivity.md)
and
[`dv_prey_size()`](https://sosthenea.github.io/DietView/dev/reference/dv_prey_size.md).
Predator-prey tables come from
[`dv_foodweb()`](https://sosthenea.github.io/DietView/dev/reference/dv_foodweb.md)
and
[`dv_size_diet()`](https://sosthenea.github.io/DietView/dev/reference/dv_size_diet.md);
[`dv_resolution()`](https://sosthenea.github.io/DietView/dev/reference/dv_resolution.md)
and
[`dv_digestion_diagnostic()`](https://sosthenea.github.io/DietView/dev/reference/dv_digestion_diagnostic.md)
describe identification depth;
[`dv_filter_reads()`](https://sosthenea.github.io/DietView/dev/reference/dv_filter_reads.md)
and
[`dv_compare_methods()`](https://sosthenea.github.io/DietView/dev/reference/dv_compare_methods.md)
handle DNA data. DietView fits no model that needs biological parameters
from outside the data.

Main entry points:
[`dv_spec()`](https://sosthenea.github.io/DietView/dev/reference/dv_spec.md),
[`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md),
[`dv_composition()`](https://sosthenea.github.io/DietView/dev/reference/dv_composition.md),
[`dv_tree()`](https://sosthenea.github.io/DietView/dev/reference/dv_tree.md),
[`dv_sunburst()`](https://sosthenea.github.io/DietView/dev/reference/dv_sunburst.md),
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
