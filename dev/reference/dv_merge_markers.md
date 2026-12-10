# Merge the reads of several DNA markers into one diet per sample

Diet metabarcoding often uses two or more markers on the same samples
(e.g. 18S and COI, or 16S and 12S), because each one misses some prey.
Stacking the two read tables would count a sample twice and give the
marker with more reads more say. `dv_merge_markers()` turns the reads of
each marker into relative read abundance (RRA) within the sample, then
combines the markers taxon by taxon:

- `"mean"` (default): the mean of the per-marker RRA over the markers
  sequenced for that sample, so each marker weighs the same;

- `"max"`: the largest per-marker RRA, rescaled so the sample sums to 1;
  a prey well amplified by one marker only is not halved.

A marker counts as sequenced for a sample when it has at least one read
there; a taxon it did not detect then contributes 0 for that marker. The
markers must name taxa the same way: merge at a rank both resolve (often
family or genus), using `taxon`.

## Usage

``` r
dv_merge_markers(
  data,
  sample,
  marker,
  taxon,
  reads,
  method = c("mean", "max"),
  keep = NULL
)
```

## Arguments

- data:

  A long data.frame, one row per taxon (or ASV) in a sample and marker,
  e.g. two outputs of
  [`dv_wide_to_long()`](https://sosthenea.github.io/DietView/dev/reference/dv_wide_to_long.md)
  bound with [`rbind()`](https://rdrr.io/r/base/cbind.html).

- sample:

  Column with the sample id.

- marker:

  Column naming the marker of each row.

- taxon:

  Column with the taxon to merge on. Rows of one taxon in a sample and
  marker (several ASVs) are summed first. A missing taxon is kept as its
  own unidentified group.

- reads:

  Column with the read counts.

- method:

  `"mean"` (default) or `"max"`, see Details.

- keep:

  Other columns to carry over, one value per sample (predator, site,
  date ...). Default: every column that holds one value within each
  sample.

## Value

A data.frame with one row per sample and taxon: `sample`, `taxon`,
`proportion` (summing to 1 within each sample), `markers` (the markers
that detected the taxon, e.g. `"18S+COI"`), one `rra_<marker>` column
per marker, and the `keep` columns. The attribute `"merge_note"` holds a
sentence for `dv_spec(merge_note = )`. Use it with
`dv_spec(weight = "proportion", weight_type = "proportion")`.

## References

Deagle B.E. et al. (2019) Counting with DNA in metabarcoding studies:
how should we convert sequence reads to dietary data? Molecular Ecology
28: 391-406.

## See also

[`dv_wide_to_long()`](https://sosthenea.github.io/DietView/dev/reference/dv_wide_to_long.md),
[`dv_filter_reads()`](https://sosthenea.github.io/DietView/dev/reference/dv_filter_reads.md)
to clean each marker first,
[`dv_compare_methods()`](https://sosthenea.github.io/DietView/dev/reference/dv_compare_methods.md)
to compare the markers.

## Examples

``` r
x <- data.frame(
  sample = c("s1", "s1", "s1", "s2", "s2"),
  marker = c("18S", "COI", "COI", "18S", "COI"),
  family = c("Calanidae", "Calanidae", "Gadidae", "Mysidae", "Mysidae"),
  reads  = c(900, 100, 300, 50, 10),
  predator = "cod")
m <- dv_merge_markers(x, sample = "sample", marker = "marker",
                      taxon = "family", reads = "reads")
m
#>   sample    family proportion markers rra_18S rra_COI predator
#> 1     s1 Calanidae      0.625 18S+COI       1    0.25      cod
#> 2     s1   Gadidae      0.375     COI       0    0.75      cod
#> 3     s2   Mysidae      1.000 18S+COI       1    1.00      cod
attr(m, "merge_note")
#> [1] "18S and COI merged at family: mean of the per-marker relative read abundance within each sample"
```
