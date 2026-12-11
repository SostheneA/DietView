# Structure of predator-prey networks

Describes the predator-prey network of each level of `by` (or of the
whole data): a link joins a predator to a prey at `rank` when the
predator's stomachs hold it (with at least `min_fo` % frequency of
occurrence). The metrics are those of bipartite food webs (Bersier et
al. 2002; Dormann et al. 2009):

- `n_predators`, `n_prey`, `n_links`:

  size of the network.

- `connectance`:

  realised share of the possible links, `L / (P x R)`.

- `link_density`:

  links per species, `L / (P + R)`.

- `generality`, `vulnerability`:

  mean number of prey per predator, and of predators per prey.

- `generality_w`, `vulnerability_w`:

  the same, weighted by the links (Bersier et al. 2002): the effective
  number of prey of a predator is `exp(H)` of its link weights, averaged
  over predators weighted by their total weight; likewise for the
  predators of a prey. With the default `weighting = "diet"`, every
  predator weighs the same in `generality_w` (see `weighting`).

Node-level degrees are in the attribute `"nodes"`.

## Usage

``` r
dv_network_metrics(
  prep,
  rank = "family",
  by = NULL,
  currency = NULL,
  min_fo = 0,
  include_na = FALSE,
  min_stomachs = 1,
  ci = FALSE,
  n_boot = 999,
  conf = 0.95,
  seed = NULL,
  boot_unit = NULL,
  weighting = c("diet", "pooled")
)
```

## Arguments

- prep:

  A `dietview_prep` from
  [`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md).

- rank:

  Taxonomic rank of the prey (default `"family"`).

- by:

  Optional column whose levels define separate networks.

- currency:

  Shares used for the weighted metrics: `"weight"`, `"number"`,
  `"records"` or `"fo"`. Default: weight if present, otherwise counts,
  otherwise records.

- min_fo:

  Minimum %FO for a link (default 0: any occurrence).

- include_na:

  Keep the records not identified at `rank` as a prey called `"NA"`
  (default `FALSE`).

- min_stomachs:

  Predators with fewer stomachs in a network are left out of that
  network (default 1).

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

- weighting:

  How the links are weighted for `generality_w` and `vulnerability_w`:

  - `"diet"` (default): each link is the prey's share of the predator's
    diet, so every predator's links sum to 1. A predator's weight does
    not depend on how many of its stomachs were sampled.

  - `"pooled"`: each link is the currency summed over all stomachs (the
    web of
    [`bipartite::networklevel()`](https://rdrr.io/pkg/bipartite/man/networklevel.html)
    built from raw totals). A predator with 1,000 stomachs then weighs
    20 times more than one with 50: the weights mix diet and sampling
    effort.

## Value

A
[dv_result](https://sosthenea.github.io/DietView/dev/reference/dv_result.md):
the `by` column (if any), `metric`, `estimate` (`lo`, `hi`),
`n_stomachs`; attribute `"nodes"` (node, role, degree).

## Details

Like every presence-based description, the number of links grows with
the number of stomachs: compare networks of similar effort and keep
`min_stomachs` high. With `ci = TRUE`, intervals are given for the
weighted metrics only: a bootstrap sample misses the rare links, so the
interval of a count (prey, links, and the metrics built on them) would
sit below the estimate and is left `NA`. To compare the counts of two
networks, check their sampling with
[`dv_accumulation()`](https://sosthenea.github.io/DietView/dev/reference/dv_accumulation.md).

## References

Bersier L.-F., Banasek-Richter C. & Cattin M.-F. (2002) Quantitative
descriptors of food-web matrices. Ecology 83: 2394-2407.

Dormann C.F., Fruend J., Bluethgen N. & Gruber B. (2009) Indices, graphs
and null models: analyzing bipartite ecological networks. The Open
Ecology Journal 2: 7-24.

## See also

[`dv_foodweb()`](https://sosthenea.github.io/DietView/dev/reference/dv_foodweb.md)
for the links themselves,
[`dv_turnover()`](https://sosthenea.github.io/DietView/dev/reference/dv_turnover.md)
to compare two networks.

## Examples

``` r
phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]
spec <- dv_spec(predator = "predator_common", stomach = "stomach_id",
                prey_id = "prey_aphia_id", prey_name = "prey_name",
                weight = "prey_weight_g", covariates = "period")
prep <- dv_prepare(dat, spec, taxonomy = "table", lineage = sgsl_lineage,
                   verbose = FALSE)
dv_network_metrics(prep, rank = "family", by = "period", min_stomachs = 30)
#> <dv_result> Structure of the predator-prey network
#>   rank: family | currency: weight | denominator: links = predator x prey at rank with %FO > 0; weights: weight (diet)
#>   filters: records not identified at rank left out; predators with >= 30 stomachs per level
#>   ref: Bersier et al. 2002; Dormann et al. 2009
#>       period          metric estimate n_stomachs
#> 1  2004-2006     n_predators  39.0000      11532
#> 2  2004-2006          n_prey  84.0000      11532
#> 3  2004-2006         n_links 637.0000      11532
#> 4  2004-2006     connectance   0.1944      11532
#> 5  2004-2006    link_density   5.1790      11532
#> 6  2004-2006      generality  16.3300      11532
#> 7  2004-2006   vulnerability   7.5830      11532
#> 8  2004-2006    generality_w   4.3900      11532
#> 9  2004-2006 vulnerability_w  12.2500      11532
#> 10 2018-2019     n_predators  35.0000       4091
#> 11 2018-2019          n_prey 109.0000       4091
#> 12 2018-2019         n_links 602.0000       4091
#> 13 2018-2019     connectance   0.1578       4091
#> 14 2018-2019    link_density   4.1810       4091
#> 15 2018-2019      generality  17.2000       4091
#> 16 2018-2019   vulnerability   5.5230       4091
#> 17 2018-2019    generality_w   6.2420       4091
#> 18 2018-2019 vulnerability_w   8.8800       4091
```
