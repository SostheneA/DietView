# Reorganisation of predator-prey links between periods, areas or groups

Do predators eat the same prey from one period (or area, season...) to
the next? `dv_turnover()` builds one predator-prey network per level of
`by` (a link when a predator's stomachs hold the prey, at `rank`) and
compares the networks two by two with the decomposition of Poisot et al.
(2012):

- `beta_s`:

  turnover of the species (predators and prey) themselves.

- `beta_wn`:

  dissimilarity of the whole networks: the share of links that are not
  common to both, `(b + c) / (2a + b + c)`.

- `beta_os`:

  dissimilarity of the links among the species present in both networks:
  *rewiring*, the same predators and prey linked differently.

- `beta_st`:

  `beta_wn - beta_os`: the part due to species that appear or disappear.

with the counts of links in each network, shared, lost, gained, and
rewired. The table of every link and its fate is in the attribute
`"links"`: `shared`, or `lost`/`gained` because a predator or prey is
absent from the other network (`species turnover`) or while both are
present (`rewiring`).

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
  boot_unit = NULL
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
  the factor levels or sorted), `"all"` pairs, or `"first"` (each level
  against the first).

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

## Value

A
[dv_result](https://sosthenea.github.io/DietView/dev/reference/dv_result.md):
`level_a`, `level_b`, `metric`, `estimate` (`lo`, `hi`), `n_stomachs_a`,
`n_stomachs_b`; attribute `"links"`.

## Details

A link is a presence in the stomachs, so rare prey make links as easily
as main prey: `min_fo` keeps only the links seen in at least that
percentage of the predator's stomachs. Networks sampled with fewer
stomachs have fewer links, which inflates the dissimilarity: compare
networks of similar effort, keep `min_stomachs` high, and use
`ci = TRUE` to see how much of the turnover the sampling alone can
produce.

These are descriptive measures of the networks as observed. A link not
seen in a period is a link not detected, which is not the same as a link
that no longer exists: "lost" and "gained" mean lost from and gained in
the observed stomachs.

## References

Poisot T., Canard E., Mouillot D., Mouquet N. & Gravel D. (2012) The
dissimilarity of species interaction networks. Ecology Letters 15:
1353-1361.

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
#>   ref: Poisot et al. 2012
#>      level_a   level_b        metric estimate n_stomachs_a n_stomachs_b
#> 1  2004-2006 2018-2019        beta_s   0.3483        11532         4091
#> 2  2004-2006 2018-2019       beta_wn   0.6917        11532         4091
#> 3  2004-2006 2018-2019       beta_os   0.5201        11532         4091
#> 4  2004-2006 2018-2019       beta_st   0.1716        11532         4091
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
