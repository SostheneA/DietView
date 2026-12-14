# Reorganisation of predator-prey links between periods, areas or groups

Do predators eat the same prey from one period (or area, season...) to
the next? `dv_turnover()` builds one predator-prey network per level of
`by` (a link when a predator's stomachs hold the prey, at `rank`) and
compares the networks two by two (Poisot et al. 2012), with the additive
partition of Fruend (2021) by default:

- `beta_s`:

  turnover of the species themselves (Sorensen), predators and prey
  counted as separate nodes.

- `beta_wn`:

  dissimilarity of the whole networks: the share of links that are not
  common to both, `(b + c) / (2a + b + c)`, with `a` shared links and
  `b`, `c` the links of one network only.

- `beta_os`:

  the part of `beta_wn` due to *rewiring*: links that differ although
  both their predator and their prey are present in both networks.

- `beta_st`:

  the part due to *species turnover*: links that differ because their
  predator or their prey is absent from the other network.

With `partition = "commondenom"` (default), both parts share the
denominator of `beta_wn`: `beta_os + beta_st = beta_wn`, and both are
between 0 and 1. With `partition = "poisot"`, `beta_os` is the
dissimilarity of the sub-networks of shared species and
`beta_st = beta_wn - beta_os`, as in the betalink package. Its `beta_os`
is computed over a smaller denominator than `beta_wn`, so it overstates
the share of the change due to rewiring (Fruend 2021): on the sGSL
periods at family level, 0.53 of a `beta_wn` of 0.68 with `"poisot"`,
against 0.37 with `"commondenom"`. Both partitions agree with
[`bipartite::betalinkr()`](https://rdrr.io/pkg/bipartite/man/betalinkr.html).
A name that is a predator in one network and a prey in the other is not
a shared species: predators and prey are distinct nodes.

## Usage

``` r
dv_turnover(
  prep,
  by,
  rank = "family",
  pairs = c("consecutive", "all", "first"),
  min_fo = 0,
  include_na = FALSE,
  min_stomachs = 1,
  ci = FALSE,
  n_boot = 999,
  conf = 0.95,
  seed = NULL,
  boot_unit = NULL,
  partition = c("commondenom", "poisot")
)
```

## Arguments

- prep:

  A `dietview_prep` from
  [`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md).

- by:

  Column whose levels define the networks (period, area...).

- rank:

  Taxonomic rank of the prey (default `"family"`).

- pairs:

  `"consecutive"` (default: each level against the next, in the order of
  the factor levels, of the numbers, or alphabetical), `"all"` pairs, or
  `"first"` (each level against the first).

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

- partition:

  `"commondenom"` (default, Fruend 2021) or `"poisot"` (Poisot et al.
  2012); see Details.

## Value

A
[dv_result](https://sosthenea.github.io/DietView/dev/reference/dv_result.md):
`level_a`, `level_b`, `metric`, `estimate` (`lo`, `hi`), `n_stomachs_a`,
`n_stomachs_b`; attribute `"links"`.

## Details

The result also gives, for each pair, the counts of links in each
network (`n_links_a`, `n_links_b`) and of links shared, lost, gained and
rewired. The table of every link and its fate is in the attribute
`"links"`: `shared`, or `lost`/`gained` because a predator or prey is
absent from the other network (`species turnover`) or while both are
present (`rewiring`).

A link is a presence in the stomachs, so rare prey make links as easily
as main prey: `min_fo` keeps only the links seen in at least that
percentage of the predator's stomachs. Networks sampled with fewer
stomachs have fewer links, which inflates the dissimilarity: compare
networks of similar effort, keep `min_stomachs` high, and compare the
results with and without `min_fo`. No bootstrap interval is given
(`ci = TRUE` only warns): a resample misses the rare links, so the
dissimilarity of resampled networks is biased upward, and an interval
would not correct for unequal effort between networks anyway. Sampling
alone produces turnover: in simulations of two periods with the same
true network (two predators, 25 prey), `beta_wn` was 0.15 with 50
stomachs per predator and period, 0.07 with 200 and 0.01 with 1000. A
`min_fo` threshold makes the links close to it come and go between
samples (0.03 with 1000 stomachs and `min_fo = 5`). Read a turnover
against what sampling alone gives at the same effort.

These are descriptive measures of the networks as observed. A link not
seen in a period is a link not detected, which is not the same as a link
that no longer exists: "lost" and "gained" mean lost from and gained in
the observed stomachs.

## References

Poisot T., Canard E., Mouillot D., Mouquet N. & Gravel D. (2012) The
dissimilarity of species interaction networks. Ecology Letters 15:
1353-1361.

Fruend J. (2021) Dissimilarity of species interaction networks: how to
partition rewiring and species turnover components. Ecosphere 12:
e03653.

## See also

[`dv_foodweb()`](https://sosthenea.github.io/DietView/dev/reference/dv_foodweb.md)
for the network of one level,
[`dv_overlap()`](https://sosthenea.github.io/DietView/dev/reference/dv_overlap.md)
for the similarity of two diets.

## Examples

``` r
phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]
spec <- dv_spec(predator = "predator_common", stomach = "stomach_id",
                prey_id = "prey_aphia_id", prey_name = "prey_name",
                weight = "prey_weight_g", count = "prey_count",
                covariates = "period")
prep <- dv_prepare(dat, spec, taxonomy = "table", lineage = sgsl_lineage,
                   verbose = FALSE)
tu <- dv_turnover(prep, by = "period", rank = "family", min_stomachs = 30)
tu
#> <dv_result> Turnover of predator-prey links (beta diversity of interactions)
#>   rank: family | currency: presence | denominator: links = predator x prey at rank with %FO > 0
#>   filters: records not identified at rank left out; predators with >= 30 stomachs per level
#>   ref: Poisot et al. 2012; partition of Fruend 2021
#>      level_a   level_b        metric estimate n_stomachs_a n_stomachs_b
#> 1  2004-2006 2018-2019        beta_s   0.3483        11532         4091
#> 2  2004-2006 2018-2019       beta_wn   0.6917        11532         4091
#> 3  2004-2006 2018-2019       beta_os   0.3341        11532         4091
#> 4  2004-2006 2018-2019       beta_st   0.3575        11532         4091
#> 5  2004-2006 2018-2019     n_links_a 637.0000        11532         4091
#> 6  2004-2006 2018-2019     n_links_b 602.0000        11532         4091
#> 7  2004-2006 2018-2019  links_shared 191.0000        11532         4091
#> 8  2004-2006 2018-2019    links_lost 446.0000        11532         4091
#> 9  2004-2006 2018-2019  links_gained 411.0000        11532         4091
#> 10 2004-2006 2018-2019 links_rewired 414.0000        11532         4091
links <- attr(tu, "links")
table(links$fate)
#> 
#>         gained: rewiring gained: species turnover           lost: rewiring 
#>                      151                      260                      263 
#>   lost: species turnover                   shared 
#>                      183                      191 
```
