# Daily food consumption from stomach contents

Estimates how much food a predator eats per day from the mass of its
stomach contents and the rate at which the stomach empties, and splits
that ration among the prey. Two models:

- `"eggers"`:

  Eggers (1977): `C24 = 24 R S`, with `S` the stomach content (g) and
  `R` the hourly evacuation rate. It assumes that feeding is spread over
  the day, so that the mean content of stomachs sampled at any time of
  day stands for the daily mean. Computed stomach by stomach (so that
  `R` can depend on each stomach's temperature or predator size), then
  averaged.

- `"elliott_persson"`:

  Elliott & Persson (1978): stomachs sampled at several times of a day.
  Between two sampling times `t` hours apart, with mean contents `S0`
  and `St`, the fish eat
  `Ct = (St - S0 exp(-R t)) R t / (1 - exp(-R t))`; the daily ration is
  the sum over the intervals, scaled to 24 h when the times do not cover
  a full day. `R` is the group's mean rate.

Both assume exponential evacuation at rate `R` (h\\^{-1}\\). `R` usually
comes from a laboratory model such as `R = a exp(b T)` (Durbin et al.
1983), sometimes with a term for predator size; give it as a function of
the per-stomach table (see `evacuation`).

## Usage

``` r
dv_consumption(
  prep,
  evacuation,
  method = c("eggers", "elliott_persson"),
  rank = "family",
  by = NULL,
  predator_weight = NULL,
  time = NULL,
  cycle = TRUE,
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

- evacuation:

  The hourly evacuation rate `R`: one number, or a function of the
  per-stomach table returning one rate per stomach. That table has the
  group columns, `content` (g), `predator_weight` (if given) and the
  covariates of the spec, e.g.
  `function(s) 0.004 * exp(0.115 * s$bottom_temp_c)`.

- method:

  `"eggers"` (default) or `"elliott_persson"`.

- rank:

  Taxonomic rank of the prey (default `"family"`).

- by:

  Optional column(s) to split each predator by (area, year, size
  class...).

- predator_weight:

  Optional column with the predator's mass (g), for the ration as a
  percentage of body mass per day (`relative_ration`). Declare it in
  `covariates` so that empty stomachs keep it.

- time:

  For `"elliott_persson"`: the column with the hour of sampling (0-24).
  Stomachs are pooled by sampling time; round the hours to the sampling
  occasions first.

- cycle:

  For `"elliott_persson"`: if `TRUE` (default), the last sampling time
  is followed by the first one of the next day, closing the 24 h cycle.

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
the group columns, `prey` (`NA` on the rows of the whole diet), `metric`
(`n_individuals`, `pct_empty`, `mean_content`, `evacuation_rate`,
`daily_ration`, `relative_ration`, `prey_ration`), `estimate` (`lo`,
`hi`) and `n_stomachs`. Masses in grams of the `weight` column, rations
per predator per day.

## Details

Every food record counts in `S`, identified at `rank` or not. Empty
stomachs (`prep$empty`) count with `S = 0`: if they were dropped before
the data reached DietView, the ration is overestimated, and a warning
says so. Stomachs with a missing prey weight are left out. With pooled
samples (`dv_spec(n_pooled = )`), a sample's content is divided by the
number of stomachs it holds and the means are weighted by it.

The ration of each prey is the daily ration times the prey's share of
the stomach content mass of the group; the content not identified at
`rank` is one prey called `"not identified at <rank>"`, so the prey
rations add up to the daily ration. To turn a ration into the
consumption of a population, multiply it by the number of predators and
the days of the period, keeping in mind that the ration holds for the
season, sizes and places sampled.

## References

Eggers D.M. (1977) Factors in interpreting data obtained by diel
sampling of fish stomachs. Journal of the Fisheries Research Board of
Canada 34: 290-294.

Elliott J.M. & Persson L. (1978) The estimation of daily rates of food
consumption for fish. Journal of Animal Ecology 47: 977-991.

Durbin E.G., Durbin A.G., Langton R.W. & Bowman R.E. (1983) Stomach
contents of silver hake, Merluccius bilinearis, and Atlantic cod, Gadus
morhua, and estimation of their daily rations. Fishery Bulletin 81:
437-454.

## Examples

``` r
d <- sgsl_diet[sgsl_diet$predator_common == "Atlantic cod" &
               sgsl_diet$item_type != "plants_algae", ]
spec <- dv_spec(predator = "predator_common", stomach = "stomach_id",
                prey_id = "prey_aphia_id", prey_name = "prey_name",
                weight = "prey_weight_g",
                covariates = c("period", "bottom_temp_c", "weight_est_g"))
prep <- dv_prepare(d, spec, taxonomy = "table", lineage = sgsl_lineage,
                   verbose = FALSE)
# illustrative coefficients only: use the published model for your species
R <- function(s) 0.004 * exp(0.115 * s$bottom_temp_c)
cons <- suppressWarnings(
  dv_consumption(prep, evacuation = R, rank = "class", by = "period",
                 predator_weight = "weight_est_g"))
cons[is.na(cons$prey), ]
#> <dv_result> Daily ration, Eggers (1977)
#>   rank: class | currency: weight | denominator: all stomachs of the group, empty ones with content 0; prey rations: shares of the content mass at rank
#>   ref: Eggers 1977
#>    predator_common    period prey          metric  estimate n_stomachs
#> 1     Atlantic cod 2004-2006 <NA>   n_individuals 2.096e+03       2096
#> 2     Atlantic cod 2004-2006 <NA>       pct_empty 0.000e+00       2096
#> 3     Atlantic cod 2004-2006 <NA>    mean_content 8.692e+00       2096
#> 4     Atlantic cod 2004-2006 <NA> evacuation_rate 5.540e-03       2096
#> 5     Atlantic cod 2004-2006 <NA>    daily_ration 1.159e+00       2096
#> 6     Atlantic cod 2004-2006 <NA> relative_ration 1.573e-01       2096
#> 24    Atlantic cod 2018-2019 <NA>   n_individuals 4.450e+02        445
#> 25    Atlantic cod 2018-2019 <NA>       pct_empty 0.000e+00        445
#> 26    Atlantic cod 2018-2019 <NA>    mean_content 4.647e+00        445
#> 27    Atlantic cod 2018-2019 <NA> evacuation_rate 6.289e-03        445
#> 28    Atlantic cod 2018-2019 <NA>    daily_ration 6.767e-01        445
#> 29    Atlantic cod 2018-2019 <NA> relative_ration 2.162e-01        445
```
