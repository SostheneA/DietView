# Beaked redfish stomachs examined by eye and by DNA: COI metabarcoding reads

Sequence reads of the COI (cytochrome c oxidase I) DNA metabarcoding of
the 185 beaked redfish stomachs of
[gsl_redfish_sca](https://sosthenea.github.io/DietView/dev/reference/gsl_redfish_sca.md),
one row per taxon in a stomach. Reads matching several species equally
well were assigned by the authors' pipeline (Barque) to the higher taxon
they share, so some rows are a genus or a family.

## Usage

``` r
gsl_redfish_dna
```

## Format

A data frame with 2,695 rows and 7 columns:

- sample_id:

  Stomach identifier, shared with
  [gsl_redfish_sca](https://sosthenea.github.io/DietView/dev/reference/gsl_redfish_sca.md).

- predator, predator_latin:

  "Beaked redfish", "Sebastes spp.".

- size_class:

  Factor: `"< 20 cm"`, `"20-30 cm"`, `">= 30 cm"`.

- taxon_reported:

  The taxon column of the original sheet.

- prey_name:

  The name used for the lineage: `" sp."` removed, one misspelling
  corrected (`"Dinoflagelatta"`); `NA` for unassigned reads.

- reads:

  Sequence reads.

## Source

As
[gsl_redfish_sca](https://sosthenea.github.io/DietView/dev/reference/gsl_redfish_sca.md).

## Details

Nothing was filtered: the table holds the predator's own DNA
(*Sebastes*), a parasite (*Anisakis simplex*), dinoflagellates, fungi,
insects, mammals (human, cattle, dog, pig, cat) and 87 records of
unassigned reads, as metabarcoding tables do. Clean them with
[`dv_filter_reads()`](https://sosthenea.github.io/DietView/dev/reference/dv_filter_reads.md)
before any summary; the article "Two methods, the same stomachs" shows
how, and how much each step changes.

## See also

[`dv_filter_reads()`](https://sosthenea.github.io/DietView/dev/reference/dv_filter_reads.md),
[`dv_compare_methods()`](https://sosthenea.github.io/DietView/dev/reference/dv_compare_methods.md).

## Examples

``` r
# share of the reads that are not prey of a redfish
d <- merge(gsl_redfish_dna, gsl_redfish_lineage, by = "prey_name", all.x = TRUE)
tapply(d$reads, d$kingdom, sum, na.rm = TRUE) / sum(d$reads)
#>     Animalia    Chromista        Fungi      Plantae     Protozoa 
#> 9.183880e-01 4.175517e-02 3.894601e-02 1.855272e-05 1.782517e-05 
```
