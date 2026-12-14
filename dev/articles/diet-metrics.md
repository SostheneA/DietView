# Diet metrics and their uncertainty

The sunburst shows what a predator ate. A diet study then reports
numbers: the standard composition indices, diet breadth, whether enough
stomachs were examined, how two diets overlap, how the predator-prey
network is built and how it changes, which prey are eaten more than they
are available, and how large the prey are. This article runs each
DietView metric once, on five commercial fish of the southern Gulf of
St. Lawrence, and says what each number means and what it does not.

| Question | Function |
|----|----|
| What is the diet made of? (%FO, %N, %W, IRI, %PSIRI) | [`dv_composition()`](https://sosthenea.github.io/DietView/dev/reference/dv_composition.md) |
| How broad is the diet? | [`dv_diversity()`](https://sosthenea.github.io/DietView/dev/reference/dv_diversity.md) |
| Were enough stomachs examined? | [`dv_accumulation()`](https://sosthenea.github.io/DietView/dev/reference/dv_accumulation.md) |
| Do two diets overlap? | `dv_overlap(format = "long")` |
| How is the predator-prey network built? | [`dv_network_metrics()`](https://sosthenea.github.io/DietView/dev/reference/dv_network_metrics.md) |
| Did the links change between periods? | [`dv_turnover()`](https://sosthenea.github.io/DietView/dev/reference/dv_turnover.md) |
| Does a result hold at another rank? | [`dv_rank_sensitivity()`](https://sosthenea.github.io/DietView/dev/reference/dv_rank_sensitivity.md) |
| Which prey are eaten more than available? | [`dv_selectivity()`](https://sosthenea.github.io/DietView/dev/reference/dv_selectivity.md) |
| How large are the prey against the predator? | [`dv_prey_size()`](https://sosthenea.github.io/DietView/dev/reference/dv_prey_size.md) |

DietView describes; it does not fit models that need biological
parameters from outside the data (consumption rates, evacuation models,
mixing models).

## The data

``` r

library(DietView)

phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]
dat <- dat[dat$predator_common %in% c("Atlantic cod", "American plaice", "White hake",
                                      "Yellowtail flounder", "Winter flounder"), ]
spec <- dv_spec(predator = "predator_common", stomach = "stomach_id",
                prey_id = "prey_aphia_id", prey_name = "prey_name",
                weight = "prey_weight_g", count = "prey_count",
                covariates = c("period", "size_class"))
prep <- dv_prepare(dat, spec, taxonomy = "table", lineage = sgsl_lineage,
                   verbose = FALSE)
prep
#> <dietview_prep>
#>   records   : 19083 
#>   stomachs  : 5630 
#>   predators : 5 
#>   ranks     : kingdom > phylum > class > order > family > genus > species 
#>   covariates: period, size_class 
#>   source    : table
```

## Every metric returns a `dv_result`

Each metric returns a data.frame with one row per group and metric: the
group columns, `metric`, `estimate`, the interval `lo`, `hi` when
`ci = TRUE`, `n_stomachs` (the stomachs behind the estimate) and
`coverage` (the percentage of the group’s records identified at the rank
used). A header says how it was computed;
[`dv_provenance()`](https://sosthenea.github.io/DietView/dev/reference/dv_result.md)
returns the same record as a list, to paste into a methods section.

The intervals are percentile bootstrap intervals: the stomachs are
resampled within each group (or the sets, hauls or stations named by
`boot_unit`, when the stomachs of one set are not independent). They
describe sampling variation between stomachs. In simulations with known
diets, 95% intervals covered the true value in about 90 to 95% of
samples of 150 stomachs, less for the dominant and the rarest prey: read
them as a guide, not as an exact test.

## Composition

``` r

comp <- dv_composition(prep, rank = "family", by = "period")
comp[comp$predator_common == "Atlantic cod" & comp$metric == "pct_psiri" &
       comp$estimate > 5, ]
#> <dv_result> Diet composition (%FO, %N, %W, IRI, %PSIRI)
#>   rank: family | currency: all | denominator: %FO: stomachs with food in each group; other shares: prey identified at rank
#>   filters: records not identified at rank left out of the shares
#>   ref: Pinkas et al. 1971; Brown et al. 2012
#>      predator_common    period         prey    metric estimate n_stomachs
#> 900     Atlantic cod 2004-2006   Gammaridae pct_psiri   20.160       2096
#> 901     Atlantic cod 2004-2006     Thoridae pct_psiri   11.560       2096
#> 902     Atlantic cod 2004-2006  Crangonidae pct_psiri    9.217       2096
#> 903     Atlantic cod 2004-2006   Pandalidae pct_psiri    8.415       2096
#> 904     Atlantic cod 2004-2006  Oregoniidae pct_psiri    5.711       2096
#> 905     Atlantic cod 2004-2006   Hyperiidae pct_psiri    5.503       2096
#> 906     Atlantic cod 2004-2006  Stichaeidae pct_psiri    5.388       2096
#> 1224    Atlantic cod 2018-2019  Oregoniidae pct_psiri    9.168        443
#> 1225    Atlantic cod 2018-2019   Hyperiidae pct_psiri    6.317        443
#> 1226    Atlantic cod 2018-2019   Pandalidae pct_psiri    5.713        443
#> 1227    Atlantic cod 2018-2019 Euphausiidae pct_psiri    5.526        443
#>      n_with_prey coverage
#> 900          920     52.2
#> 901          564     52.2
#> 902          404     52.2
#> 903          356     52.2
#> 904          244     52.2
#> 905          203     52.2
#> 906          206     52.2
#> 1224          64     43.8
#> 1225          37     43.8
#> 1226          42     43.8
#> 1227          34     43.8
dv_provenance(comp)$denominator
#> [1] "%FO: stomachs with food in each group; other shares: prey identified at rank"
```

`pct_fo` is the share of the group’s stomachs holding the prey;
`pct_number`, `pct_weight` and `pct_records` are shares of the prey
identified at the rank and add up to 100; `iri` and `pct_iri` follow
Pinkas et al. (1971); and `pct_psiri`, the prey-specific index of
relative importance of Brown et al. (2012), averages the prey’s share
within each stomach. Its sum over prey is the percentage of stomachs
with prey identified at the rank.

With intervals, for one predator to keep the example fast:

``` r

cod <- dv_prepare(dat[dat$predator_common == "Atlantic cod", ], spec,
                  taxonomy = "table", lineage = sgsl_lineage, verbose = FALSE)
ci <- dv_composition(cod, rank = "class", by = "period", ci = TRUE,
                     n_boot = 199, seed = 1)
ci[ci$metric == "pct_weight" & ci$estimate > 5,
   c("period", "prey", "estimate", "lo", "hi", "n_stomachs")]
#> <dv_result> Diet composition (%FO, %N, %W, IRI, %PSIRI)
#>   rank: class | currency: all | 95% bootstrap percentile interval, 199 replicates, unit: stomach | denominator: %FO: stomachs with food in each group; other shares: prey identified at rank
#>   filters: records not identified at rank left out of the shares
#>   ref: Pinkas et al. 1971; Brown et al. 2012
#>        period         prey estimate    lo    hi n_stomachs
#> 97  2004-2006    Teleostei    51.24 46.44 56.83       2096
#> 98  2004-2006 Malacostraca    39.81 35.09 44.35       2096
#> 203 2018-2019    Teleostei    59.59 48.51 69.39        443
#> 204 2018-2019 Malacostraca    36.18 27.43 45.75        443
```

**Missing values are not zeros.** A record without a weight (or a count)
was not measured: %W and %N are shares of the measured records, a prey
never weighed in a group gets `NA`, and the provenance says how many
records were not measured. Read %W with that coverage in mind.

## Diet breadth

``` r

div <- dv_diversity(prep, rank = "family", by = "period")
div[div$metric %in% c("richness", "hill_1", "hill_2", "levins_std"), ]
#> <dv_result> Diet diversity and niche breadth
#>   rank: family | currency: weight | denominator: prey shares pooled over each group's stomachs, by weight
#>   filters: records not identified at rank left out
#>   ref: Hill 1973; Levins 1968; Hurlbert 1978
#>        predator_common    period     metric estimate n_stomachs coverage
#> 1      American plaice 2004-2006   richness 43.00000        951     40.9
#> 4      American plaice 2004-2006     hill_1 13.63000        951     40.9
#> 5      American plaice 2004-2006     hill_2  9.41100        951     40.9
#> 7      American plaice 2004-2006 levins_std  0.20030        951     40.9
#> 8      American plaice 2018-2019   richness 58.00000        438     37.1
#> 11     American plaice 2018-2019     hill_1 22.29000        438     37.1
#> 12     American plaice 2018-2019     hill_2 15.05000        438     37.1
#> 14     American plaice 2018-2019 levins_std  0.24650        438     37.1
#> 15        Atlantic cod 2004-2006   richness 48.00000       2096     52.2
#> 18        Atlantic cod 2004-2006     hill_1 11.95000       2096     52.2
#> 19        Atlantic cod 2004-2006     hill_2  7.03500       2096     52.2
#> 21        Atlantic cod 2004-2006 levins_std  0.12840       2096     52.2
#> 22        Atlantic cod 2018-2019   richness 45.00000        443     43.8
#> 25        Atlantic cod 2018-2019     hill_1 10.76000        443     43.8
#> 26        Atlantic cod 2018-2019     hill_2  8.02500        443     43.8
#> 28        Atlantic cod 2018-2019 levins_std  0.15960        443     43.8
#> 29          White hake 2004-2006   richness 31.00000        299     63.7
#> 32          White hake 2004-2006     hill_1  7.10400        299     63.7
#> 33          White hake 2004-2006     hill_2  4.85300        299     63.7
#> 35          White hake 2004-2006 levins_std  0.12840        299     63.7
#> 36          White hake 2018-2019   richness 26.00000        179     50.4
#> 39          White hake 2018-2019     hill_1  3.03800        179     50.4
#> 40          White hake 2018-2019     hill_2  1.78100        179     50.4
#> 42          White hake 2018-2019 levins_std  0.03125        179     50.4
#> 43     Winter flounder 2004-2006   richness 30.00000        345     41.1
#> 46     Winter flounder 2004-2006     hill_1  7.96200        345     41.1
#> 47     Winter flounder 2004-2006     hill_2  4.13700        345     41.1
#> 49     Winter flounder 2004-2006 levins_std  0.10820        345     41.1
#> 50     Winter flounder 2018-2019   richness 32.00000        156     32.6
#> 53     Winter flounder 2018-2019     hill_1  7.63400        156     32.6
#> 54     Winter flounder 2018-2019     hill_2  4.77900        156     32.6
#> 56     Winter flounder 2018-2019 levins_std  0.12190        156     32.6
#> 57 Yellowtail flounder 2004-2006   richness 35.00000        529     50.9
#> 60 Yellowtail flounder 2004-2006     hill_1  2.65000        529     50.9
#> 61 Yellowtail flounder 2004-2006     hill_2  1.53000        529     50.9
#> 63 Yellowtail flounder 2004-2006 levins_std  0.01560        529     50.9
#> 64 Yellowtail flounder 2018-2019   richness 34.00000        194     33.1
#> 67 Yellowtail flounder 2018-2019     hill_1 10.34000        194     33.1
#> 68 Yellowtail flounder 2018-2019     hill_2  7.23000        194     33.1
#> 70 Yellowtail flounder 2018-2019 levins_std  0.18880        194     33.1
```

`hill_2` is the inverse Simpson index and Levins’ niche breadth B;
`levins_std` is its standardised form, from 0 (one prey) to 1 (all prey
equal). Richness and the other indices computed from pooled shares grow
with the number of stomachs: compare groups of similar size. In
simulations the Hill numbers were about 5% low with 50 stomachs and 1 to
2% low with 200. Richness gets no bootstrap interval, because a resample
misses the rare prey; Chao2 in
[`dv_accumulation()`](https://sosthenea.github.io/DietView/dev/reference/dv_accumulation.md)
is the estimate to use.

## Were enough stomachs examined?

``` r

acc <- dv_accumulation(prep, rank = "family")
acc[acc$metric %in% c("n_taxa", "chao2", "completeness", "coverage", "slope_end"), ]
#> <dv_result> Prey accumulation and sample adequacy
#>   rank: family | currency: incidence | denominator: stomachs with food in each group
#>   filters: records not identified at rank left out
#>   ref: Chao 1987; Colwell et al. 2004; Chao & Jost 2012; Bizzarro et al. 2007
#>        predator_common       metric  estimate n_stomachs coverage
#> 1      American plaice       n_taxa 7.900e+01       1389     39.6
#> 2      American plaice        chao2 1.070e+02       1389     39.6
#> 3      American plaice completeness 7.382e+01       1389     39.6
#> 4      American plaice     coverage 9.729e+01       1389     39.6
#> 5      American plaice    slope_end 1.944e-02       1389     39.6
#> 8         Atlantic cod       n_taxa 7.100e+01       2539     51.2
#> 9         Atlantic cod        chao2 7.991e+01       2539     51.2
#> 10        Atlantic cod completeness 8.885e+01       2539     51.2
#> 11        Atlantic cod     coverage 9.966e+01       2539     51.2
#> 12        Atlantic cod    slope_end 5.514e-03       2539     51.2
#> 15          White hake       n_taxa 4.400e+01        478     59.1
#> 16          White hake        chao2 4.899e+01        478     59.1
#> 17          White hake completeness 8.982e+01        478     59.1
#> 18          White hake     coverage 9.822e+01        478     59.1
#> 19          White hake    slope_end 2.092e-02        478     59.1
#> 22     Winter flounder       n_taxa 5.400e+01        501     38.7
#> 23     Winter flounder        chao2 8.284e+01        501     38.7
#> 24     Winter flounder completeness 6.518e+01        501     38.7
#> 25     Winter flounder     coverage 9.684e+01        501     38.7
#> 26     Winter flounder    slope_end 3.393e-02        501     38.7
#> 29 Yellowtail flounder       n_taxa 5.600e+01        723     46.6
#> 30 Yellowtail flounder        chao2 7.205e+01        723     46.6
#> 31 Yellowtail flounder completeness 7.772e+01        723     46.6
#> 32 Yellowtail flounder     coverage 9.868e+01        723     46.6
#> 33 Yellowtail flounder    slope_end 2.075e-02        723     46.6
```

The exact rarefaction curve is in `attr(acc, "curve")`. `coverage` is
the sample coverage for incidence data (Chao & Jost 2012); `slope_end`
is the number of new taxa expected from one more stomach, often compared
with 0.05 (Bizzarro et al. 2007). Chao2 is a lower bound of the
richness: with many rare prey it stays below the true number until the
sample is large.

## Diet overlap

``` r

ov <- dv_overlap(prep, rank = "family", index = "schoener", format = "long")
ov[order(-ov$estimate), ][1:5, ]
#> <dv_result> Diet overlap: schoener
#>   rank: family | currency: weight | denominator: prey shares by weight identified at rank in each group
#>   filters: records not identified at rank left out
#>   ref: Schoener 1970
#>            group_a             group_b   metric estimate n_stomachs_a
#> 1  American plaice        Atlantic cod schoener   0.4752         1389
#> 5     Atlantic cod          White hake schoener   0.4198         2539
#> 10 Winter flounder Yellowtail flounder schoener   0.3066          501
#> 2  American plaice          White hake schoener   0.2391         1389
#> 3  American plaice     Winter flounder schoener   0.2150         1389
#>    n_stomachs_b coverage_a coverage_b
#> 1          2539       37.9       68.6
#> 5           478       68.6       76.3
#> 10          723       26.8       34.0
#> 2           478       37.9       76.3
#> 3           501       37.9       26.8
```

Schoener’s index is biased low in small samples, because sampling noise
adds differences between the two diets: with 100 stomachs per group it
was 0.04 below the true overlap in simulations. Pianka’s and
Morisita-Horn’s indices were nearly unbiased. Values above 0.6 are often
read as a biologically meaningful overlap (Wallace 1981); report the
rank and the coverage with the index.

## Network structure and turnover

``` r

net <- dv_network_metrics(prep, rank = "family", by = "period")
net[net$metric %in% c("n_links", "connectance", "generality_w", "vulnerability_w"), ]
#> <dv_result> Structure of the predator-prey network
#>   rank: family | currency: weight | denominator: links = predator x prey at rank with %FO > 0; weights: weight (diet)
#>   filters: records not identified at rank left out
#>   ref: Bersier et al. 2002; Dormann et al. 2009
#>       period          metric estimate n_stomachs
#> 3  2004-2006         n_links 187.0000       4220
#> 4  2004-2006     connectance   0.5194       4220
#> 8  2004-2006    generality_w   8.6590       4220
#> 9  2004-2006 vulnerability_w   2.0720       4220
#> 12 2018-2019         n_links 195.0000       1410
#> 13 2018-2019     connectance   0.4643       1410
#> 17 2018-2019    generality_w  10.8100       1410
#> 18 2018-2019 vulnerability_w   2.3550       1410
```

``` r

tv <- dv_turnover(prep, by = "period", rank = "family")
tv
#> <dv_result> Turnover of predator-prey links (beta diversity of interactions)
#>   rank: family | currency: presence | denominator: links = predator x prey at rank with %FO > 0
#>   filters: records not identified at rank left out
#>   ref: Poisot et al. 2012; partition of Fruend 2021
#>      level_a   level_b        metric estimate n_stomachs_a n_stomachs_b
#> 1  2004-2006 2018-2019        beta_s   0.4337         4220         1410
#> 2  2004-2006 2018-2019       beta_wn   0.5916         4220         1410
#> 3  2004-2006 2018-2019       beta_os   0.1990         4220         1410
#> 4  2004-2006 2018-2019       beta_st   0.3927         4220         1410
#> 5  2004-2006 2018-2019     n_links_a 187.0000         4220         1410
#> 6  2004-2006 2018-2019     n_links_b 195.0000         4220         1410
#> 7  2004-2006 2018-2019  links_shared  78.0000         4220         1410
#> 8  2004-2006 2018-2019    links_lost 109.0000         4220         1410
#> 9  2004-2006 2018-2019  links_gained 117.0000         4220         1410
#> 10 2004-2006 2018-2019 links_rewired  76.0000         4220         1410
head(attr(tv, "links"))
#>     level_a   level_b predator_common        prey      fo_a     fo_b
#> 1 2004-2006 2018-2019 Winter flounder  Gammaridae 43.478261       NA
#> 2 2004-2006 2018-2019 Winter flounder Diastylidae  9.855072       NA
#> 3 2004-2006 2018-2019 Winter flounder   Cardiidae  4.637681       NA
#> 4 2004-2006 2018-2019 Winter flounder Crangonidae  1.739130 1.282051
#> 5 2004-2006 2018-2019 Winter flounder Caprellidae  6.956522 5.769231
#> 6 2004-2006 2018-2019 Winter flounder  Buccinidae  1.449275       NA
#>             fate
#> 1 lost: rewiring
#> 2 lost: rewiring
#> 3 lost: rewiring
#> 4         shared
#> 5         shared
#> 6 lost: rewiring
```

A link is a presence in the stomachs, so the number of links grows with
the number of stomachs, and sampling alone produces turnover: in
simulations of two periods with the same true network, `beta_wn` was
0.15 with 50 stomachs per predator and period, 0.07 with 200 and 0.01
with 1000. Read a turnover against what sampling alone gives at the same
effort, and compare the results with and without `min_fo`.

## Does it hold at another rank?

``` r

rs <- dv_rank_sensitivity(prep, dv_diversity, ranks = c("class", "order", "family"))
rs[rs$metric == "hill_1" & rs$predator_common == "Atlantic cod", ]
#> <dv_result> Diet diversity and niche breadth - across ranks
#>   rank: class, order, family | currency: weight | denominator: prey shares pooled over each group's stomachs, by weight
#>   filters: records not identified at rank left out
#>   ref: Hill 1973; Levins 1968; Hurlbert 1978
#>      rank predator_common metric estimate n_stomachs coverage
#> 11  class    Atlantic cod hill_1    2.859       2539     92.6
#> 46  order    Atlantic cod hill_1    6.801       2539     71.2
#> 81 family    Atlantic cod hill_1   13.480       2539     51.2
```

## Selectivity

Selectivity needs the availability of each prey, measured independently
in the same place and season (a trawl, grab or plankton survey). The
table below is invented, for the example only.

``` r

avail <- data.frame(class = c("Malacostraca", "Teleostei", "Polychaeta", "Bivalvia"),
                    available = c(40, 20, 30, 10))
sel <- dv_selectivity(cod, avail, rank = "class")
sel[sel$metric %in% c("chesson", "jacobs"), c("prey", "metric", "estimate", "diet_matched")]
#> <dv_result> Prey selectivity (Ivlev, Jacobs, Chesson, Strauss)
#>   rank: class | currency: weight | denominator: diet shares by weight and availability, both over the prey of the availability table
#>   ref: Ivlev 1961; Jacobs 1974; Chesson 1978; Strauss 1979
#>            prey  metric estimate diet_matched
#> 5      Bivalvia  jacobs -0.61010        96.82
#> 6  Malacostraca  jacobs  0.01511        96.82
#> 7    Polychaeta  jacobs -0.87290        96.82
#> 8     Teleostei  jacobs  0.64680        96.82
#> 9      Bivalvia chesson  0.06445        96.82
#> 10 Malacostraca chesson  0.25040        96.82
#> 11   Polychaeta chesson  0.02316        96.82
#> 12    Teleostei chesson  0.66200        96.82
```

`diet_matched` is the share of the diet that belongs to prey of the
availability table: the indices say nothing about the rest.

## What each kind of data allows

The quantity of each record is declared once, with
`dv_spec(weight_type = )`, and each metric is computed only where it is
meaningful for it:

| `weight_type` | Shares | %FO, records, IRI, %PSIRI | Richness, accumulation, turnover, Jaccard |
|----|----|----|----|
| `"mass"` (default) | %W | yes | yes |
| `"volume"` | %V | yes (IRI on %V) | yes |
| `"reads"`, `"rra"`, `"proportion"` | pooled reads, mean RRA, proportions | %FO and records; no IRI or %PSIRI | yes |
| `"estimated"` (mixing model) | estimated contributions | no | no |

With reads and proportions, a value of 0 is a taxon not detected: those
rows are removed by
[`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md)
before anything is computed, so they never count as detections.
Contributions estimated by a mixing model are above 0 for every source,
so nothing that rests on presence is computed from them, and their
uncertainty stays in the model’s output.

## References

Bizzarro, J. J., Robinson, H. J., Rinewalt, C. S., & Ebert, D. A.
(2007). Comparative feeding ecology of four sympatric skate species off
central California, USA. *Environmental Biology of Fishes*, 80, 197-220.

Brown, S. C., Bizzarro, J. J., Cailliet, G. M., & Ebert, D. A. (2012).
Breaking with tradition: redefining measures for diet description with a
case study of the Aleutian skate. *Environmental Biology of Fishes*, 95,
3-20.

Chao, A., & Jost, L. (2012). Coverage-based rarefaction and
extrapolation: standardizing samples by completeness rather than size.
*Ecology*, 93, 2533-2547.

Pinkas, L., Oliphant, M. S., & Iverson, I. L. K. (1971). Food habits of
albacore, bluefin tuna and bonito in California waters. California
Department of Fish and Game, *Fish Bulletin* 152.

Wallace, R. K. (1981). An assessment of diet-overlap indexes.
*Transactions of the American Fisheries Society*, 110, 72-76.
