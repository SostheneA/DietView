# Frozen WoRMS lineage for the redfish data

The lineage (kingdom to species) of every `prey_name` of
[gsl_redfish_dna](https://sosthenea.github.io/DietView/dev/reference/gsl_redfish_dna.md)
and
[gsl_redfish_sca](https://sosthenea.github.io/DietView/dev/reference/gsl_redfish_sca.md),
resolved against WoRMS with
[`dv_taxonomy_worms()`](https://sosthenea.github.io/DietView/dev/reference/dv_taxonomy_worms.md)
(`marine_only = FALSE`, so the contaminants are placed too). Two names
were given their AphiaID: *Boreomysis arctica*, which WoRMS writes with
its subgenus, and *Rossia*, pinned to the bobtail squid as the name is
also a diatom genus. Seven terrestrial insect and fungus names are not
in WoRMS and keep `NA` ranks.

## Usage

``` r
gsl_redfish_lineage
```

## Format

A data frame with 152 rows and 10 columns: `prey_name`, the seven ranks
`kingdom` to `species`, `aphia_id` and `match_type` (see
[`dv_taxonomy_worms()`](https://sosthenea.github.io/DietView/dev/reference/dv_taxonomy_worms.md)).

## Source

World Register of Marine Species (WoRMS,
<https://www.marinespecies.org>), retrieved 2026-12-07; see
`data-raw/gsl_redfish.R`.

## Examples

``` r
table(gsl_redfish_lineage$kingdom, useNA = "ifany")
#> 
#>  Animalia Chromista     Fungi   Plantae  Protozoa      <NA> 
#>       138         1         4         1         1         7 
```
