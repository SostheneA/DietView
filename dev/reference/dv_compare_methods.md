# Compare two diet methods applied to the same sampling units

Diets are increasingly measured twice on the same material: visual
examination and DNA metabarcoding of the same stomachs, hard parts and
DNA of the same scats, two genetic markers on the same extracts. The
useful comparison is then paired: on the units examined by both methods,
which prey does each method detect, how often, and with what share of
the diet. `dv_compare_methods()` does it at one taxonomic rank, from two
prepared datasets that share the unit identifiers (the `stomach` column
of their specs), overall or within strata (`by`), with bootstrap
confidence intervals (`ci = TRUE`).

## Usage

``` r
dv_compare_methods(
  a,
  b,
  rank = "family",
  labels = c("A", "B"),
  currency = c("weight", "records"),
  by = NULL,
  paired = TRUE,
  ci = FALSE,
  n_boot = 999,
  conf = 0.95,
  seed = NULL,
  plot = FALSE,
  metric = c("fo", "share")
)
```

## Arguments

- a, b:

  Two `dietview_prep` objects from
  [`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md).

- rank:

  The rank compared (one of the ranks of both datasets,
  case-insensitive). Prey not identified at that rank are left out of
  the detections and shares, as they cannot be matched between methods;
  their units still count in the denominators.

- labels:

  Names of the two methods, used in `detected_by` and in the plot
  (default `c("A", "B")`).

- currency:

  `"weight"` (default; %W or mean RRA, needs `weight` in both specs) or
  `"records"`.

- by:

  Optional column(s) of `a$data` defining strata (e.g. `"size_class"`);
  the comparison is made within each. With `paired = TRUE`, a unit's
  stratum is read from `a`.

- paired:

  Keep only the units present in both datasets (default `TRUE`). With
  `FALSE`, each method is summarized over all its units and the per-unit
  columns (`n_both`, `n_only_*`, Jaccard) are not computed.

- ci:

  Add bootstrap percentile intervals (default `FALSE`).

- n_boot:

  Number of bootstrap resamples (default 999).

- conf:

  Confidence level of the intervals (default 0.95).

- seed:

  Optional seed, for reproducible intervals. The random number state of
  the session is restored afterwards.

- plot:

  If `TRUE`, return a 'plotly' scatter of method `a` against method `b`
  (one point per taxon, the 1:1 line dashed, with the intervals as error
  bars when `ci = TRUE`) instead of the table. Not available with `by`:
  subset the data to one stratum instead.

- metric:

  For `plot = TRUE` only: which column the plot shows, `"fo"` (default,
  frequency of occurrence) or `"share"` (the diet share in `currency`).
  The table always holds both; `currency` sets the unit of the shares,
  `metric` only the axis of the plot.

## Value

A data.frame (with the `by` columns first) sorted by stratum and by
decreasing `fo_a + fo_b`, or a plotly figure with `plot = TRUE`.

## Details

Only the units present in both datasets are used (`paired = TRUE`,
default), so a prey seen by one method only is not an artefact of
different samples. The two datasets must be resolved to the same
taxonomy (both through WoRMS, or one lineage table), otherwise the same
prey would carry two labels. Labels are built from both datasets
together, so a name that is a homonym in either one is qualified the
same way in both.

For each taxon of the rank, the table gives:

- `fo_a`, `fo_b` - frequency of occurrence (% of the units in which each
  method detects it);

- `n_both`, `n_only_a`, `n_only_b` - (paired) units where both methods,
  only the first or only the second detect it;

- `share_a`, `share_b` - its share of each method's diet at this rank in
  `currency` (weight: %W for prey mass, mean RRA for reads; records:
  share of prey records). The shares are pooled: quantities are summed
  over units before dividing. For relative read abundance this is the
  mean of the units' compositions only when every unit sums to 1, which
  holds after
  [`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md)
  with `weight_type = "rra"` but no longer once prey unidentified at
  `rank` are left out, nor for user proportions that do not sum to 1;

- `detected_by` - `"both"`, or the label of the only method that detects
  it in these units.

With `ci = TRUE`, the units are resampled with replacement `n_boot`
times (the same units for both methods when paired, so the pairing is
kept) and percentile intervals are added: `fo_a_lo`, `fo_a_hi`,
`fo_b_lo`, `fo_b_hi`, `share_a_lo` ... and, for the difference `b - a`,
`fo_diff`, `fo_diff_lo`, `fo_diff_hi`, `share_diff`, `share_diff_lo`,
`share_diff_hi`. A difference whose interval excludes 0 is one the
sample size supports; the intervals are not adjusted for the number of
taxa compared.

