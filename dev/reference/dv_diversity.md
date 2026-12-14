# Diet diversity and niche breadth

Diversity of the diet of each predator (and each level of `by`), from
the prey shares at `rank` in one currency: richness, Shannon entropy,
Simpson index (1 - sum p^2), Hill numbers of order 1 and 2, Pielou
evenness, and the standardised Levins niche breadth (Hurlbert 1978).

## Usage

``` r
dv_diversity(
  prep,
  rank = "family",
  currency = NULL,
  by = NULL,
  include_na = FALSE,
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

- rank:

  Taxonomic rank of the prey (default `"family"`).

- currency:

  Share used: `"weight"`, `"number"`, `"records"`, or `"fo"` (the %FO
  values rescaled to sum to 1). Default: weight if the spec has it,
  otherwise counts, otherwise records.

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

## Value

A
[dv_result](https://sosthenea.github.io/DietView/dev/reference/dv_result.md):
the group columns, `metric` (`richness`, `shannon`, `simpson`, `hill_1`,
`hill_2` (= inverse Simpson = Levins' B), `pielou`, `levins_std`),
`estimate`, `lo`, `hi` with `ci = TRUE`, `n_stomachs` and `coverage`.

## Details

Levins' niche breadth B = 1 / sum p^2 is the inverse Simpson index and
the Hill number of order 2 (Hill 1973): it is given once, as `hill_2`.
Its standardised form, `levins_std` = `(B - 1) / (S - 1)`, runs from 0
(one prey) to 1 (all prey equal).

The shares are pooled over the group's stomachs, so the indices describe
the diet of the group, not of an average individual. Richness grows with
the number of stomachs: compare groups of similar size, or use
[`dv_accumulation()`](https://sosthenea.github.io/DietView/dev/reference/dv_accumulation.md)
to see whether richness has levelled off. With `ci = TRUE`, richness
gets no interval: a bootstrap sample misses the rare prey, so its
interval would sit below the observed richness; Chao2 in
[`dv_accumulation()`](https://sosthenea.github.io/DietView/dev/reference/dv_accumulation.md)
is the estimate to use. The other indices computed from pooled shares
are biased low in small samples (in simulations, Hill numbers were about
5% low with 50 stomachs and 1-2% low with 200), so compare groups of
similar size. Records not identified at `rank` are left out (or kept as
one prey called `"NA"` with `include_na = TRUE`).

## References

Hill M.O. (1973) Diversity and evenness: a unifying notation and its
consequences. Ecology 54: 427-432.

Levins R. (1968) Evolution in changing environments. Princeton
University Press.

Hurlbert S.H. (1978) The measurement of niche overlap and some
relatives. Ecology 59: 67-77.

## See also

[`dv_composition()`](https://sosthenea.github.io/DietView/dev/reference/dv_composition.md),
[`dv_accumulation()`](https://sosthenea.github.io/DietView/dev/reference/dv_accumulation.md),
[`dv_overlap()`](https://sosthenea.github.io/DietView/dev/reference/dv_overlap.md).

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
dv_diversity(prep, rank = "family")
#> <dv_result> Diet diversity and niche breadth
#>   rank: family | currency: weight | denominator: prey shares pooled over each group's stomachs, by weight
#>   filters: records not identified at rank left out
#>   ref: Hill 1973; Levins 1968; Hurlbert 1978
#>    predator_common     metric estimate n_stomachs coverage
#> 1  American plaice   richness 79.00000       1389     39.6
#> 2  American plaice    shannon  3.07800       1389     39.6
#> 3  American plaice    simpson  0.92540       1389     39.6
#> 4  American plaice     hill_1 21.70000       1389     39.6
#> 5  American plaice     hill_2 13.40000       1389     39.6
#> 6  American plaice     pielou  0.70430       1389     39.6
#> 7  American plaice levins_std  0.15890       1389     39.6
#> 8     Atlantic cod   richness 71.00000       2539     51.2
#> 9     Atlantic cod    shannon  2.60100       2539     51.2
#> 10    Atlantic cod    simpson  0.87280       2539     51.2
#> 11    Atlantic cod     hill_1 13.48000       2539     51.2
#> 12    Atlantic cod     hill_2  7.86200       2539     51.2
#> 13    Atlantic cod     pielou  0.61020       2539     51.2
#> 14    Atlantic cod levins_std  0.09803       2539     51.2
#> 15      White hake   richness 44.00000        478     59.1
#> 16      White hake    shannon  2.19000        478     59.1
#> 17      White hake    simpson  0.83640        478     59.1
#> 18      White hake     hill_1  8.93500        478     59.1
#> 19      White hake     hill_2  6.11200        478     59.1
#> 20      White hake     pielou  0.57870        478     59.1
#> 21      White hake levins_std  0.11890        478     59.1
dv_diversity(prep, rank = "family", currency = "number", by = "period")
#> <dv_result> Diet diversity and niche breadth
#>   rank: family | currency: number | denominator: prey shares pooled over each group's stomachs, by number
#>   filters: records not identified at rank left out
#>   ref: Hill 1973; Levins 1968; Hurlbert 1978
#>    predator_common    period     metric estimate n_stomachs coverage
#> 1  American plaice 2004-2006   richness 43.00000        951     40.9
#> 2  American plaice 2004-2006    shannon  2.34900        951     40.9
#> 3  American plaice 2004-2006    simpson  0.79690        951     40.9
#> 4  American plaice 2004-2006     hill_1 10.47000        951     40.9
#> 5  American plaice 2004-2006     hill_2  4.92300        951     40.9
#> 6  American plaice 2004-2006     pielou  0.62450        951     40.9
#> 7  American plaice 2004-2006 levins_std  0.09340        951     40.9
#> 8  American plaice 2018-2019   richness 58.00000        438     37.1
#> 9  American plaice 2018-2019    shannon  2.68100        438     37.1
#> 10 American plaice 2018-2019    simpson  0.84220        438     37.1
#> 11 American plaice 2018-2019     hill_1 14.60000        438     37.1
#> 12 American plaice 2018-2019     hill_2  6.33500        438     37.1
#> 13 American plaice 2018-2019     pielou  0.66030        438     37.1
#> 14 American plaice 2018-2019 levins_std  0.09360        438     37.1
#> 15    Atlantic cod 2004-2006   richness 48.00000       2096     52.2
#> 16    Atlantic cod 2004-2006    shannon  2.54500       2096     52.2
#> 17    Atlantic cod 2004-2006    simpson  0.89120       2096     52.2
#> 18    Atlantic cod 2004-2006     hill_1 12.74000       2096     52.2
#> 19    Atlantic cod 2004-2006     hill_2  9.18900       2096     52.2
#> 20    Atlantic cod 2004-2006     pielou  0.65740       2096     52.2
#> 21    Atlantic cod 2004-2006 levins_std  0.17420       2096     52.2
#> 22    Atlantic cod 2018-2019   richness 45.00000        443     43.8
#> 23    Atlantic cod 2018-2019    shannon  2.04900        443     43.8
#> 24    Atlantic cod 2018-2019    simpson  0.75360        443     43.8
#> 25    Atlantic cod 2018-2019     hill_1  7.76100        443     43.8
#> 26    Atlantic cod 2018-2019     hill_2  4.05900        443     43.8
#> 27    Atlantic cod 2018-2019     pielou  0.53830        443     43.8
#> 28    Atlantic cod 2018-2019 levins_std  0.06952        443     43.8
#> 29      White hake 2004-2006   richness 31.00000        299     63.7
#> 30      White hake 2004-2006    shannon  2.29300        299     63.7
#> 31      White hake 2004-2006    simpson  0.84620        299     63.7
#> 32      White hake 2004-2006     hill_1  9.90100        299     63.7
#> 33      White hake 2004-2006     hill_2  6.50000        299     63.7
#> 34      White hake 2004-2006     pielou  0.66760        299     63.7
#> 35      White hake 2004-2006 levins_std  0.18330        299     63.7
#> 36      White hake 2018-2019   richness 26.00000        179     50.4
#> 37      White hake 2018-2019    shannon  1.71600        179     50.4
#> 38      White hake 2018-2019    simpson  0.71690        179     50.4
#> 39      White hake 2018-2019     hill_1  5.56200        179     50.4
#> 40      White hake 2018-2019     hill_2  3.53200        179     50.4
#> 41      White hake 2018-2019     pielou  0.52670        179     50.4
#> 42      White hake 2018-2019 levins_std  0.10130        179     50.4
```
