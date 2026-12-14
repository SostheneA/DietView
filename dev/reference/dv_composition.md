# Diet composition: %FO, %N, %W, IRI and %PSIRI in one table

The standard composition indices of a diet, for each predator (and each
level of `by`) and each prey taxon at `rank`, in one long table:

- `pct_fo`:

  frequency of occurrence: the percentage of the group's stomachs (with
  food) that hold the prey.

- `pct_number`, `pct_weight`, `pct_records`:

  the prey's share of the counts, weights or records of the group
  identified at `rank` (pooled over stomachs). `pct_number` needs
  `count` in the spec, `pct_weight` needs `weight`.

- `iri`, `pct_iri`:

  index of relative importance (Pinkas et al. 1971), `(%N + %W) x %FO`,
  and its percentage of the group total; only when the spec has both
  counts and weights.

- `pct_psiri`:

  prey-specific index of relative importance (Brown et al. 2012): the
  mean, over the group's stomachs, of the prey's share within each
  stomach, `(%N_ij + %W_ij) / 2`, among the stomach's prey identified at
  `rank`. With only counts or only weights the available share is used;
  with neither, it is not given. Its sum over prey is the percentage of
  stomachs with at least one prey identified at `rank` (100 with
  `include_na = TRUE`) when every prey is measured.

## Usage

