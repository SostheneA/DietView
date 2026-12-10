# Prey size against predator size

How large are the prey a predator eats, and does prey size grow with
predator size? For each predator (and each level of `by`),
`dv_prey_size()` summarises the prey measured (`dv_spec(prey_size = )`)
against the size of the predator that ate them (`predator_size`):

- `n_measured`:

  prey with a size and a predator size.

- `prey_q05`, `prey_q50`, `prey_q95`:

  quantiles of prey size.

- `ratio_q50`:

  median prey-to-predator size ratio (same units).

- `slope_log`:

  slope of log(prey size) on log(predator size) (ordinary least
  squares): 1 means prey grow in proportion to the predator.

- `spearman`:

  rank correlation between predator and prey size.

- `q90_slope`:

  slope of the 90th quantile of prey size on predator size (log-log):
  how the largest prey a predator can take grows, as in Scharf et al.
  (2000). It is estimated by binning the predators in `n_bins` size
  classes.

Each measured prey counts once, whatever its count; the points are in
the attribute `"points"`. `n_stomachs` counts the stomachs with at least
one measured prey. Prey size and predator size must be in the same unit
for `ratio_q50` to be meaningful.

## Usage

``` r
dv_prey_size(
  prep,
  predator_size,
  rank = NULL,
  by = NULL,
  n_bins = 5,
  min_measured = 10,
  min_stomachs = 1,
  ci = FALSE,
  n_boot = 999,
  conf = 0.95,
  seed = NULL,
  boot_unit = NULL
)
```

## Arguments

