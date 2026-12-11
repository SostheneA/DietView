# Case study 05 — Fatty acid analysis

Case study 05 · Estimated contributions

Balanced repeatability example from QFASA

[← All scientific case
studies](https://sosthenea.github.io/DietView/dev/articles/stomach-content-case-studies.md)

*Exploring QFASA-estimated dietary contributions*

[All case
studies](https://sosthenea.github.io/DietView/dev/articles/stomach-content-case-studies.md)

[Open the interactive
dashboard](https://sosthenea.github.io/DietView/dev/case-study-dashboards/fatty-acids.md)

## Source and scope

[QFASA](https://cran.r-project.org/package=QFASA) version 1.2.1 provides
`bal.diet.data`, an example balanced repeatability dataset with 50
predator IDs measured twice and 11 source categories. The supplied CSV
is a direct export of that example object; it is not claimed to
represent a specified field survey. It validates interoperability with
fitted contributions rather than fatty-acid calibration or the accuracy
of a mixing model.

## Wide input to long compositions

``` r

library(DietView)
w <- read.csv(system.file("extdata","case-studies","qfasa-balanced.csv",package="DietView"))
w$unit <- paste(w$Seal.ID,w$Year,sep="_")
src <- setdiff(names(w),c("Seal.ID","Year","unit"))
stopifnot(all(abs(rowSums(w[src])-1)<.001))
d <- dv_wide_to_long(w,taxa_in="columns",id_cols=c("unit","Seal.ID","Year"),
                    sample="unit",value="p",taxon="source",drop_zero=FALSE)
d$predator <- "Seal (example)"
# Sources can include size classes; do not pretend they are species.
sp <- dv_spec("predator","unit",prey_name="source",weight="p",
              ranks="source",weight_type="estimated",covariates="Year")
p <- dv_prepare(d,sp,taxonomy="columns",verbose=FALSE)
dv_summary(p,by="Year")
```

    ##         predator Year n_stomachs n_records n_taxa records_per_stomach n_sources
    ## 1 Seal (example)    1         50        NA     NA                  NA        11
    ## 2 Seal (example)    2         50        NA     NA                  NA        11
    ##   total_weight weight_coverage
    ## 1           50             100
    ## 2           50             100

## Describe estimated contributions

``` r

f <- dv_foodweb(p,rank="source",by="Year")
head(f[c("Year","taxon","pct_weight")])
```

    ##   Year       taxon pct_weight
    ## 1    1    eulachon 33.9428866
    ## 2    1 surfsmelt_s 33.6954222
    ## 3    1    pilchard 25.0195808
    ## 4    1     capelin  4.2431735
    ## 5    1     pollock  2.5121282
    ## 6    1       squid  0.5671092

``` r

dv_diversity(p,rank="source",currency="weight",by="Year")
```

    ## <dv_result> Diet diversity and niche breadth
    ##   rank: source | currency: contributions estimated upstream (not observed prey) | denominator: prey shares pooled over each group's stomachs, by contributions estimated upstream (not observed prey)
    ##   filters: records not identified at rank left out
    ##   ref: Hill 1973; Levins 1968; Hurlbert 1978
    ##          predator Year     metric estimate n_stomachs coverage
    ## 1  Seal (example)    1    shannon   1.3380         50      100
    ## 2  Seal (example)    1    simpson   0.7062         50      100
    ## 3  Seal (example)    1     hill_1   3.8100         50      100
    ## 4  Seal (example)    1     hill_2   3.4040         50      100
    ## 5  Seal (example)    1     pielou   0.5579         50      100
    ## 6  Seal (example)    1 levins_std   0.2404         50      100
    ## 7  Seal (example)    2    shannon   2.1440         50      100
    ## 8  Seal (example)    2    simpson   0.8613         50      100
    ## 9  Seal (example)    2     hill_1   8.5310         50      100
    ## 10 Seal (example)    2     hill_2   7.2120         50      100
    ## 11 Seal (example)    2     pielou   0.8940         50      100
    ## 12 Seal (example)    2 levins_std   0.6212         50      100

``` r

dv_overlap(p,rank="source",group="Year",currency="weight",index="schoener")
```

    ##           1         2
    ## 1 1.0000000 0.6460167
    ## 2 0.6460167 1.0000000
    ## attr(,"n_stomachs")
    ##  1  2 
    ## 50 50 
    ## attr(,"coverage")
    ##   1   2 
    ## 100 100 
    ## attr(,"index")
    ## [1] "schoener"
    ## attr(,"rank")
    ## [1] "source"

``` r

mplot <- xtabs(pct_weight ~ Year + taxon,f)
barplot(t(mplot),legend.text=colnames(mplot),ylab="Estimated contribution (%)",
        args.legend=list(x="topright",cex=.6))
```

![Stacked estimated source contributions by year in the QFASA
example.](case-study-fatty-acids_files/figure-html/results-1.png)

An interactive alternative is
`dv_sunburst(dv_tree(p), mode = "weight")`.

The same predator IDs occur in both years. Pooled compositions are
descriptive; this is not a paired longitudinal model or inference about
population change. No occurrence or richness of observed prey is
inferred from positive estimates.

## Independent numerical validation

``` r

expected <- aggregate(w[src],list(Year=w$Year),mean)
m <- as.matrix(expected[src])
m <- sweep(m,1,rowSums(m),"/")*100
i <- cbind(match(f$Year,expected$Year),match(f$taxon,src))
err <- max(abs(f$pct_weight-m[i]))
stopifnot(err<1e-8,all(is.na(f$pct_fo)))
err
```

    ## [1] 7.105427e-15

The expected result is a mean source contribution by year, with rounding
normalization matching the supplied compositions. QFASA uncertainty is
not available in this example. Actual applications should report
calibration, source library, model diagnostics and model-derived
uncertainty separately.
