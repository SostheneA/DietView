# Case study 01B — Quantitative analysis of ICES stomach data

[Case study
overview](https://sosthenea.github.io/DietView/dev/articles/stomach-content-analysis.md)
· [SGSL visual
workflow](https://sosthenea.github.io/DietView/dev/articles/cadi-explorer.md)

## Question and data

How do recorded diets differ among four well-sampled predators, and how
does the observed network change between sampled years? We use the
bundled ICES extract, not the complete ICES database. See
[`?ices_diet`](https://sosthenea.github.io/DietView/dev/reference/ices_diet.md)
for provenance and the [extended
walkthrough](https://sosthenea.github.io/DietView/dev/articles/case-study-ices.md)
for detailed cleaning choices.

``` r

library(DietView)
predators <- c("Atlantic mackerel", "Atlantic cod", "European plaice", "Whiting")
d <- ices_diet
phylum <- ices_lineage$phylum[match(d$prey_aphia_id, ices_lineage$prey_aphia_id)]
d <- d[d$predator_common %in% predators & !d$item_type %in% "non_food" &
       !phylum %in% "Nematoda", ]
spec <- dv_spec(predator="predator_common", stomach="stomach_id",
                prey_id="prey_aphia_id", prey_name="prey_name",
                weight="prey_weight_g", count="prey_count",
                covariates=c("year","region","quarter"))
prep <- dv_prepare(d, spec, taxonomy="table", lineage=ices_lineage, verbose=FALSE)
dv_summary(prep, rank="family")
```

    ##     predator_common n_stomachs n_records n_taxa records_per_stomach
    ## 1 Atlantic mackerel       1048      1593      3                1.52
    ## 2      Atlantic cod        991      2304     67                2.32
    ## 3           Whiting        892      1605     39                1.80
    ## 4   European plaice        729      1890     37                2.59
    ##   total_weight weight_coverage count_coverage
    ## 1     2064.350            99.9           24.8
    ## 2    10226.583            95.9           80.0
    ## 3     2028.399            89.3           76.2
    ## 4     1020.806            89.6           37.9

## Composition

Occurrence counts distinct stomachs containing a taxon; mass and
numerical shares describe the retained identified material. Compare
coverage before interpreting a low percentage as biological evidence of
absence.

``` r

c <- dv_composition(prep, rank="family", include_na=FALSE)
```

    ## Warning: 203 identified record(s) have no count: the count shares are shares of
    ## the measured records, and 6 prey never measured in a group get NA; 14
    ## identified record(s) have no weight: the weight shares are shares of the
    ## measured records.

``` r

head(c[c$metric %in% c("pct_fo","pct_weight","pct_number"), ])
```

    ## <dv_result> Diet composition (%FO, %N, %W, IRI, %PSIRI)
    ##   rank: family | currency: all | denominator: %FO: stomachs with food in each group; other shares: prey identified at rank
    ##   filters: records not identified at rank left out of the shares; count missing on 203 of 2506 identified records (8.1%): shares are of the measured records; 6 group x prey never measured are NA; weight missing on 14 of 2506 identified records (0.6%): shares are of the measured records
    ##   ref: Pinkas et al. 1971; Brown et al. 2012
    ##    predator_common         prey metric estimate n_stomachs n_with_prey coverage
    ## 68    Atlantic cod  Crangonidae pct_fo   16.250        991         161     60.6
    ## 69    Atlantic cod     Gobiidae pct_fo   12.920        991         128     60.6
    ## 70    Atlantic cod      Gadidae pct_fo    9.990        991          99     60.6
    ## 71    Atlantic cod    Paguridae pct_fo    8.375        991          83     60.6
    ## 72    Atlantic cod Aphroditidae pct_fo    6.761        991          67     60.6
    ## 73    Atlantic cod   Polybiidae pct_fo    6.357        991          63     60.6

``` r

fw <- dv_foodweb(prep, rank="family", include_na=FALSE, format="matrix", currency="weight")
top <- head(order(colSums(fw, na.rm=TRUE), decreasing=TRUE), 8)
barplot(t(fw[, top, drop=FALSE]), beside=FALSE, las=2,
        ylab="Measured mass share (%)", legend.text=colnames(fw)[top],
        args.legend=list(x="topright", cex=.65))
```

![Stacked measured mass percentages of eight prey families for four
predators.](stomach-content-ices_files/figure-html/composition-1.png)

The plot displays only the eight leading categories; omitted categories
are not renormalized. Each entire identified diet totals 100% when mass
is available.

## Diversity and sampling adequacy

``` r

dv_diversity(prep, rank="family", currency="weight")
```

    ## <dv_result> Diet diversity and niche breadth
    ##   rank: family | currency: weight | denominator: prey shares pooled over each group's stomachs, by weight
    ##   filters: records not identified at rank left out
    ##   ref: Hill 1973; Levins 1968; Hurlbert 1978
    ##      predator_common     metric estimate n_stomachs coverage
    ## 1       Atlantic cod   richness 67.00000        991     60.6
    ## 2       Atlantic cod    shannon  1.97300        991     60.6
    ## 3       Atlantic cod    simpson  0.70070        991     60.6
    ## 4       Atlantic cod     hill_1  7.19300        991     60.6
    ## 5       Atlantic cod     hill_2  3.34100        991     60.6
    ## 6       Atlantic cod     pielou  0.46930        991     60.6
    ## 7       Atlantic cod levins_std  0.03546        991     60.6
    ## 8  Atlantic mackerel   richness  3.00000       1048     21.8
    ## 9  Atlantic mackerel    shannon  0.48750       1048     21.8
    ## 10 Atlantic mackerel    simpson  0.25230       1048     21.8
    ## 11 Atlantic mackerel     hill_1  1.62800       1048     21.8
    ## 12 Atlantic mackerel     hill_2  1.33700       1048     21.8
    ## 13 Atlantic mackerel     pielou  0.44380       1048     21.8
    ## 14 Atlantic mackerel levins_std  0.16870       1048     21.8
    ## 15   European plaice   richness 37.00000        729     14.3
    ## 16   European plaice    shannon  2.62000        729     14.3
    ## 17   European plaice    simpson  0.87770        729     14.3
    ## 18   European plaice     hill_1 13.73000        729     14.3
    ## 19   European plaice     hill_2  8.17600        729     14.3
    ## 20   European plaice     pielou  0.72550        729     14.3
    ## 21   European plaice levins_std  0.19930        729     14.3
    ## 22           Whiting   richness 39.00000        892     30.7
    ## 23           Whiting    shannon  1.77900        892     30.7
    ## 24           Whiting    simpson  0.72800        892     30.7
    ## 25           Whiting     hill_1  5.92200        892     30.7
    ## 26           Whiting     hill_2  3.67600        892     30.7
    ## 27           Whiting     pielou  0.48550        892     30.7
    ## 28           Whiting levins_std  0.07043        892     30.7

``` r

dv_accumulation(prep, rank="family")
```

    ## <dv_result> Prey accumulation and sample adequacy
    ##   rank: family | currency: incidence | denominator: stomachs with food in each group
    ##   filters: records not identified at rank left out
    ##   ref: Chao 1987; Colwell et al. 2004; Chao & Jost 2012; Bizzarro et al. 2007
    ##      predator_common       metric  estimate n_stomachs coverage
    ## 1       Atlantic cod       n_taxa  67.00000        991     60.6
    ## 2       Atlantic cod        chao2  81.71000        991     60.6
    ## 3       Atlantic cod completeness  81.99000        991     60.6
    ## 4       Atlantic cod     coverage  98.19000        991     60.6
    ## 5       Atlantic cod    slope_end   0.01816        991     60.6
    ## 6       Atlantic cod   singletons  18.00000        991     60.6
    ## 7       Atlantic cod   doubletons  11.00000        991     60.6
    ## 8  Atlantic mackerel       n_taxa   3.00000       1048     21.8
    ## 9  Atlantic mackerel        chao2   3.00000       1048     21.8
    ## 10 Atlantic mackerel completeness 100.00000       1048     21.8
    ## 11 Atlantic mackerel     coverage 100.00000       1048     21.8
    ## 12 Atlantic mackerel    slope_end   0.00000       1048     21.8
    ## 13 Atlantic mackerel   singletons   0.00000       1048     21.8
    ## 14 Atlantic mackerel   doubletons   0.00000       1048     21.8
    ## 15   European plaice       n_taxa  37.00000        729     14.3
    ## 16   European plaice        chao2  56.57000        729     14.3
    ## 17   European plaice completeness  65.40000        729     14.3
    ## 18   European plaice     coverage  94.68000        729     14.3
    ## 19   European plaice    slope_end   0.01920        729     14.3
    ## 20   European plaice   singletons  14.00000        729     14.3
    ## 21   European plaice   doubletons   5.00000        729     14.3
    ## 22           Whiting       n_taxa  39.00000        892     30.7
    ## 23           Whiting        chao2  53.38000        892     30.7
    ## 24           Whiting completeness  73.06000        892     30.7
    ## 25           Whiting     coverage  97.21000        892     30.7
    ## 26           Whiting    slope_end   0.01345        892     30.7
    ## 27           Whiting   singletons  12.00000        892     30.7
    ## 28           Whiting   doubletons   5.00000        892     30.7

The family-level mass distributions are most concentrated for mackerel
in this extract. A substantial fraction of records is unidentified at
family rank, especially for plaice and mackerel, so differences in
apparent diversity must not be interpreted as differences in true niche
breadth without considering identification coverage.

Diversity describes the measured diet, not absolute prey richness.
Accumulation describes sampling adequacy at the selected rank, not proof
that all prey have been detected.

## Overlap and observed networks

``` r

dv_overlap(prep, rank="family", currency="weight", index="schoener")
```

    ##                   Atlantic cod Atlantic mackerel European plaice   Whiting
    ## Atlantic cod         1.0000000        0.11446776      0.11460048 0.5571634
    ## Atlantic mackerel    0.1144678        1.00000000      0.07725044 0.1952709
    ## European plaice      0.1146005        0.07725044      1.00000000 0.1109366
    ## Whiting              0.5571634        0.19527086      0.11093657 1.0000000
    ## attr(,"n_stomachs")
    ##      Atlantic cod Atlantic mackerel   European plaice           Whiting 
    ##               991              1048               729               892 
    ## attr(,"coverage")
    ##      Atlantic cod Atlantic mackerel   European plaice           Whiting 
    ##         87.262500         40.148231          7.112811         60.946818 
    ## attr(,"index")
    ## [1] "schoener"
    ## attr(,"rank")
    ## [1] "family"

``` r

dv_network_metrics(prep, rank="family", currency="weight", min_stomachs=20)
```

    ## <dv_result> Structure of the predator-prey network
    ##   rank: family | currency: weight | denominator: links = predator x prey at rank with %FO > 0; weights: weight (diet)
    ##   filters: records not identified at rank left out; predators with >= 20 stomachs per level
    ##   ref: Bersier et al. 2002; Dormann et al. 2009
    ##            metric estimate n_stomachs
    ## 1     n_predators   4.0000       3660
    ## 2          n_prey  95.0000       3660
    ## 3         n_links 146.0000       3660
    ## 4     connectance   0.3842       3660
    ## 5    link_density   1.4750       3660
    ## 6      generality  36.5000       3660
    ## 7   vulnerability   1.5370       3660
    ## 8    generality_w   7.1180       3660
    ## 9 vulnerability_w   1.8250       3660

Network edges represent observed diet links, not energy flows. Weight
normalization and the minimum sample threshold affect the result.

## Change across years

``` r

dv_summary(prep, by="year", rank="family")
```

    ##     predator_common year n_stomachs n_records n_taxa records_per_stomach
    ## 1 Atlantic mackerel 2022       1048      1593      3                1.52
    ## 2   European plaice 2024        729      1890     37                2.59
    ## 3           Whiting 2022        625      1154     35                1.85
    ## 4      Atlantic cod 2023        522      1161     52                2.22
    ## 5           Whiting 2023        254       434     15                1.71
    ## 6      Atlantic cod 2024        242       544     35                2.25
    ## 7      Atlantic cod 2022        223       586     30                2.63
    ## 8           Whiting 2020         13        17      0                1.31
    ## 9      Atlantic cod 2021          4        13      4                3.25
    ##   total_weight weight_coverage count_coverage
    ## 1    2064.3500            99.9           24.8
    ## 2    1020.8060            89.6           37.9
    ## 3    1388.1514            93.2           77.6
    ## 4    8507.1828            95.8           82.9
    ## 5     630.6572            78.6           71.4
    ## 6     835.8600            96.9           66.5
    ## 7     866.1900            95.2           86.5
    ## 8       9.5900           100.0          100.0
    ## 9      17.3500            92.3           92.3

``` r

dv_turnover(prep, by="year", rank="family", min_stomachs=20)
```

    ## <dv_result> Turnover of predator-prey links (beta diversity of interactions)
    ##   rank: family | currency: presence | denominator: links = predator x prey at rank with %FO > 0
    ##   filters: records not identified at rank left out; predators with >= 20 stomachs per level
    ##   ref: Poisot et al. 2012; partition of Fruend 2021
    ##    level_a level_b        metric estimate n_stomachs_a n_stomachs_b
    ## 1     2022    2023        beta_s  0.36360         1896          776
    ## 2     2022    2023       beta_wn  0.55560         1896          776
    ## 3     2022    2023       beta_os  0.22960         1896          776
    ## 4     2022    2023       beta_st  0.32590         1896          776
    ## 5     2022    2023     n_links_a 68.00000         1896          776
    ## 6     2022    2023     n_links_b 67.00000         1896          776
    ## 7     2022    2023  links_shared 30.00000         1896          776
    ## 8     2022    2023    links_lost 38.00000         1896          776
    ## 9     2022    2023  links_gained 37.00000         1896          776
    ## 10    2022    2023 links_rewired 31.00000         1896          776
    ## 11    2023    2024        beta_s  0.42150          776          971
    ## 12    2023    2024       beta_wn  0.61150          776          971
    ## 13    2023    2024       beta_os  0.04317          776          971
    ## 14    2023    2024       beta_st  0.56830          776          971
    ## 15    2023    2024     n_links_a 67.00000          776          971
    ## 16    2023    2024     n_links_b 72.00000          776          971
    ## 17    2023    2024  links_shared 27.00000          776          971
    ## 18    2023    2024    links_lost 40.00000          776          971
    ## 19    2023    2024  links_gained 45.00000          776          971
    ## 20    2023    2024 links_rewired  6.00000          776          971

In this extract the four predators are not surveyed in the same years.
For example, mackerel occurs in 2022 and plaice in 2024. Therefore the
network comparison blends changes in sampled predator membership with
changes in observed links; it is not an estimate of ecosystem-wide
change. Use a common predator set and comparable strata for a biological
comparison.

Link turnover is descriptive: detection and sampling effort can
contribute to apparent changes. No causal inference or time-series model
is fitted.

## Reproducibility

The [independent
benchmark](https://sosthenea.github.io/DietView/dev/articles/stomach-content-validation.md)
checks numerical agreement for selected indicators. For visual
exploration, see the [SGSL
workflow](https://sosthenea.github.io/DietView/dev/articles/cadi-explorer.md).
Consult the extended ICES walkthrough for details on taxonomy,
covariates, size, digestion and dashboard exports.
