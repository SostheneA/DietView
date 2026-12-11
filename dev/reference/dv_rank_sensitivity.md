# Does a result hold at another taxonomic rank?

Prey are identified to different depths, so a diet result depends on the
rank at which it is computed. `dv_rank_sensitivity()` runs one DietView
metric at several ranks and stacks the results, with the coverage at
each rank, so that a change seen at family level can be checked at order
and class level, where more of the material is identified.

## Usage

``` r
dv_rank_sensitivity(
  prep,
  fun,
  ranks = c("class", "order", "family", "genus", "species"),
  ...
)
```

## Arguments

- prep:

  A `dietview_prep`.

- fun:

  A DietView metric that returns a
  [dv_result](https://sosthenea.github.io/DietView/dev/reference/dv_result.md)
  and takes `rank`:
  [`dv_composition()`](https://sosthenea.github.io/DietView/dev/reference/dv_composition.md),
  [`dv_diversity()`](https://sosthenea.github.io/DietView/dev/reference/dv_diversity.md),
  [`dv_accumulation()`](https://sosthenea.github.io/DietView/dev/reference/dv_accumulation.md),
  [`dv_turnover()`](https://sosthenea.github.io/DietView/dev/reference/dv_turnover.md),
  or
  [`dv_overlap()`](https://sosthenea.github.io/DietView/dev/reference/dv_overlap.md)
  with `format = "long"`.

- ranks:

  Ranks to compare (default: class, order, family, genus, species, those
  present in `prep`).

- ...:

  Other arguments passed to `fun` (`by`, `currency`, `ci`...).

## Value

A
[dv_result](https://sosthenea.github.io/DietView/dev/reference/dv_result.md):
the rows of `fun` at every rank, with a `rank` column first.

## See also

[`dv_resolution()`](https://sosthenea.github.io/DietView/dev/reference/dv_resolution.md)
for how deep the prey are identified.

## Examples

``` r
phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]
dat <- dat[dat$predator_common %in% c("Atlantic cod", "White hake"), ]
spec <- dv_spec(predator = "predator_common", stomach = "stomach_id",
                prey_id = "prey_aphia_id", prey_name = "prey_name",
                weight = "prey_weight_g", count = "prey_count",
                covariates = "period")
prep <- dv_prepare(dat, spec, taxonomy = "table", lineage = sgsl_lineage,
                   verbose = FALSE)
rs <- dv_rank_sensitivity(prep, dv_diversity, ranks = c("class", "order", "family"))
rs[rs$metric == "levins_std", ]
#> <dv_result> Diet diversity and niche breadth - across ranks
#>   rank: class, order, family | currency: weight | denominator: prey shares pooled over each group's stomachs, by weight
#>   filters: records not identified at rank left out
#>   ref: Hill 1973; Levins 1968; Hurlbert 1978
#>      rank predator_common     metric estimate n_stomachs coverage
#> 7   class      White hake levins_std  0.09790        478     94.3
#> 14  class    Atlantic cod levins_std  0.07835       2539     92.6
#> 21  order      White hake levins_std  0.19200        478     80.0
#> 28  order    Atlantic cod levins_std  0.09705       2539     71.2
#> 35 family      White hake levins_std  0.11890        478     59.1
#> 42 family    Atlantic cod levins_std  0.09803       2539     51.2
dv_rank_sensitivity(prep, dv_overlap, ranks = c("class", "family"),
                    group = c("predator_common", "period"), format = "long")
#> <dv_result> Diet overlap: schoener - across ranks
#>   rank: class, family | currency: weight | denominator: prey shares by weight identified at rank in each group
#>   filters: records not identified at rank left out
#>   ref: Schoener 1970
#>      rank                  group_a                  group_b   metric estimate
#> 1   class Atlantic cod | 2004-2006 Atlantic cod | 2018-2019 schoener   0.9055
#> 2   class Atlantic cod | 2004-2006   White hake | 2004-2006 schoener   0.9269
#> 3   class Atlantic cod | 2004-2006   White hake | 2018-2019 schoener   0.6713
#> 4   class Atlantic cod | 2018-2019   White hake | 2004-2006 schoener   0.9256
#> 5   class Atlantic cod | 2018-2019   White hake | 2018-2019 schoener   0.7549
#> 6   class   White hake | 2004-2006   White hake | 2018-2019 schoener   0.7171
#> 7  family Atlantic cod | 2004-2006 Atlantic cod | 2018-2019 schoener   0.4085
#> 8  family Atlantic cod | 2004-2006   White hake | 2004-2006 schoener   0.4590
#> 9  family Atlantic cod | 2004-2006   White hake | 2018-2019 schoener   0.1488
#> 10 family Atlantic cod | 2018-2019   White hake | 2004-2006 schoener   0.2494
#> 11 family Atlantic cod | 2018-2019   White hake | 2018-2019 schoener   0.4692
#> 12 family   White hake | 2004-2006   White hake | 2018-2019 schoener   0.1326
#>    n_stomachs_a n_stomachs_b coverage_a coverage_b
#> 1          2096          443       96.2       99.1
#> 2          2096          299       96.2       99.4
#> 3          2096          179       96.2       99.5
#> 4           443          299       99.1       99.4
#> 5           443          179       99.1       99.5
#> 6           299          179       99.4       99.5
#> 7          2096          443       69.7       59.6
#> 8          2096          299       69.7       87.9
#> 9          2096          179       69.7       57.4
#> 10          443          299       59.6       87.9
#> 11          443          179       59.6       57.4
#> 12          299          179       87.9       57.4
```
