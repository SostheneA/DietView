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
# Small demonstration only. Use more replicates for inference.
ci <- dv_composition(prep, rank = "class", by = "period", ci = TRUE,
                     n_boot = 19, seed = 1)
ci[ci$metric == "pct_fo", ]
#> <dv_result> Diet composition (%FO, %N, %W, IRI, %PSIRI)
#>   rank: class | currency: all | 95% bootstrap percentile interval, 19 replicates, unit: stomach | denominator: %FO: stomachs with food in each group; other shares: prey identified at rank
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
#>     n_with_prey coverage       lo       hi n_boot_ok
#> 14          759     95.3 77.85000 82.59000        19
#> 15          212     95.3 19.81000 24.47000        19
#> 16          100     95.3  8.92700 11.74000        19
#> 17           90     95.3  7.92300 10.91000        19
#> 18           52     95.3  3.78500  6.99800        19
#> 19           25     95.3  1.56700  3.33900        19
#> 20           12     95.3  0.67820  1.96100        19
#> 21           10     95.3  0.57310  1.42500        19
#> 22            4     95.3  0.15250  0.73610        19
#> 23            4     95.3  0.00000  0.79390        19
#> 24            3     95.3  0.04732  0.85170        19
#> 25            3     95.3  0.00000  0.68870        19
#> 26            2     95.3  0.00000  0.53630        19
#> 108         309     95.2 66.16000 74.50000        19
#> 109         101     95.2 19.61000 25.80000        19
#> 110          76     95.2 13.65000 21.38000        19
#> 111          40     95.2  6.53000 11.31000        19
#> 112          26     95.2  4.08700  7.68300        19
#> 113          15     95.2  1.67800  5.25100        19
#> 114           9     95.2  1.34700  3.24200        19
#> 115           5     95.2  0.33110  1.72400        19
#> 116           3     95.2  0.00000  1.03900        19
#> 117           2     95.2  0.00000  1.03900        19
#> 118           1     95.2  0.00000  0.35390        19
#> 119           1     95.2  0.00000  0.45660        19
#> 120           1     95.2  0.00000  0.81050        19
#> 121           1     95.2  0.00000  0.45660        19
#> 122           1     95.2  0.00000  0.58220        19
#> 123           1     95.2  0.00000  0.58220        19
#> 220        1873     92.1 88.22000 90.77000        19
#> 221         831     92.1 37.86000 41.12000        19
#> 222         717     92.1 32.81000 36.08000        19
#> 223         163     92.1  6.36200  8.82900        19
#> 224          55     92.1  2.13700  3.08900        19
#> 225          36     92.1  1.30500  2.22600        19
#> 226          35     92.1  1.38400  2.23000        19
#> 227          20     92.1  0.57250  1.29300        19
#> 228          15     92.1  0.44610  0.95420        19
#> 229          12     92.1  0.32920  0.91600        19
#> 230           8     92.1  0.23850  0.72520        19
#> 231           2     92.1  0.00000  0.21710        19
#> 232           2     92.1  0.00000  0.26960        19
#> 233           1     92.1  0.00000  0.09542        19
#> 234           1     92.1  0.00000  0.16940        19
#> 235           1     92.1  0.00000  0.16940        19
#> 331         358     96.3 78.86000 82.17000        19
#> 332         141     96.3 26.19000 35.69000        19
#> 333         104     96.3 21.28000 25.33000        19
#> 334          32     96.3  5.29300  8.25100        19
#> 335          16     96.3  1.68200  4.28900        19
#> 336           6     96.3  0.65460  2.50600        19
#> 337           4     96.3  0.10160  1.82800        19
#> 338           3     96.3  0.22570  1.50100        19
#> 339           3     96.3  0.00000  1.35400        19
#> 340           2     96.3  0.00000  0.92550        19
#> 341           2     96.3  0.00000  1.15100        19
#> 342           2     96.3  0.00000  0.92550        19
#> 343           1     96.3  0.00000  0.57560        19
#> 344           1     96.3  0.00000  0.90290        19
#> 345           1     96.3  0.00000  0.67720        19
#> 430         269     92.9 86.92000 93.38000        19
#> 431          73     92.9 19.52000 29.35000        19
#> 432          27     92.9  6.68900 11.25000        19
#> 433           7     92.9  1.33800  3.52800        19
#> 434           3     92.9  0.33440  1.85600        19
#> 435           2     92.9  0.00000  1.37100        19
#> 436           1     92.9  0.00000  0.66890        19
#> 437           1     92.9  0.00000  0.85280        19
#> 438           1     92.9  0.00000  1.18700        19
#> 492         144     96.8 75.67000 84.22000        19
#> 493          67     96.8 32.54000 42.51000        19
#> 494          24     96.8  8.52000 18.24000        19
#> 495           3     96.8  0.00000  2.84900        19
#> 496           1     96.8  0.00000  1.42500        19
#> 497           1     96.8  0.00000  1.11700        19
#> 498           1     96.8  0.00000  1.67600        19
#> 499           1     96.8  0.00000  1.67600        19
# }
```
