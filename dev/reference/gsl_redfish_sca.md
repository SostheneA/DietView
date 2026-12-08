# Beaked redfish stomachs examined by eye and by DNA: visual examination

The prey found by visual examination in the stomachs of 185 beaked
redfish (*Sebastes mentella* and *S. fasciatus*) caught in the estuary
and northern Gulf of St. Lawrence, weighed (g) and identified to the
lowest possible rank at the Maurice-Lamontagne Institute (Fisheries and
Oceans Canada). The same stomachs were analysed by COI DNA
metabarcoding: see
[gsl_redfish_dna](https://sosthenea.github.io/DietView/dev/reference/gsl_redfish_dna.md).
The `sample_id` values are shared, so the two methods can be compared
stomach by stomach with
[`dv_compare_methods()`](https://sosthenea.github.io/DietView/dev/reference/dv_compare_methods.md).
One row per prey type in a stomach.

## Usage

``` r
gsl_redfish_sca
```

## Format

A data frame with 287 rows and 7 columns:

- sample_id:

  Stomach identifier, `"RF"` and the authors' fish number.

- predator, predator_latin:

  "Beaked redfish", "Sebastes spp.".

- size_class:

  Factor: `"< 20 cm"`, `"20-30 cm"`, `">= 30 cm"`.

- taxon_reported:

  The prey column of the original sheet.

- prey_name:

  The prey name used for the lineage (`NA`: unidentified).

- prey_weight_g:

  Prey mass (g).

## Source

Brown-Vuillemin, S., Bernatchez, L., Normandeau, E., Hernandez, C.,
Chabot, D., Tremblay, R., Sirois, P., Nozères, C., & Robert, D. (2022).
Data from: DNA metabarcoding improves the taxonomical resolution of
visually determined diet composition of beaked redfish (*Sebastes* sp.).
Dryad.
[doi:10.5061/dryad.37pvmcvpr](https://doi.org/10.5061/dryad.37pvmcvpr) ,
released under CC0 1.0; see `data-raw/gsl_redfish.R`. Study:
Brown-Vuillemin et al. (2025), *Environmental DNA*, 7, e70045.
[doi:10.1002/edn3.70045](https://doi.org/10.1002/edn3.70045)

## Details

The original column names had lost their spaces
(`"Calanushyperboreus"`); they are kept in `taxon_reported` and mapped
to WoRMS names in `prey_name`. The two French labels for unidentified
fish (`"Poissonnonidentifie"`) and unidentifiable prey
(`"Proiesnonidentifiables"`) become `"Teleostei"` and a missing name (a
fully unidentified record); `"DendrobranchiataCaridea"` becomes
`"Decapoda"`, and `"Gammaridea"`, a suborder no longer used in WoRMS,
becomes `"Amphipoda"`.

## See also

[gsl_redfish_dna](https://sosthenea.github.io/DietView/dev/reference/gsl_redfish_dna.md),
[gsl_redfish_lineage](https://sosthenea.github.io/DietView/dev/reference/gsl_redfish_lineage.md),
[`dv_compare_methods()`](https://sosthenea.github.io/DietView/dev/reference/dv_compare_methods.md).

## Examples

``` r
ranks <- c("kingdom", "phylum", "class", "order", "family", "genus", "species")
spec <- dv_spec(predator = "predator", stomach = "sample_id",
                prey_name = "prey_name", weight = "prey_weight_g",
                covariates = "size_class")
prep <- dv_prepare(gsl_redfish_sca, spec, taxonomy = "table",
                   lineage = gsl_redfish_lineage[c("prey_name", ranks)],
                   verbose = FALSE)
#> Warning: 14 record(s) have no usable prey key and cannot be placed in any taxon.
dv_rank_table(dv_tree(prep), "Order")[1:5, ]
#>        label value_item value_occ   pct_occ   value_w     pct_w
#> 13 Calanoida          5       106 36.933798  8.536165 18.404273
#> 16  Decapoda          4        41 14.285714 20.556952 44.321514
#> 19        NA          1        40 13.937282  4.750588 10.242435
#> 15 Amphipoda          5        37 12.891986  3.626182  7.818176
#> 18    Mysida          3        24  8.362369  1.391274  2.999635
```
