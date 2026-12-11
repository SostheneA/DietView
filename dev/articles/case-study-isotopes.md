# Case study 04 — Stable isotope analysis

Case study 04 · Estimated contributions

Wolf diets from the published MixSIAR example output

[← All scientific case
studies](https://sosthenea.github.io/DietView/dev/articles/stomach-content-case-studies.md)

*Explore model-estimated dietary contributions without refitting the
model*

[All case
studies](https://sosthenea.github.io/DietView/dev/articles/stomach-content-case-studies.md)

[Open the interactive
dashboard](https://sosthenea.github.io/DietView/dev/case-study-dashboards/isotopes.md)

## Source and scope

The [MixSIAR output
tutorial](https://brianstock.github.io/MixSIAR/articles/modify_output.html)
publishes posterior summary statistics for a wolf example. The
underlying example reconstructs data from [Semmens et
al. (2009)](https://doi.org/10.1371/journal.pone.0006187); it is not the
original field dataset. We use the published regional posterior means
and marginal 95% credible limits, not raw isotope values or invented
posterior draws. DietView does not fit or validate mixing models.

## Import and declare source groups

``` r

library(DietView)
d <- data.frame(region=rep(paste("Region",1:3),each=3),
  source=rep(c("Deer","Marine Mammals","Salmon"),3),
  mean=c(.689,.128,.183,.560,.179,.261,.486,.230,.284),
  lower=c(.280,.005,.011,.215,.029,.057,.052,.013,.027),
  upper=c(.928,.392,.584,.841,.431,.603,.875,.649,.845),
  predator="Wolf")
stopifnot(all(abs(tapply(d$mean,d$region,sum)-1)<1e-8))
sp <- dv_spec("predator","region",prey_name="source",weight="mean",
              weight_type="estimated",ranks="source")
p <- dv_prepare(d,sp,taxonomy="columns",verbose=FALSE)
knitr::kable(d)
```

| region   | source         |  mean | lower | upper | predator |
|:---------|:---------------|------:|------:|------:|:---------|
| Region 1 | Deer           | 0.689 | 0.280 | 0.928 | Wolf     |
| Region 1 | Marine Mammals | 0.128 | 0.005 | 0.392 | Wolf     |
| Region 1 | Salmon         | 0.183 | 0.011 | 0.584 | Wolf     |
| Region 2 | Deer           | 0.560 | 0.215 | 0.841 | Wolf     |
| Region 2 | Marine Mammals | 0.179 | 0.029 | 0.431 | Wolf     |
| Region 2 | Salmon         | 0.261 | 0.057 | 0.603 | Wolf     |
| Region 3 | Deer           | 0.486 | 0.052 | 0.875 | Wolf     |
| Region 3 | Marine Mammals | 0.230 | 0.013 | 0.649 | Wolf     |
| Region 3 | Salmon         | 0.284 | 0.027 | 0.845 | Wolf     |

Each region is one modeled composition, not a single sampled wolf.
Source labels are functional groups, not species; the global and
pack-level estimates are deliberately excluded to prevent
double-counting.

## Compare compositions

``` r

f <- dv_foodweb(p,rank="source",by="region")
knitr::kable(f[c("region","taxon","pct_weight")])
```

| region   | taxon          | pct_weight |
|:---------|:---------------|-----------:|
| Region 1 | Deer           |       68.9 |
| Region 1 | Salmon         |       18.3 |
| Region 1 | Marine Mammals |       12.8 |
| Region 2 | Deer           |       56.0 |
| Region 2 | Salmon         |       26.1 |
| Region 2 | Marine Mammals |       17.9 |
| Region 3 | Deer           |       48.6 |
| Region 3 | Salmon         |       28.4 |
| Region 3 | Marine Mammals |       23.0 |

``` r

dv_overlap(p,rank="source",group="region",currency="weight",index="schoener")
```

    ##          Region 1 Region 2 Region 3
    ## Region 1    1.000    0.871    0.797
    ## Region 2    0.871    1.000    0.926
    ## Region 3    0.797    0.926    1.000
    ## attr(,"n_stomachs")
    ## Region 1 Region 2 Region 3 
    ##        1        1        1 
    ## attr(,"coverage")
    ## Region 1 Region 2 Region 3 
    ##      100      100      100 
    ## attr(,"index")
    ## [1] "schoener"
    ## attr(,"rank")
    ## [1] "source"

``` r

dv_diversity(p,rank="source",by="region",currency="weight")
```

    ## <dv_result> Diet diversity and niche breadth
    ##   rank: source | currency: contributions estimated upstream (not observed prey) | denominator: prey shares pooled over each group's stomachs, by contributions estimated upstream (not observed prey)
    ##   filters: records not identified at rank left out
    ##   ref: Hill 1973; Levins 1968; Hurlbert 1978
    ##    predator   region     metric estimate n_stomachs coverage
    ## 1      Wolf Region 1    shannon   0.8306          1      100
    ## 2      Wolf Region 1    simpson   0.4754          1      100
    ## 3      Wolf Region 1     hill_1   2.2950          1      100
    ## 4      Wolf Region 1     hill_2   1.9060          1      100
    ## 5      Wolf Region 1     pielou   0.7560          1      100
    ## 6      Wolf Region 1 levins_std   0.4531          1      100
    ## 7      Wolf Region 2    shannon   0.9832          1      100
    ## 8      Wolf Region 2    simpson   0.5862          1      100
    ## 9      Wolf Region 2     hill_1   2.6730          1      100
    ## 10     Wolf Region 2     hill_2   2.4170          1      100
    ## 11     Wolf Region 2     pielou   0.8950          1      100
    ## 12     Wolf Region 2 levins_std   0.7084          1      100
    ## 13     Wolf Region 3    shannon   1.0460          1      100
    ## 14     Wolf Region 3    simpson   0.6302          1      100
    ## 15     Wolf Region 3     hill_1   2.8470          1      100
    ## 16     Wolf Region 3     hill_2   2.7050          1      100
    ## 17     Wolf Region 3     pielou   0.9523          1      100
    ## 18     Wolf Region 3 levins_std   0.8523          1      100

``` r

ix <- seq_len(nrow(d))
plot(ix,100*d$mean,ylim=c(0,100),xaxt="n",xlab="",ylab="Estimated contribution (%)")
axis(1,ix,paste(d$region,d$source,sep=": "),las=2,cex.axis=.55)
arrows(ix,100*d$lower,ix,100*d$upper,angle=90,code=3,length=.04)
```

![Regional posterior mean contributions and marginal credible
intervals.](case-study-isotopes_files/figure-html/intervals-1.png)

The intervals are the source model’s marginal credible intervals. They
are not independent, and DietView does not propagate them through
diversity or overlap. The plotted means describe estimated contributions
(deer dominates the three regional mean compositions); the intervals
overlap substantially. Do not use these means alone to claim significant
regional differences.

## Independent check

``` r

key <- paste(d$region,d$source)
err <- max(abs(f$pct_weight-100*d$mean[match(paste(f$region,f$taxon),key)]))
stopifnot(err<1e-8,all(is.na(f$pct_fo)))
err
```

    ## [1] 0

Posterior draws would be necessary to quantify uncertainty of derived
metrics. Regional averaging should be weighted only if valid regional
sample weights are available; no pooled global estimate is calculated
here.
