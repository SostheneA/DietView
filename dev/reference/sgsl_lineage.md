# Frozen WoRMS lineage for the southern Gulf of St. Lawrence data

The taxonomic lineage (kingdom to species) of every AphiaID in
[sgsl_diet](https://sosthenea.github.io/DietView/dev/reference/sgsl_diet.md),
as validated in WoRMS when the data were compiled. Pass it to
[`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md)
with `taxonomy = "table"`: its key column, `prey_aphia_id`, has the same
name as the prey key of
[sgsl_diet](https://sosthenea.github.io/DietView/dev/reference/sgsl_diet.md).
A taxon that is itself above species (e.g. "Crustacea", a subphylum) has
`NA` at the finer ranks, which DietView shows as the unidentified share
of that branch. WoRMS gives no order to a few families (e.g. the
polychaete families Capitellidae and Maldanidae) and no class to
Sipuncula;
[`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md)
shows those as gray lineage gaps such as `"Annelida (no class)"`, not as
unidentified material.

## Usage

``` r
sgsl_lineage
```

## Format

A data frame with 321 rows and 10 columns: `prey_aphia_id`,
`scientific_name`, `worms_rank` (the WoRMS rank of the name), then the
seven ranks `kingdom`, `phylum`, `class`, `order`, `family`, `genus`,
`species`.

## Source

World Register of Marine Species (WoRMS,
<https://www.marinespecies.org>), as compiled with
[sgsl_diet](https://sosthenea.github.io/DietView/dev/reference/sgsl_diet.md).

## Details

[`dv_lineage_check()`](https://sosthenea.github.io/DietView/dev/reference/dv_lineage_check.md)
flags one pair of bivalve orders, Cardiida and Carditida, as possible
spelling variants: both are valid orders.

## Examples

``` r
sgsl_lineage[sgsl_lineage$scientific_name %in% c("Crustacea", "Pandalus borealis"), ]
#>     prey_aphia_id   scientific_name worms_rank  kingdom     phylum        class
#> 37           1066         Crustacea  subphylum Animalia Arthropoda         <NA>
#> 143        107649 Pandalus borealis    species Animalia Arthropoda Malacostraca
#>        order     family    genus           species
#> 37      <NA>       <NA>     <NA>              <NA>
#> 143 Decapoda Pandalidae Pandalus Pandalus borealis
```