``` r
dv_composition(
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
  by_stage = FALSE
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

- by_stage:

  If `TRUE`, each prey taxon is split by its life stage
  (`dv_spec(prey_stage = )`): "Clupeidae (larva)", "Clupeidae (adult)".
  Records with no stage are labelled "stage unknown". The denominators
  are unchanged.

## Value

A
[dv_result](https://sosthenea.github.io/DietView/dev/reference/dv_result.md):
the group columns, `prey`, `metric`, `estimate` (in %, or the raw IRI),
`lo`, `hi` with `ci = TRUE`, `n_stomachs` (the group's stomachs),
`n_with_prey` (the stomachs holding the prey; `NA` for estimated
contributions, which are not observed presences) and `coverage` (the
percentage of the group's records identified at `rank`).

## Details

With molecular data (`dv_spec(weight_type = "reads"`, `"rra"` or
`"proportion")`), the `weight` column holds reads, relative read
abundance or proportions, not prey mass: the share is reported as
`pct_reads` (pooled share of reads), `pct_rra` (mean RRA over samples)
or `pct_proportion`, never as `pct_weight`, and IRI, %IRI and %PSIRI,
which are built on %W, are left out. With `weight_type = "volume"`, the
share is %V (`pct_volume`) and IRI is the volumetric IRI of Pinkas et
al. (1971). With `weight_type = "estimated"` (mixing-model
contributions), only `pct_estimated` (and %N if counts are given) is
reported: %FO, %records, IRI and %PSIRI rest on prey presence, which a
mixing model does not give.

%N, %W and %records are shares of the prey identified at `rank`, as in
the rest of DietView: they add up to 100. A missing count or weight is
"not measured", not 0: %N and %W are shares of the measured records, a
prey never counted (or weighed) in a group gets `NA`, and the provenance
and a warning say how many records were not measured. %PSIRI (Brown et
al. 2012) needs counts or weights: it is not given when the spec has
neither. Within a stomach it uses the measures known for every
identified prey of that stomach (both, or the one that is complete); a
stomach where neither is complete adds nothing to it. If nothing is
identified at `rank` in the groups asked for, the function stops with a
message. %FO is over all the group's stomachs with food, including those
whose prey are not identified at `rank`; `coverage` gives the percentage
of the group's records identified at `rank`. With `include_na = TRUE`
the unidentified records become one prey called `"NA"`. Empty stomachs
set aside with `dv_prepare(empty = )` are not counted. When one row of
the stomach column is a pooled sample (`dv_spec(n_pooled = )`), %FO is
the share of samples, not of fish.

## References

Pinkas L., Oliphant M.S. & Iverson I.L.K. (1971) Food habits of
albacore, bluefin tuna and bonito in California waters. California
Department of Fish and Game, Fish Bulletin 152.

Brown S.C., Bizzarro J.J., Cailliet G.M. & Ebert D.A. (2012) Breaking
with tradition: redefining measures for diet description with a case
study of the Aleutian skate. Environmental Biology of Fishes 95: 3-20.

## See also

[`dv_diversity()`](https://sosthenea.github.io/DietView/dev/reference/dv_diversity.md),
[`dv_accumulation()`](https://sosthenea.github.io/DietView/dev/reference/dv_accumulation.md),
[`dv_rank_table()`](https://sosthenea.github.io/DietView/dev/reference/dv_rank_table.md)
for the hierarchical view.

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
comp <- dv_composition(prep, rank = "family")
comp[comp$metric == "pct_psiri" & comp$estimate > 10, ]
#> <dv_result> Diet composition (%FO, %N, %W, IRI, %PSIRI)
#>   rank: family | currency: all | denominator: %FO: stomachs with food in each group; other shares: prey identified at rank
#>   filters: records not identified at rank left out of the shares
#>   ref: Pinkas et al. 1971; Brown et al. 2012
#>      predator_common        prey    metric estimate n_stomachs n_with_prey
#> 317  American plaice  Gammaridae pct_psiri    17.51       1389         300
#> 838     Atlantic cod  Gammaridae pct_psiri    16.66       2539         921
#> 839     Atlantic cod    Thoridae pct_psiri    10.21       2539         592
#> 1227      White hake  Pandalidae pct_psiri    23.28        478         138
#> 1228      White hake Crangonidae pct_psiri    17.85        478         116
#>      coverage
#> 317      39.6
#> 838      51.2
#> 839      51.2
#> 1227     59.1
#> 1228     59.1
# with intervals, by period (resampling stomachs)
# \donttest{
ci <- dv_composition(prep, rank = "class", by = "period", ci = TRUE,
                     n_boot = 199, seed = 1)
ci[ci$metric == "pct_fo", ]
#> <dv_result> Diet composition (%FO, %N, %W, IRI, %PSIRI)
#>   rank: class | currency: all | 95% bootstrap percentile interval, 199 replicates, unit: stomach | denominator: %FO: stomachs with food in each group; other shares: prey identified at rank
#>   filters: records not identified at rank left out of the shares
#>   ref: Pinkas et al. 1971; Brown et al. 2012
#>     predator_common    period                prey metric estimate n_stomachs
#> 14  American plaice 2004-2006        Malacostraca pct_fo 79.81000        951
#> 15  American plaice 2004-2006          Polychaeta pct_fo 22.29000        951
#> 16  American plaice 2004-2006         Ophiuroidea pct_fo 10.52000        951
#> 17  American plaice 2004-2006           Teleostei pct_fo  9.46400        951
#> 18  American plaice 2004-2006            Bivalvia pct_fo  5.46800        951
#> 19  American plaice 2004-2006          Echinoidea pct_fo  2.62900        951
#> 20  American plaice 2004-2006          Gastropoda pct_fo  1.26200        951
#> 21  American plaice 2004-2006            Copepoda pct_fo  1.05200        951
#> 22  American plaice 2004-2006            Hydrozoa pct_fo  0.42060        951
#> 23  American plaice 2004-2006       Holothuroidea pct_fo  0.42060        951
#> 24  American plaice 2004-2006             Insecta pct_fo  0.31550        951
#> 25  American plaice 2004-2006          Ascidiacea pct_fo  0.31550        951
#> 26  American plaice 2004-2006          Asteroidea pct_fo  0.21030        951
#> 108 American plaice 2018-2019        Malacostraca pct_fo 70.55000        438
#> 109 American plaice 2018-2019          Polychaeta pct_fo 23.06000        438
#> 110 American plaice 2018-2019           Teleostei pct_fo 17.35000        438
#> 111 American plaice 2018-2019         Ophiuroidea pct_fo  9.13200        438
#> 112 American plaice 2018-2019            Bivalvia pct_fo  5.93600        438
#> 113 American plaice 2018-2019          Echinoidea pct_fo  3.42500        438
#> 114 American plaice 2018-2019          Gastropoda pct_fo  2.05500        438
#> 115 American plaice 2018-2019            Copepoda pct_fo  1.14200        438
#> 116 American plaice 2018-2019       Holothuroidea pct_fo  0.68490        438
#> 117 American plaice 2018-2019        Hexacorallia pct_fo  0.45660        438
#> 118 American plaice 2018-2019          Asteroidea pct_fo  0.22830        438
#> 119 American plaice 2018-2019            Hydrozoa pct_fo  0.22830        438
#> 120 American plaice 2018-2019 Annelida (no class) pct_fo  0.22830        438
#> 121 American plaice 2018-2019          Ascidiacea pct_fo  0.22830        438
#> 122 American plaice 2018-2019           Ostracoda pct_fo  0.22830        438
#> 123 American plaice 2018-2019         Thecostraca pct_fo  0.22830        438
#> 220    Atlantic cod 2004-2006        Malacostraca pct_fo 89.36000       2096
#> 221    Atlantic cod 2004-2006           Teleostei pct_fo 39.65000       2096
#> 222    Atlantic cod 2004-2006          Polychaeta pct_fo 34.21000       2096
#> 223    Atlantic cod 2004-2006            Bivalvia pct_fo  7.77700       2096
#> 224    Atlantic cod 2004-2006         Ophiuroidea pct_fo  2.62400       2096
#> 225    Atlantic cod 2004-2006          Gastropoda pct_fo  1.71800       2096
#> 226    Atlantic cod 2004-2006            Copepoda pct_fo  1.67000       2096
#> 227    Atlantic cod 2004-2006            Hydrozoa pct_fo  0.95420       2096
#> 228    Atlantic cod 2004-2006         Cephalopoda pct_fo  0.71560       2096
#> 229    Atlantic cod 2004-2006       Holothuroidea pct_fo  0.57250       2096
#> 230    Atlantic cod 2004-2006          Echinoidea pct_fo  0.38170       2096
#> 231    Atlantic cod 2004-2006          Asteroidea pct_fo  0.09542       2096
#> 232    Atlantic cod 2004-2006      Polyplacophora pct_fo  0.09542       2096
#> 233    Atlantic cod 2004-2006 Annelida (no class) pct_fo  0.04771       2096
#> 234    Atlantic cod 2004-2006           Ostracoda pct_fo  0.04771       2096
#> 235    Atlantic cod 2004-2006          Scaphopoda pct_fo  0.04771       2096
#> 331    Atlantic cod 2018-2019        Malacostraca pct_fo 80.81000        443
#> 332    Atlantic cod 2018-2019           Teleostei pct_fo 31.83000        443
#> 333    Atlantic cod 2018-2019          Polychaeta pct_fo 23.48000        443
#> 334    Atlantic cod 2018-2019            Copepoda pct_fo  7.22300        443
#> 335    Atlantic cod 2018-2019         Ophiuroidea pct_fo  3.61200        443
#> 336    Atlantic cod 2018-2019          Gastropoda pct_fo  1.35400        443
#> 337    Atlantic cod 2018-2019            Bivalvia pct_fo  0.90290        443
#> 338    Atlantic cod 2018-2019          Echinoidea pct_fo  0.67720        443
#> 339    Atlantic cod 2018-2019         Cephalopoda pct_fo  0.67720        443
#> 340    Atlantic cod 2018-2019          Asteroidea pct_fo  0.45150        443
#> 341    Atlantic cod 2018-2019       Holothuroidea pct_fo  0.45150        443
#> 342    Atlantic cod 2018-2019           Ostracoda pct_fo  0.45150        443
#> 343    Atlantic cod 2018-2019 Annelida (no class) pct_fo  0.22570        443
#> 344    Atlantic cod 2018-2019         Pycnogonida pct_fo  0.22570        443
#> 345    Atlantic cod 2018-2019      Elasmobranchii pct_fo  0.22570        443
#> 430      White hake 2004-2006        Malacostraca pct_fo 89.97000        299
#> 431      White hake 2004-2006           Teleostei pct_fo 24.41000        299
#> 432      White hake 2004-2006          Polychaeta pct_fo  9.03000        299
#> 433      White hake 2004-2006            Copepoda pct_fo  2.34100        299
#> 434      White hake 2004-2006            Bivalvia pct_fo  1.00300        299
#> 435      White hake 2004-2006         Cephalopoda pct_fo  0.66890        299
#> 436      White hake 2004-2006          Gastropoda pct_fo  0.33440        299
#> 437      White hake 2004-2006       Holothuroidea pct_fo  0.33440        299
#> 438      White hake 2004-2006              Myxini pct_fo  0.33440        299
#> 492      White hake 2018-2019        Malacostraca pct_fo 80.45000        179
#> 493      White hake 2018-2019           Teleostei pct_fo 37.43000        179
#> 494      White hake 2018-2019          Polychaeta pct_fo 13.41000        179
#> 495      White hake 2018-2019            Copepoda pct_fo  1.67600        179
#> 496      White hake 2018-2019          Gastropoda pct_fo  0.55870        179
#> 497      White hake 2018-2019          Echinoidea pct_fo  0.55870        179
#> 498      White hake 2018-2019         Cephalopoda pct_fo  0.55870        179
#> 499      White hake 2018-2019              Myxini pct_fo  0.55870        179
#>     n_with_prey coverage      lo      hi n_boot_ok
#> 14          759     95.3 77.5000 82.6700       199
#> 15          212     95.3 19.5600 25.0300       199
#> 16          100     95.3  8.6170 12.5100       199
#> 17           90     95.3  7.2560 11.4600       199
#> 18           52     95.3  3.8910  6.9450       199
#> 19           25     95.3  1.6820  3.5800       199
#> 20           12     95.3  0.6309  1.8930       199
#> 21           10     95.3  0.5258  1.6820       199
#> 22            4     95.3  0.1052  0.8412       199
#> 23            4     95.3  0.1052  0.8412       199
#> 24            3     95.3  0.0000  0.6309       199
#> 25            3     95.3  0.0000  0.6309       199
#> 26            2     95.3  0.0000  0.5258       199
#> 108         309     95.2 66.1900 74.8900       199
#> 109         101     95.2 19.1700 26.5200       199
#> 110          76     95.2 13.4600 21.4700       199
#> 111          40     95.2  6.3930 11.6400       199
#> 112          26     95.2  3.8700  8.4470       199
#> 113          15     95.2  1.8260  5.2510       199
#> 114           9     95.2  1.1300  3.6530       199
#> 115           5     95.2  0.4452  2.2950       199
#> 116           3     95.2  0.0000  1.3810       199
#> 117           2     95.2  0.0000  1.1420       199
#> 118           1     95.2  0.0000  0.6963       199
#> 119           1     95.2  0.0000  0.6849       199
#> 120           1     95.2  0.0000  0.9132       199
#> 121           1     95.2  0.0000  0.6849       199
#> 122           1     95.2  0.0000  0.6849       199
#> 123           1     95.2  0.0000  0.6849       199
#> 220        1873     92.1 88.0100 90.5100       199
#> 221         831     92.1 37.4000 41.3700       199
#> 222         717     92.1 32.3900 36.0300       199
#> 223         163     92.1  6.7150  8.9270       199
#> 224          55     92.1  2.0040  3.2940       199
#> 225          36     92.1  1.2400  2.2450       199
#> 226          35     92.1  1.1930  2.2450       199
#> 227          20     92.1  0.5701  1.2880       199
#> 228          15     92.1  0.3817  1.0520       199
#> 229          12     92.1  0.2863  0.9542       199
#> 230           8     92.1  0.1431  0.7156       199
#> 231           2     92.1  0.0000  0.2385       199
#> 232           2     92.1  0.0000  0.2409       199
#> 233           1     92.1  0.0000  0.1431       199
#> 234           1     92.1  0.0000  0.1908       199
#> 235           1     92.1  0.0000  0.1431       199
#> 331         358     96.3 76.7400 84.2000       199
#> 332         141     96.3 27.7400 35.8900       199
#> 333         104     96.3 19.8600 27.0900       199
#> 334          32     96.3  5.1920  9.7070       199
#> 335          16     96.3  1.8060  5.4180       199
#> 336           6     96.3  0.4515  2.4830       199
#> 337           4     96.3  0.2257  1.8060       199
#> 338           3     96.3  0.0000  1.5800       199
#> 339           3     96.3  0.0000  1.3540       199
#> 340           2     96.3  0.0000  1.1290       199
#> 341           2     96.3  0.0000  1.1290       199
#> 342           2     96.3  0.0000  1.3540       199
#> 343           1     96.3  0.0000  0.6772       199
#> 344           1     96.3  0.0000  0.6885       199
#> 345           1     96.3  0.0000  0.6772       199
#> 430         269     92.9 87.2700 93.3100       199
#> 431          73     92.9 19.7300 29.1000       199
#> 432          27     92.9  6.0030 12.0400       199
#> 433           7     92.9  0.6689  4.0130       199
#> 434           3     92.9  0.0000  2.0230       199
#> 435           2     92.9  0.0000  1.6720       199
#> 436           1     92.9  0.0000  1.0200       199
#> 437           1     92.9  0.0000  1.0030       199
#> 438           1     92.9  0.0000  1.0030       199
#> 492         144     96.8 75.3900 86.0300       199
#> 493          67     96.8 30.7300 44.1600       199
#> 494          24     96.8  8.9110 19.0200       199
#> 495           3     96.8  0.0000  3.9110       199
#> 496           1     96.8  0.0000  1.6760       199
#> 497           1     96.8  0.0000  1.6760       199
#> 498           1     96.8  0.0000  1.7040       199
#> 499           1     96.8  0.0000  1.6760       199
# }
```
