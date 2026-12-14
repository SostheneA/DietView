# Clean sequence reads before summarizing a DNA diet

A DNA metabarcoding table holds more than prey. The predator's own DNA,
the DNA of its parasites, of the prey of its prey, of fungi and of
laboratory or environmental contaminants are amplified alongside; some
samples are sequenced too shallowly to be trusted; very low read counts
are often sequencing or tag-switching noise. Every DNA diet study
removes them before computing frequency of occurrence or relative read
abundance, and the choices change the result: occurrence is sensitive to
the read threshold that defines a detection (Deagle et al. 2019), and
commonly used thresholds change the ecological interpretation
(Littleford-Colquhoun et al. 2022). `dv_filter_reads()` applies these
steps to a long table of reads, in a fixed and reported order, so the
choices are explicit and can be varied.

## Usage

``` r
dv_filter_reads(
  data,
  sample,
  reads,
  exclude = NULL,
  match_cols = NULL,
  drop_unresolved = FALSE,
  blanks = NULL,
  taxon = "prey_name",
  min_sample_reads = 0,
  min_taxon_share = 0,
  min_reads = 1,
  min_rra = 0,
  verbose = TRUE
)
```

## Arguments

- data:

  A long data.frame, one row per taxon in a sample (e.g. from
  [`dv_wide_to_long()`](https://sosthenea.github.io/DietView/dev/reference/dv_wide_to_long.md),
  optionally after
  [`dv_parse_lineage()`](https://sosthenea.github.io/DietView/dev/reference/dv_parse_lineage.md)
  or a join with a lineage table).

- sample:

  Column with the sample (stomach, scat) identifier.

- reads:

  Column with the read counts.

- exclude:

  Optional character vector of taxa to remove: names matched against
  `match_cols`.

- match_cols:

  Columns compared with `exclude` (and used to decide that a record is
  unresolved). Default: the rank columns present in `data` (kingdom to
  species) and `prey_name`, when they exist.

- drop_unresolved:

  Remove records with no name in any of `match_cols` (default `FALSE`).

- blanks:

  Optional identifiers (values of `sample`) of the negative controls.

- taxon:

  With `blanks` or `min_taxon_share`, the column that identifies a taxon
  across samples (default `"prey_name"`).

- min_sample_reads:

  Minimum number of remaining reads for a sample to be kept (default 0:
  no depth threshold).

- min_taxon_share:

  Minimum share of all remaining reads, pooled over samples, for a taxon
  to be kept (default 0: no dataset-wide threshold).

- min_reads:

  Minimum number of reads for a record to be kept (default 1: every
  non-zero record). When `reads` holds shares or percentages (values
  that are not whole numbers), read thresholds do not apply: the default
  then keeps every non-zero record, and setting `min_reads` or
  `min_sample_reads` is an error; use `min_rra`.

- min_rra:

  Minimum share of the sample's remaining reads for a record to be kept
  (default 0: no proportional threshold).

- verbose:

  Print the log.

## Value

`data` without the removed records (and without the control samples),
with the attribute `"read_filter"`: a data.frame with one row per step
(`step`, `records_removed`, `reads_removed`, `samples_emptied`) and, as
its own attributes, `"removed"` (the removed records, with the step that
removed them), `"samples_lost"` and, with `blanks`, `"blank_max"` (the
reads subtracted for each taxon found in a control).

## Details

The steps, in this order (each one only if asked):

1.  **controls** - the records of the negative-control samples listed in
    `blanks` (extraction or PCR blanks) are set aside: they are not diet
    samples;

2.  **blanks** - for each taxon (`taxon` column), the largest read count
    it reached in any negative control (its total over the rows of that
    control, so several ASVs of one taxon in a blank add up) is
    subtracted from its reads in every sample, once per sample: when the
    taxon has several rows in a sample (several ASVs), the count is
    subtracted from their total and what is left is shared among the
    rows in proportion to their reads; records left with no reads are
    removed. This is the usual correction for contamination during
    extraction and PCR;

3.  **exclude** - records whose value in any of `match_cols` is one of
    `exclude` are removed (e.g. the predator's genus, `"Homo sapiens"`,
    a kingdom such as `"Fungi"`, a parasite phylum). Matching is exact
    and case-insensitive;

4.  **unresolved** - with `drop_unresolved = TRUE`, records with no name
    at all in `match_cols` are removed (unassigned sequences);

5.  **min_sample_reads** - samples whose remaining reads sum to fewer
    than `min_sample_reads` are removed whole (too shallow to describe a
    diet);

6.  **min_taxon_share** - taxa (`taxon` column) whose reads, pooled over
    all samples, are less than `min_taxon_share` of all remaining reads
    are removed everywhere (a dataset-wide filter, e.g. `0.001` for the
    0.1 % used by Brown-Vuillemin et al. 2025);

7.  **min_reads** - records with fewer reads than `min_reads` are
    removed;

8.  **min_rra** - records whose share of their sample's remaining reads
    is below `min_rra` are removed (e.g. `0.01` for the common 1 %
    threshold).

`min_reads` and `min_rra` apply to each record (row). When one taxon has
several rows in a sample (several ASVs of one species), each row is
tested on its own reads: to apply the threshold to the taxon, sum its
rows first with
[`dv_wide_to_long()`](https://sosthenea.github.io/DietView/dev/reference/dv_wide_to_long.md)`(collapse_by = )`.
A missing read count is read as 0, so the record is removed at the
`min_reads` step.

Exclusion and blank correction come before the thresholds, so the sample
depth and the per-sample shares are those of the prey reads, not of a
total inflated by host DNA or contaminants. Samples left without any
record disappear from the table; they are listed in the log.

The reads are not rescaled: the relative read abundance is computed
afterwards by
[`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md)
with `dv_spec(weight_type = "rra")`, over the reads that were kept. Raw
reads are expected to be whole numbers (other values give a warning).
With `blanks`, the `reads` column holds the reads left after the
subtraction, which are no longer whole numbers where a blank count was
shared among several rows of a taxon.

## References

Deagle, B. E. et al. (2019). Counting with DNA in metabarcoding studies:
how should we convert sequence reads to dietary data? *Molecular
Ecology*, 28, 391-406.
[doi:10.1111/mec.14734](https://doi.org/10.1111/mec.14734)

Littleford-Colquhoun, B. L. et al. (2022). The precautionary principle
and dietary DNA metabarcoding: commonly used abundance thresholds change
ecological interpretation. *Molecular Ecology*, 31, 1615-1626.
[doi:10.1111/mec.16352](https://doi.org/10.1111/mec.16352)

## See also

[`dv_wide_to_long()`](https://sosthenea.github.io/DietView/dev/reference/dv_wide_to_long.md),
[`dv_parse_lineage()`](https://sosthenea.github.io/DietView/dev/reference/dv_parse_lineage.md),
[`dv_compare_methods()`](https://sosthenea.github.io/DietView/dev/reference/dv_compare_methods.md).

## Examples

``` r
# COI reads from 185 redfish stomachs (see ?gsl_redfish_dna)
d <- merge(gsl_redfish_dna, gsl_redfish_lineage, by = "prey_name", all.x = TRUE)
clean <- dv_filter_reads(d, sample = "sample_id", reads = "reads",
  exclude = c("Sebastes",                  # the predator's own DNA
              "Nematoda",                  # parasites (Anisakis)
              "Fungi", "Insecta", "Mammalia", "Chromista"),
  drop_unresolved = TRUE, min_sample_reads = 1000, min_rra = 0.01)
#> Read filter: kept 515 of 2695 records (91.0% of 19,242,457 reads) in 173 of 185 samples.
#>   exclude            583 records, 1,609,033 reads
#>   unresolved          87 records, 7,358 reads
#>   min_sample_reads    86 records, 2,122 reads, 12 sample(s) emptied
#>   min_rra           1424 records, 112,814 reads
attr(clean, "read_filter")
#>               step records_removed reads_removed samples_emptied
#> 1          exclude             583       1609033               0
#> 2       unresolved              87          7358               0
#> 3 min_sample_reads              86          2122              12
#> 4  min_taxon_share               0             0               0
#> 5        min_reads               0             0               0
#> 6          min_rra            1424        112814               0

# negative controls: the largest count of each taxon in a blank is
# subtracted everywhere
x <- data.frame(sample = c("s1", "s1", "s2", "blank1"),
                prey_name = c("Calanus", "Homo sapiens", "Calanus", "Homo sapiens"),
                reads = c(500, 40, 300, 25))
dv_filter_reads(x, "sample", "reads", blanks = "blank1")
#> Read filter: kept 3 of 3 records (97.0% of 840 reads) in 2 of 2 samples.
#>   controls             1 records, 25 reads
#>   blanks               0 records, 25 reads
#>   sample    prey_name reads
#> 1     s1      Calanus   500
#> 2     s1 Homo sapiens    15
#> 3     s2      Calanus   300
```
