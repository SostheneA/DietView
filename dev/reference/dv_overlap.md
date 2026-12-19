# Diet overlap between predators, or between strata of one predator

Pairwise diet overlap at one rank, from the diet shares of
[`dv_foodweb()`](https://sosthenea.github.io/DietView/dev/reference/dv_foodweb.md):
between predators (the default), or between any grouping, such as the
size classes or the periods of one predator.

## Usage

``` r
dv_overlap(
  prep,
  rank = "family",
  group = NULL,
  currency = c("weight", "records", "number"),
  index = c("schoener", "pianka", "morisita_horn", "jaccard"),
  include_na = FALSE,
  min_stomachs = 1,
  format = c("matrix", "long"),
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

  The rank of the prey (one of `prep$ranks`, e.g. `"family"`;
  case-insensitive).

- group:

  Column(s) defining the diets to compare. Default: the predator column.
  With several columns, each combination is one diet (for example
  `c("predator_common", "period")`).

- currency:

  `"weight"`, `"records"` or `"number"`: the shares compared. Default:
  weight if the spec has it, otherwise counts, otherwise records.
  Frequency of occurrence is not a share of the diet and is not
  accepted.

- index:

  `"schoener"` (default), `"pianka"`, `"morisita_horn"` or `"jaccard"`.
  Schoener's index is the shared proportion, `1 - 0.5 * sum|p_a - p_b|`
  (it is 1 minus the Bray-Curtis dissimilarity of the shares). Pianka's
  is the cosine of the two share vectors. Morisita-Horn,
  `2 * sum(p_a p_b) / (sum p_a^2 + sum p_b^2)`, weighs the dominant prey
  and is little affected by the number of prey. Jaccard uses presence
  only: prey shared over prey eaten by either. Presence follows the
  retained records, even if mass or count is missing. Coverage for this
  index is based on records regardless of the selected currency.

- include_na:

  Keep the unidentified material as an `"NA"` prey.

- min_stomachs:

  Groups with fewer stomachs are left out (default 1).

- format:

  `"matrix"` (default) or `"long"`: one row per pair of groups, a
  [dv_result](https://sosthenea.github.io/DietView/dev/reference/dv_result.md)
  with the stomachs and coverage of both groups.

- ci:

  Bootstrap percentile intervals (`format = "long"` only). The stomachs
  of each group are resampled, so both diets vary. Jaccard counts
  presences only: a resample misses rare prey, so its interval tends to
  sit a little low (on the sGSL data, 7 of 780 pairs had the estimate
  above the interval); prefer the share-based indices when intervals
  matter. Schoener's index is biased low in small samples (sampling
  noise adds differences between the two diets): in simulations with 100
  stomachs per group it was 0.04 below the true overlap and its 95%
  interval covered it in 82% of samples; Pianka and Morisita-Horn were
  nearly unbiased (0.02 low or less, coverage 94-96%).

- n_boot, conf, seed, boot_unit:

  Bootstrap settings, as in
  [`dv_composition()`](https://sosthenea.github.io/DietView/dev/reference/dv_composition.md).

## Value

With `format = "matrix"`, a symmetric matrix of overlaps with 1 on the
diagonal, the group labels as row and column names (combined with
`" | "`), the number of stomachs of each group in the attribute
`"n_stomachs"`, and in the attribute `"coverage"` the percentage of each
group's diet, in `currency`, identified at `rank`. With
`include_na = TRUE` it is 100: the index then uses all the material, the
unidentified part as one more category, which does not mean that
everything was identified. With `format = "long"`, a
[dv_result](https://sosthenea.github.io/DietView/dev/reference/dv_result.md):
`group_a`, `group_b`, `metric`, `estimate` (`lo`, `hi`), `n_stomachs_a`,
`n_stomachs_b`, `coverage_a`, `coverage_b`.

## Details

- Schoener's index, C = 1 - sum(\|p_j - p_k\|) / 2, with p_j and p_k the
  diet shares of the two groups over the same prey, is the share of the
  diet the two groups have in common (0 = no prey in common, 1 =
  identical diets). Values above 0.6 are often read as a biologically
  significant overlap (Wallace 1981).

- Pianka's index, O = sum(p_j p_k) / sqrt(sum(p_j^2) sum(p_k^2)), is the
  cosine between the two diets, also from 0 to 1.

Unidentified material is left out by default (`include_na = FALSE`): two
predators that both hold much digested, unidentified material are not
eating the same prey, and counting `"NA"` as a shared prey would inflate
the overlap. The index is then conditional on the identified material:
it compares the diets as far as they were identified at that rank, and
says nothing about the unidentified part. The attribute `"coverage"`
gives, for each group, the share of its diet (in `currency`) identified
at the rank, so that an overlap computed on 30% of a diet can be read as
such. Overlap also depends on the rank: at class level most fish
predators overlap; at species level few do. Report the rank, and the
coverage, with the index.

## References

Schoener, T. W. (1970). Nonsynchronous spatial overlap of lizards in
patchy habitats. *Ecology*, 51, 408-418. Pianka, E. R. (1973). The
structure of lizard communities. *Annual Review of Ecology and
Systematics*, 4, 53-74. Wallace, R. K. (1981). An assessment of
diet-overlap indexes. *Transactions of the American Fisheries Society*,
110, 72-76. Horn, H. S. (1966). Measurement of "overlap" in comparative
ecological studies. *The American Naturalist*, 100, 419-424. Jaccard, P.
(1912). The distribution of the flora in the alpine zone. *New
Phytologist*, 11, 37-50.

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
round(dv_overlap(prep, rank = "family"), 2)
#>                 American plaice Atlantic cod White hake
#> American plaice            1.00         0.48       0.24
#> Atlantic cod               0.48         1.00       0.42
#> White hake                 0.24         0.42       1.00
#> attr(,"n_stomachs")
#> American plaice    Atlantic cod      White hake 
#>            1389            2539             478 
#> attr(,"coverage")
#> American plaice    Atlantic cod      White hake 
#>        37.93753        68.63196        76.33875 
#> attr(,"index")
#> [1] "schoener"
#> attr(,"rank")
#> [1] "family"
# one predator, between its two periods
cod <- prep; cod$data <- cod$data[cod$data$predator_common == "Atlantic cod", ]
round(dv_overlap(cod, rank = "family", group = "period"), 2)
#>           2004-2006 2018-2019
#> 2004-2006      1.00      0.41
#> 2018-2019      0.41      1.00
#> attr(,"n_stomachs")
#> 2004-2006 2018-2019 
#>      2096       443 
#> attr(,"coverage")
#> 2004-2006 2018-2019 
#>  69.66017  59.57858 
#> attr(,"index")
#> [1] "schoener"
#> attr(,"rank")
#> [1] "family"
# pairs with intervals
# \donttest{
# Small demonstration only. Use more replicates for inference.
dv_overlap(prep, rank = "family", index = "morisita_horn", format = "long",
           ci = TRUE, n_boot = 19, seed = 1)
#> <dv_result> Diet overlap: morisita_horn
#>   rank: family | currency: weight | 95% bootstrap percentile interval, 19 replicates, unit: stomach | denominator: prey shares by weight identified at rank in each group
#>   filters: records not identified at rank left out
#>   ref: Horn 1966
#>           group_a      group_b        metric estimate     lo     hi n_boot_ok
#> 1 American plaice Atlantic cod morisita_horn   0.4378 0.3300 0.4997        19
#> 2 American plaice   White hake morisita_horn   0.3177 0.1932 0.4966        19
#> 3    Atlantic cod   White hake morisita_horn   0.5378 0.3012 0.6989        19
#>   n_stomachs_a n_stomachs_b coverage_a coverage_b
#> 1         1389         2539       37.9       68.6
#> 2         1389          478       37.9       76.3
#> 3         2539          478       68.6       76.3
# }
```