- prep:

  A `dietview_prep` from
  [`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md).

- predator_size:

  Column with the predator size (length, mass...).

- rank:

  Taxonomic rank of the prey (default `"family"`).

- by:

  Optional column(s) to split each predator by (area, year, size
  class...).

- n_bins:

  Number of predator size classes for `q90_slope` (default 5).

- min_measured:

  Groups with fewer measured prey are left out (default 10): a slope or
  a 95th percentile on a handful of prey means little.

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

## Value

A
[dv_result](https://sosthenea.github.io/DietView/dev/reference/dv_result.md):
the group columns, `metric`, `estimate` (`lo`, `hi`), `n_stomachs`;
attribute `"points"`.

## References

Scharf F.S., Juanes F. & Rountree R.A. (2000) Predator size - prey size
relationships of marine fish predators: interspecific variation and
effects of ontogeny and body size on trophic-niche breadth. Marine
Ecology Progress Series 208: 229-248.

## See also

[`dv_size_diet()`](https://sosthenea.github.io/DietView/dev/reference/dv_size_diet.md)
for the diet composition by predator size class.

## Examples

``` r
spec <- dv_spec(predator = "predator_common", stomach = "stomach_id",
                prey_id = "prey_aphia_id", prey_name = "prey_name",
                prey_size = "prey_length_cm", covariates = "length_cm")
prep <- dv_prepare(ices_diet, spec, taxonomy = "table", lineage = ices_lineage,
                   verbose = FALSE)
dv_prey_size(prep, predator_size = "length_cm")
#> <dv_result> Prey size against predator size
#>   currency: size | denominator: measured prey with a predator size
#>   filters: groups with >= 10 measured prey
#>   ref: Scharf et al. 2000
#>            predator_common     metric  estimate n_stomachs
#> 1                   Angler n_measured  14.00000         11
#> 2                   Angler   prey_q05   8.00000         11
#> 3                   Angler   prey_q50  17.00000         11
#> 4                   Angler   prey_q95  32.78000         11
#> 5                   Angler  ratio_q50   0.34900         11
#> 6                   Angler  slope_log   1.11500         11
#> 7                   Angler   spearman   0.54370         11
#> 8                   Angler  q90_slope   1.14600         11
#> 9             Atlantic cod n_measured 824.00000        372
#> 10            Atlantic cod   prey_q05   1.20000        372
#> 11            Atlantic cod   prey_q50   3.90000        372
#> 12            Atlantic cod   prey_q95  15.10000        372
#> 13            Atlantic cod  ratio_q50   0.12200        372
#> 14            Atlantic cod  slope_log   0.81440        372
#> 15            Atlantic cod   spearman   0.49450        372
#> 16            Atlantic cod  q90_slope   1.18500        372
#> 17 Atlantic horse mackerel n_measured  52.00000         26
#> 18 Atlantic horse mackerel   prey_q05   0.77500         26
#> 19 Atlantic horse mackerel   prey_q50   2.50000         26
#> 20 Atlantic horse mackerel   prey_q95   5.50500         26
#> 21 Atlantic horse mackerel  ratio_q50   0.12820         26
#> 22 Atlantic horse mackerel  slope_log   1.46900         26
#> 23 Atlantic horse mackerel   spearman   0.36250         26
#> 24 Atlantic horse mackerel  q90_slope   0.78740         26
#> 25       Atlantic mackerel n_measured 330.00000        119
#> 26       Atlantic mackerel   prey_q05   4.00000        119
#> 27       Atlantic mackerel   prey_q50   8.45000        119
#> 28       Atlantic mackerel   prey_q95  10.10000        119
#> 29       Atlantic mackerel  ratio_q50   0.22820        119
#> 30       Atlantic mackerel  slope_log   2.11100        119
#> 31       Atlantic mackerel   spearman   0.36990        119
#> 32       Atlantic mackerel  q90_slope   0.64940        119
#> 33                   Brill n_measured  32.00000         18
#> 34                   Brill   prey_q05   1.75500         18
#> 35                   Brill   prey_q50   8.00000         18
#> 36                   Brill   prey_q95  14.14000         18
#> 37                   Brill  ratio_q50   0.20900         18
#> 38                   Brill  slope_log   0.10610         18
#> 39                   Brill   spearman   0.18900         18
#> 40                   Brill  q90_slope   0.88460         18
#> 41           European hake n_measured  70.00000         44
#> 42           European hake   prey_q05   6.45000         44
#> 43           European hake   prey_q50  11.50000         44
#> 44           European hake   prey_q95  24.00000         44
#> 45           European hake  ratio_q50   0.29030         44
#> 46           European hake  slope_log   0.37280         44
#> 47           European hake   spearman   0.26740         44
#> 48           European hake  q90_slope   0.61990         44
#> 49         European plaice n_measured  14.00000         13
#> 50         European plaice   prey_q05   0.29500         13
#> 51         European plaice   prey_q50   2.00000         13
#> 52         European plaice   prey_q95   9.13000         13
#> 53         European plaice  ratio_q50   0.06376         13
#> 54         European plaice  slope_log   1.25500         13
#> 55         European plaice   spearman   0.44710         13
#> 56         European plaice  q90_slope   1.47300         13
#> 57                 Pollack n_measured  10.00000          6
#> 58                 Pollack   prey_q05   4.80000          6
#> 59                 Pollack   prey_q50  16.00000          6
#> 60                 Pollack   prey_q95  22.33000          6
#> 61                 Pollack  ratio_q50   0.24710          6
#> 62                 Pollack  slope_log   3.74800          6
#> 63                 Pollack   spearman   0.37630          6
#> 64                 Pollack  q90_slope   2.71000          6
#> 65            Thorny skate n_measured  35.00000         19
#> 66            Thorny skate   prey_q05   1.64000         19
#> 67            Thorny skate   prey_q50   3.00000         19
#> 68            Thorny skate   prey_q95  15.30000         19
#> 69            Thorny skate  ratio_q50   0.07021         19
#> 70            Thorny skate  slope_log   1.82600         19
#> 71            Thorny skate   spearman   0.13990         19
#> 72            Thorny skate  q90_slope   2.81800         19
#> 73             Tub gurnard n_measured  90.00000         54
#> 74             Tub gurnard   prey_q05   1.10000         54
#> 75             Tub gurnard   prey_q50   4.00000         54
#> 76             Tub gurnard   prey_q95  13.09000         54
#> 77             Tub gurnard  ratio_q50   0.13250         54
#> 78             Tub gurnard  slope_log   2.03000         54
#> 79             Tub gurnard   spearman   0.40520         54
#> 80             Tub gurnard  q90_slope   1.49800         54
#> 81                  Turbot n_measured  34.00000         23
#> 82                  Turbot   prey_q05   3.20000         23
#> 83                  Turbot   prey_q50   9.45000         23
#> 84                  Turbot   prey_q95  18.40000         23
#> 85                  Turbot  ratio_q50   0.26460         23
#> 86                  Turbot  slope_log   1.35100         23
#> 87                  Turbot   spearman   0.65830         23
#> 88                  Turbot  q90_slope   1.20900         23
#> 89                 Whiting n_measured 279.00000        169
#> 90                 Whiting   prey_q05   0.89000        169
#> 91                 Whiting   prey_q50   4.70000        169
#> 92                 Whiting   prey_q95  12.90000        169
#> 93                 Whiting  ratio_q50   0.20130        169
#> 94                 Whiting  slope_log   1.36200        169
#> 95                 Whiting   spearman   0.37300        169
#> 96                 Whiting  q90_slope   1.20800        169
```
