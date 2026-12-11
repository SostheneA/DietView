# Prey size against predator size

How large are the prey a predator eats, relative to the predator? For
each predator (and each level of `by`), `dv_prey_size()` describes the
prey measured (`dv_spec(prey_size = )`) against the size of the predator
that ate them (`predator_size`):

- `n_measured`:

  records with a prey size and a predator size. Each record counts once,
  whatever the number of prey it stands for (a record of 10 shrimps of
  mean length 2 cm is one value, 2 cm).

- `pct_measured`:

  the percentage of the group's food records that are measured: what
  part of the diet the statistics describe.

- `prey_mean`, `prey_min`, `prey_q10`, `prey_q25`, `prey_q50`,
  `prey_q75`, `prey_q90`, `prey_max`:

  the distribution of prey size.

- `ratio_q25`, `ratio_q50`, `ratio_q75`:

  quartiles of the prey-to-predator size ratio (same units for both).

- `spearman`:

  rank correlation between predator and prey size, as a description of
  the trend (no model is fitted).

Each measured record counts once, whatever its count. The points are in
the attribute `"points"`, so that any model of the relationship
(log-log, quantile regression...) can be fitted to them outside
DietView. `n_stomachs` counts the stomachs with at least one measured
prey.

## Usage

``` r
dv_prey_size(
  prep,
  predator_size,
  rank = NULL,
  by = NULL,
  min_measured = 10,
  min_stomachs = 1,
  plot = FALSE,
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

  Column with the predator size (length, mass...). DietView cannot check
  units: give prey and predator sizes in the same unit and dimension
  (two lengths in cm, not a length against a mass), or the ratios mean
  nothing.

- rank:

  Optional rank at which prey are named in `attr(, "points")` (default
  `NULL`: the finest name available). The statistics do not depend on
  it.

- by:

  Optional column(s) to split each predator by (area, year, size
  class...).

- min_measured:

  Groups with fewer measured prey are left out (default 10).

- min_stomachs:

  Groups with fewer stomachs are dropped (default 1).

- plot:

  If `TRUE`, also draw prey size against predator size (plotly, log
  scales), returned in the attribute `"plot"`.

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
attributes `"points"` and, with `plot = TRUE`, `"plot"`.

## Details

Prey size is often measured on part of the prey only (fish, large
crustaceans): the statistics describe the measured prey, not the whole
diet.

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
#>   ref: descriptive statistics; see Scharf et al. 2000
#>             predator_common       metric  estimate n_stomachs
#> 1                    Angler   n_measured  14.00000         11
#> 2                    Angler pct_measured  35.90000         11
#> 3                    Angler    prey_mean  17.84000         11
#> 4                    Angler     prey_min   8.00000         11
#> 5                    Angler     prey_q10   8.51000         11
#> 6                    Angler     prey_q25  13.08000         11
#> 7                    Angler     prey_q50  17.00000         11
#> 8                    Angler     prey_q75  19.75000         11
#> 9                    Angler     prey_q90  30.55000         11
#> 10                   Angler     prey_max  33.30000         11
#> 11                   Angler    ratio_q25   0.28090         11
#> 12                   Angler    ratio_q50   0.34900         11
#> 13                   Angler    ratio_q75   0.38510         11
#> 14                   Angler     spearman   0.54370         11
#> 15             Atlantic cod   n_measured 824.00000        372
#> 16             Atlantic cod pct_measured  34.49000        372
#> 17             Atlantic cod    prey_mean   5.94700        372
#> 18             Atlantic cod     prey_min   0.50000        372
#> 19             Atlantic cod     prey_q10   1.50000        372
#> 20             Atlantic cod     prey_q25   2.80000        372
#> 21             Atlantic cod     prey_q50   3.90000        372
#> 22             Atlantic cod     prey_q75   8.90000        372
#> 23             Atlantic cod     prey_q90  12.57000        372
#> 24             Atlantic cod     prey_max  38.00000        372
#> 25             Atlantic cod    ratio_q25   0.06818        372
#> 26             Atlantic cod    ratio_q50   0.12200        372
#> 27             Atlantic cod    ratio_q75   0.20430        372
#> 28             Atlantic cod     spearman   0.49450        372
#> 29  Atlantic horse mackerel   n_measured  52.00000         26
#> 30  Atlantic horse mackerel pct_measured  20.47000         26
#> 31  Atlantic horse mackerel    prey_mean   2.82500         26
#> 32  Atlantic horse mackerel     prey_min   0.30000         26
#> 33  Atlantic horse mackerel     prey_q10   1.11000         26
#> 34  Atlantic horse mackerel     prey_q25   1.55000         26
#> 35  Atlantic horse mackerel     prey_q50   2.50000         26
#> 36  Atlantic horse mackerel     prey_q75   4.02500         26
#> 37  Atlantic horse mackerel     prey_q90   4.99000         26
#> 38  Atlantic horse mackerel     prey_max   7.30000         26
#> 39  Atlantic horse mackerel    ratio_q25   0.08616         26
#> 40  Atlantic horse mackerel    ratio_q50   0.12820         26
#> 41  Atlantic horse mackerel    ratio_q75   0.18240         26
#> 42  Atlantic horse mackerel     spearman   0.36250         26
#> 43        Atlantic mackerel   n_measured 330.00000        119
#> 44        Atlantic mackerel pct_measured  13.62000        119
#> 45        Atlantic mackerel    prey_mean   7.90200        119
#> 46        Atlantic mackerel     prey_min   0.01300        119
#> 47        Atlantic mackerel     prey_q10   5.50000        119
#> 48        Atlantic mackerel     prey_q25   6.80000        119
#> 49        Atlantic mackerel     prey_q50   8.45000        119
#> 50        Atlantic mackerel     prey_q75   9.20000        119
#> 51        Atlantic mackerel     prey_q90   9.90000        119
#> 52        Atlantic mackerel     prey_max  11.00000        119
#> 53        Atlantic mackerel    ratio_q25   0.19660        119
#> 54        Atlantic mackerel    ratio_q50   0.22820        119
#> 55        Atlantic mackerel    ratio_q75   0.24920        119
#> 56        Atlantic mackerel     spearman   0.36990        119
#> 57                    Brill   n_measured  32.00000         18
#> 58                    Brill pct_measured  62.75000         18
#> 59                    Brill    prey_mean   7.52500         18
#> 60                    Brill     prey_min   1.70000         18
#> 61                    Brill     prey_q10   2.42000         18
#> 62                    Brill     prey_q25   4.75000         18
#> 63                    Brill     prey_q50   8.00000         18
#> 64                    Brill     prey_q75   9.85000         18
#> 65                    Brill     prey_q90  12.58000         18
#> 66                    Brill     prey_max  16.00000         18
#> 67                    Brill    ratio_q25   0.15190         18
#> 68                    Brill    ratio_q50   0.20900         18
#> 69                    Brill    ratio_q75   0.28870         18
#> 70                    Brill     spearman   0.18900         18
#> 71            European hake   n_measured  70.00000         44
#> 72            European hake pct_measured  45.16000         44
#> 73            European hake    prey_mean  11.96000         44
#> 74            European hake     prey_min   1.20000         44
#> 75            European hake     prey_q10   7.00000         44
#> 76            European hake     prey_q25   8.00000         44
#> 77            European hake     prey_q50  11.50000         44
#> 78            European hake     prey_q75  14.00000         44
#> 79            European hake     prey_q90  18.40000         44
#> 80            European hake     prey_max  25.20000         44
#> 81            European hake    ratio_q25   0.16470         44
#> 82            European hake    ratio_q50   0.29030         44
#> 83            European hake    ratio_q75   0.34900         44
#> 84            European hake     spearman   0.26740         44
#> 85          European plaice   n_measured  14.00000         13
#> 86          European plaice pct_measured   0.72130         13
#> 87          European plaice    prey_mean   3.00000         13
#> 88          European plaice     prey_min   0.10000         13
#> 89          European plaice     prey_q10   0.46000         13
#> 90          European plaice     prey_q25   0.70000         13
#> 91          European plaice     prey_q50   2.00000         13
#> 92          European plaice     prey_q75   3.47500         13
#> 93          European plaice     prey_q90   7.75000         13
#> 94          European plaice     prey_max  10.30000         13
#> 95          European plaice    ratio_q25   0.02651         13
#> 96          European plaice    ratio_q50   0.06376         13
#> 97          European plaice    ratio_q75   0.14970         13
#> 98          European plaice     spearman   0.44710         13
#> 99                  Pollack   n_measured  10.00000          6
#> 100                 Pollack pct_measured  55.56000          6
#> 101                 Pollack    prey_mean  14.48000          6
#> 102                 Pollack     prey_min   3.00000          6
#> 103                 Pollack     prey_q10   6.60000          6
#> 104                 Pollack     prey_q25  10.30000          6
#> 105                 Pollack     prey_q50  16.00000          6
#> 106                 Pollack     prey_q75  17.77000          6
#> 107                 Pollack     prey_q90  20.67000          6
#> 108                 Pollack     prey_max  24.00000          6
#> 109                 Pollack    ratio_q25   0.17710          6
#> 110                 Pollack    ratio_q50   0.24710          6
#> 111                 Pollack    ratio_q75   0.26930          6
#> 112                 Pollack     spearman   0.37630          6
#> 113            Thorny skate   n_measured  35.00000         19
#> 114            Thorny skate pct_measured  19.02000         19
#> 115            Thorny skate    prey_mean   4.56300         19
#> 116            Thorny skate     prey_min   0.20000         19
#> 117            Thorny skate     prey_q10   2.00000         19
#> 118            Thorny skate     prey_q25   2.10000         19
#> 119            Thorny skate     prey_q50   3.00000         19
#> 120            Thorny skate     prey_q75   3.60000         19
#> 121            Thorny skate     prey_q90   8.90000         19
#> 122            Thorny skate     prey_max  23.00000         19
#> 123            Thorny skate    ratio_q25   0.05436         19
#> 124            Thorny skate    ratio_q50   0.07021         19
#> 125            Thorny skate    ratio_q75   0.10600         19
#> 126            Thorny skate     spearman   0.13990         19
#> 127             Tub gurnard   n_measured  90.00000         54
#> 128             Tub gurnard pct_measured  48.13000         54
#> 129             Tub gurnard    prey_mean   5.64100         54
#> 130             Tub gurnard     prey_min   0.40000         54
#> 131             Tub gurnard     prey_q10   1.20000         54
#> 132             Tub gurnard     prey_q25   2.00000         54
#> 133             Tub gurnard     prey_q50   4.00000         54
#> 134             Tub gurnard     prey_q75   9.00000         54
#> 135             Tub gurnard     prey_q90  11.46000         54
#> 136             Tub gurnard     prey_max  20.00000         54
#> 137             Tub gurnard    ratio_q25   0.06467         54
#> 138             Tub gurnard    ratio_q50   0.13250         54
#> 139             Tub gurnard    ratio_q75   0.26970         54
#> 140             Tub gurnard     spearman   0.40520         54
#> 141                  Turbot   n_measured  34.00000         23
#> 142                  Turbot pct_measured  36.17000         23
#> 143                  Turbot    prey_mean  10.67000         23
#> 144                  Turbot     prey_min   2.10000         23
#> 145                  Turbot     prey_q10   5.27000         23
#> 146                  Turbot     prey_q25   6.70000         23
#> 147                  Turbot     prey_q50   9.45000         23
#> 148                  Turbot     prey_q75  14.30000         23
#> 149                  Turbot     prey_q90  16.94000         23
#> 150                  Turbot     prey_max  24.60000         23
#> 151                  Turbot    ratio_q25   0.21610         23
#> 152                  Turbot    ratio_q50   0.26460         23
#> 153                  Turbot    ratio_q75   0.40360         23
#> 154                  Turbot     spearman   0.65830         23
#> 155                 Whiting   n_measured 279.00000        169
#> 156                 Whiting pct_measured  16.15000        169
#> 157                 Whiting    prey_mean   5.87000        169
#> 158                 Whiting     prey_min   0.30000        169
#> 159                 Whiting     prey_q10   1.40000        169
#> 160                 Whiting     prey_q25   2.60000        169
#> 161                 Whiting     prey_q50   4.70000        169
#> 162                 Whiting     prey_q75   7.65000        169
#> 163                 Whiting     prey_q90  11.10000        169
#> 164                 Whiting     prey_max  84.00000        169
#> 165                 Whiting    ratio_q25   0.10680        169
#> 166                 Whiting    ratio_q50   0.20130        169
#> 167                 Whiting    ratio_q75   0.30280        169
#> 168                 Whiting     spearman   0.37300        169
```