The attribute `"summary"` is a data.frame with one row per stratum: the
number of units (`n_units`), the units without any prey at this rank in
each method (`n_empty_a`, `n_empty_b`), the Schoener overlap of the two
diets (`schoener`, 1 = identical shares) and the mean Jaccard similarity
of the prey sets detected in each unit (`jaccard_mean`, over units with
prey in at least one method; paired only), with their intervals when
`ci = TRUE`. Each estimator is computed on the resamples where it is
defined: `n_boot_valid_share_a` and `n_boot_valid_share_b` count the
resamples in which each method has a quantity, `n_boot_valid_schoener`
those in which both have one, `n_boot_valid_jaccard` those with at least
one prey (paired only), and `n_boot_valid` is the smallest of these. A
resample where an estimator is undefined is left out of its interval,
with a warning, rather than counted as a diet of zeros. Without `by`,
these values are also attributes of the table.

The comparison measures agreement between the two methods, not the
accuracy of either: without an independent reference, a prey found by
one method only is not a false detection of the other. Shares in two
currencies (prey mass for one method, read abundance for the other) can
be compared descriptively, but they do not measure the same biological
quantity.

## References

Brown-Vuillemin, S. et al. (2025). DNA metabarcoding improves the
taxonomic resolution of visually determined diet composition of beaked
redfish (*Sebastes* sp.). *Environmental DNA*, 7, e70045.
[doi:10.1002/edn3.70045](https://doi.org/10.1002/edn3.70045)

## See also

[`dv_filter_reads()`](https://sosthenea.github.io/DietView/dev/reference/dv_filter_reads.md)
to clean the reads first,
[`dv_overlap()`](https://sosthenea.github.io/DietView/dev/reference/dv_overlap.md)
for overlaps between predators.

## Examples

``` r
ranks <- c("kingdom", "phylum", "class", "order", "family", "genus", "species")
# visual examination: prey mass
spec_v <- dv_spec(predator = "predator", stomach = "sample_id",
                  prey_name = "prey_name", weight = "prey_weight_g",
                  covariates = "size_class")
vis <- suppressWarnings(dv_prepare(gsl_redfish_sca, spec_v, taxonomy = "table",
                  lineage = gsl_redfish_lineage[c("prey_name", ranks)],
                  verbose = FALSE))
# DNA: reads, cleaned, as relative read abundance
d <- merge(gsl_redfish_dna, gsl_redfish_lineage, by = "prey_name", all.x = TRUE)
d <- dv_filter_reads(d, "sample_id", "reads",
                    exclude = c("Sebastes", "Nematoda", "Fungi", "Insecta",
                                "Mammalia", "Chromista"),
                    drop_unresolved = TRUE, min_rra = 0.01, verbose = FALSE)
spec_d <- dv_spec(predator = "predator", stomach = "sample_id",
                  prey_name = "prey_name", weight = "reads",
                  weight_type = "rra", covariates = "size_class")
dna <- dv_prepare(d, spec_d, taxonomy = "columns", verbose = FALSE)
# Use 59 resamples for speed here. For analysis, start with the default 999.
cmp <- dv_compare_methods(vis, dna, rank = "order", labels = c("Visual", "DNA"),
                          ci = TRUE, n_boot = 59, seed = 1)
head(cmp[, c("taxon", "fo_a", "fo_b", "fo_diff_lo", "fo_diff_hi")])
#>          taxon      fo_a      fo_b fo_diff_lo fo_diff_hi
#> 1    Calanoida 50.270270 61.081081  4.8108108  14.594595
#> 2     Decapoda 20.540541 37.837838 11.8378378  22.459459
#> 3       Mysida 12.972973 27.567568  8.8918919  18.675676
#> 4    Amphipoda 17.837838 19.459459 -4.9729730   6.243243
#> 5  Perciformes  2.162162 13.513514  7.5675676  17.054054
#> 6 Euphausiacea  5.945946  8.648649  0.7837838   4.324324
attr(cmp, "summary")
#>   n_units n_units_a n_units_b n_empty_a n_empty_b  schoener jaccard_mean
#> 1     185       185       185        29         0 0.5800756     0.601982
#>   schoener_lo schoener_hi jaccard_lo jaccard_hi n_boot n_boot_valid_share_a
#> 1    0.527351   0.6320073  0.5560811  0.6587477     59                   59
#>   n_boot_valid_share_b n_boot_valid_schoener n_boot_valid_jaccard n_boot_valid
#> 1                   59                    59                   59           59
#>   conf
#> 1 0.95
# within size classes
by_size <- dv_compare_methods(vis, dna, rank = "order", by = "size_class")
attr(by_size, "summary")
#>   size_class n_units n_units_a n_units_b n_empty_a n_empty_b  schoener
#> 1    < 20 cm      95        95        95        17         0 0.7071285
#> 2   20-30 cm      53        53        53        12         0 0.4181628
#> 3   >= 30 cm      37        37        37         0         0 0.5885758
#>   jaccard_mean
#> 1    0.5540351
#> 2    0.5613208
#> 3    0.7833333
# To draw the overall comparison, set plot = TRUE in a separate call.
```
