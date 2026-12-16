# Case study 02: morphological prey remains

Case study 02 · Direct observations

Published Salish Sea seal scat identifications

[← All scientific case
studies](https://sosthenea.github.io/DietView/dev/articles/stomach-content-case-studies.md)

*What prey remains tell us about harbour seal diets*

[All case
studies](https://sosthenea.github.io/DietView/dev/articles/stomach-content-case-studies.md)

[Open the interactive
dashboard](https://sosthenea.github.io/DietView/dev/case-study-dashboards/hardparts.md).
The wedges show the share of deduplicated reported detections; the
frequency of scats containing each category is calculated separately
below.

## Scientific question and source

Which reported prey categories are detected in harbour seal scats from
the Salish Sea? Thomas et al. (2022), [Scientific
Data](https://doi.org/10.1038/s41597-022-01152-5), released the original
[hard-parts table](https://doi.org/10.6084/m9.figshare.16606634.v1)
under CC0. The package includes a frozen copy. See
`extdata/case-studies/SOURCES.txt` for checksums with Windows and Unix
line endings. Rows are reported identifications, not necessarily
individual prey or individual bones. Scat ID is the sampling unit.

## Prepare the observations

``` r

library(DietView)
path <- system.file("extdata","case-studies","Harbour_Seal_Hardparts_Diet_Data.csv",package="DietView")
raw <- read.csv(path,check.names=FALSE,fileEncoding="UTF-8-BOM")
names(raw)
```

    ## [1] "Sample ID"             "Prey species"          "Salmon classification"
    ## [4] "Sample comments"       "Analyst"

``` r

d <- data.frame(predator="Harbour seal", sample=trimws(raw[["Sample ID"]]),
                category=trimws(raw[["Prey species"]]))
d <- d[!is.na(d$sample) & nzchar(d$sample),]
n_all <- length(unique(d$sample))
d$category[is.na(d$category) | !nzchar(d$category)] <- NA_character_
# Keep original reported labels: no invented species assignment.
# Collapse repeated reports into one detection per scat and reported label.
d <- unique(d)
spec <- dv_spec("predator","sample",prey_name="category",ranks="category",
                unit_label="scat")
prep <- dv_prepare(d,spec,taxonomy="columns",verbose=FALSE)
c(raw_rows=nrow(raw),scats=n_all,detections=nrow(d))
```

    ##   raw_rows      scats detections 
    ##      12619       4235       9275

``` r

dv_summary(prep)
```

    ##       predator n_stomachs n_records n_taxa records_per_stomach
    ## 1 Harbour seal       4235      9275    191                2.19

The custom rank is a reported category, not a uniform taxonomic rank.
Labels such as unidentified families are not equivalent to species. Do
not infer species richness or merge labels without a reviewed crosswalk.

## Frequency of detection

``` r

f <- dv_foodweb(prep,rank="category",include_na=FALSE)
top <- head(f[order(-f$pct_fo),c("taxon","n_stomachs","pct_fo")],10)
knitr::kable(top)
```

| taxon                   | n_stomachs |    pct_fo |
|:------------------------|-----------:|----------:|
| Merluccius productus    |       1459 | 34.451003 |
| Clupea pallasi          |        666 | 15.726092 |
| Porichthys notatus      |        539 | 12.727273 |
| Clupea pallasii         |        485 | 11.452184 |
| Cymatogaster aggregata  |        419 |  9.893743 |
| Citharichthys stigmaeus |        396 |  9.350649 |
| Oncorhynchus sp.        |        348 |  8.217237 |
| Oncorhynchus spp.       |        336 |  7.933884 |
| Engraulis mordax        |        317 |  7.485242 |
| Leptocottus armatus     |        264 |  6.233766 |

``` r

barplot(rev(top$pct_fo),names.arg=rev(top$taxon),horiz=TRUE,las=1,
        xlab="Scats with reported category (%)",cex.names=.55)
```

![Horizontal bars of the ten most frequently reported prey categories in
seal scats.](case-study-hardparts-real_files/figure-html/fo-1.png)

Denominator: all represented scats with an ID, including those with no
resolved label. The table is not a full sampling frame of all collected
scats. A detection is not estimated mass or minimum number of
individuals.

## Independent check

``` r

ref <- 100*table(d$category)/n_all
err <- max(abs(f$pct_fo-as.numeric(ref[f$taxon])))
stopifnot(is.finite(err),err<1e-8)
err
```

    ## [1] 0

The independent count agrees with DietView. This checks occurrence of
reported labels, not accuracy of original identifications. Analyst
differences and differential preservation remain limitations. Compare
the complementary [DNA
study](https://sosthenea.github.io/DietView/dev/articles/case-study-dna-seals.md);
do not pool the two currencies.
