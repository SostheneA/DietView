# Prey accumulation and sample adequacy

Have enough stomachs been examined to describe the diet? For each
predator (and each level of `by`), `dv_accumulation()` gives the
expected number of prey taxa at `rank` in 1, 2, ... n stomachs
(sample-based rarefaction, exact, without random orderings) and four
measures of how complete the sample is:

- `n_taxa`:

  prey taxa observed.

- `chao2`, `completeness`:

  Chao2 estimate of the total number of prey taxa from the taxa seen in
  one and two stomachs (bias-corrected form when none is seen in two),
  and the observed share of it, in %.

- `coverage`:

  sample coverage for incidence data (Chao & Jost 2012), in %: the
  estimated share of the predator's prey occurrences that belong to taxa
  already seen.

- `slope_end`:

  new taxa expected from one more stomach at the end of the curve. A
  slope under 0.05 is a common rule for a curve that has levelled off
  (Bizzarro et al. 2007).

## Usage

``` r
dv_accumulation(
  prep,
  rank = "family",
  by = NULL,
  include_na = FALSE,
  min_stomachs = 1,
  ci = FALSE,
  n_boot = 999,
  conf = 0.95,
  seed = NULL,
  boot_unit = NULL,
  plot = FALSE
)
```

## Arguments

- prep:

  A `dietview_prep` from
  [`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md).

- rank:

  Taxonomic rank of the prey (default `"family"`).

- by:

  Optional column(s) to split each predator by (area, year, size
  class...).

- include_na:

  Keep the records not identified at `rank` as a prey called `"NA"`
  (default `FALSE`).

- min_stomachs:

  Groups with fewer stomachs are dropped (default 1).

- ci:

  Add bootstrap percentile intervals `lo`, `hi` (default `FALSE`).
  Stomachs are resampled within each group, or the units of `boot_unit`.

- n_boot, conf, seed:

  Number of bootstrap replicates (default 999), interval level (0.95)
  and seed (none). The seed does not change the random stream of the
  session.

- boot_unit:

  Optional column of a coarser unit to resample instead of stomachs (a
  set or haul), for a cluster bootstrap when stomachs of one set are not
  independent.

- plot:

  If `TRUE`, also draw the curves (plotly), returned in the attribute
  `"plot"`.

## Value

A
[dv_result](https://sosthenea.github.io/DietView/dev/reference/dv_result.md):
the group columns, `metric`, `estimate` (`lo`, `hi` with `ci = TRUE`),
`n_stomachs` and `coverage` (identification coverage at `rank`, not the
sample coverage, which is the metric `coverage`). The curve is in the
attribute `"curve"`: the group columns, `stomachs`, `expected_taxa`.

## References

Colwell R.K., Mao C.X. & Chang J. (2004) Interpolating, extrapolating,
and comparing incidence-based species accumulation curves. Ecology 85:
2717-2727.

Chao A. & Jost L. (2012) Coverage-based rarefaction and extrapolation:
standardizing samples by completeness rather than size. Ecology 93:
2533-2547.

Bizzarro J.J., Robinson H.J., Rinewalt C.S. & Ebert D.A. (2007)
Comparative feeding ecology of four sympatric skate species off central
California, USA. Environmental Biology of Fishes 80: 197-220.

## See also

[`dv_diversity()`](https://sosthenea.github.io/DietView/dev/reference/dv_diversity.md),
[`dv_composition()`](https://sosthenea.github.io/DietView/dev/reference/dv_composition.md).

## Examples

``` r
phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]
dat <- dat[dat$predator_common %in% c("Atlantic cod", "American plaice", "White hake"), ]
spec <- dv_spec(predator = "predator_common", stomach = "stomach_id",
                prey_id = "prey_aphia_id", prey_name = "prey_name",
                weight = "prey_weight_g", count = "prey_count",
                covariates = c("period", "size_class"))
prep <- dv_prepare(dat, spec, taxonomy = "table", lineage = sgsl_lineage,
                   verbose = FALSE)
acc <- dv_accumulation(prep, rank = "family")
acc[acc$metric %in% c("n_taxa", "chao2", "slope_end"), ]
#> <dv_result> Prey accumulation and sample adequacy
#>   rank: family | currency: incidence | denominator: stomachs with food in each group
#>   filters: records not identified at rank left out
#>   ref: Colwell et al. 2004; Chao & Jost 2012; Bizzarro et al. 2007
#>    predator_common    metric  estimate n_stomachs coverage
#> 1  American plaice    n_taxa 7.900e+01       1389     39.6
#> 2  American plaice     chao2 1.070e+02       1389     39.6
#> 5  American plaice slope_end 1.944e-02       1389     39.6
#> 8     Atlantic cod    n_taxa 7.100e+01       2539     51.2
#> 9     Atlantic cod     chao2 7.991e+01       2539     51.2
#> 12    Atlantic cod slope_end 5.514e-03       2539     51.2
#> 15      White hake    n_taxa 4.400e+01        478     59.1
#> 16      White hake     chao2 4.899e+01        478     59.1
#> 19      White hake slope_end 2.092e-02        478     59.1
head(attr(acc, "curve"))
#>   predator_common stomachs expected_taxa
#> 1 American plaice        1     0.7177826
#> 2 American plaice        2     1.3766295
#> 3 American plaice        3     1.9870320
#> 4 American plaice        4     2.5573159
#> 5 American plaice        5     3.0941009
#> 6 American plaice        6     3.6026612
```
