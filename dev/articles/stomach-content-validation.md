# Case study 01 — Independent numerical validation

[Case study
overview](https://sosthenea.github.io/DietView/dev/articles/stomach-content-analysis.md)

## Scope

This benchmark validates selected numerical indicators against base R
calculations, on real ICES records. It is not an independent biological
validation of sampling or taxonomic assignments. We select records with
complete family labels, positive measured mass and unique family
ancestry to isolate the arithmetic rather than taxonomic harmonization.

``` r

library(DietView)
d <- ices_diet
lin <- ices_lineage
i <- match(d$prey_aphia_id, lin$prey_aphia_id)
d$family <- as.character(lin$family[i])
d <- d[d$predator_common %in% c("Atlantic cod","Whiting") &
       !d$item_type %in% "non_food" & !lin$phylum[i] %in% "Nematoda" &
       !is.na(d$family) & is.finite(d$prey_weight_g) & d$prey_weight_g > 0, ]
sp <- dv_spec("predator_common","stomach_id",prey_name="family",
              weight="prey_weight_g",ranks="family")
p <- dv_prepare(d,sp,taxonomy="columns",verbose=FALSE)
f <- dv_foodweb(p,rank="family",include_na=FALSE)
w <- xtabs(prey_weight_g ~ predator_common + family,d)
q <- sweep(w,1,rowSums(w),"/")
inc <- unique(d[c("predator_common","stomach_id","family")])
occ <- xtabs(~predator_common+family,inc)
n <- table(unique(d[c("predator_common","stomach_id")])$predator_common)
fo <- 100*sweep(occ,1,as.numeric(n[rownames(occ)]),"/")
idx <- cbind(match(f$predator_common,rownames(q)),match(f$taxon,colnames(q)))
ref <- c(weight=max(abs(f$pct_weight-100*q[idx])),
         occurrence=max(abs(f$pct_fo-fo[idx])))
o <- dv_overlap(p,rank="family",currency="weight",index="schoener")
ref <- c(ref,Schoener=abs(o[rownames(q)[1],rownames(q)[2]]-
                          (1-sum(abs(q[1,]-q[2,]))/2)))
div <- dv_diversity(p,rank="family",currency="weight")
H <- apply(q,1,function(x) -sum(x[x>0]*log(x[x>0])))
D <- rowSums(q^2)
for (metric in c("shannon","simpson","hill_1","hill_2")) {
  expected <- switch(metric,shannon=H,simpson=1-D,hill_1=exp(H),hill_2=1/D)
  r <- div[div$metric==metric,]
  ref[metric] <- max(abs(r$estimate-expected[r$predator_common]))
}
pi <- dv_overlap(p,rank="family",currency="weight",index="pianka")
ref["Pianka"] <- abs(pi[rownames(q)[1],rownames(q)[2]]-
  sum(q[1,]*q[2,])/sqrt(sum(q[1,]^2)*sum(q[2,]^2)))
net <- dv_network_metrics(p,rank="family",currency="weight")
ref["connectance"] <- abs(net$estimate[net$metric=="connectance"]-
  sum(occ>0)/(nrow(occ)*ncol(occ)))
result <- data.frame(metric=names(ref),max_absolute_error=as.numeric(ref),
                     tolerance=1e-8,pass=as.numeric(ref)<1e-8)
knitr::kable(result,digits=12)
```

| metric      | max_absolute_error | tolerance | pass |
|:------------|-------------------:|----------:|:-----|
| weight      |                  0 |     1e-08 | TRUE |
| occurrence  |                  0 |     1e-08 | TRUE |
| Schoener    |                  0 |     1e-08 | TRUE |
| shannon     |                  0 |     1e-08 | TRUE |
| simpson     |                  0 |     1e-08 | TRUE |
| hill_1      |                  0 |     1e-08 | TRUE |
| hill_2      |                  0 |     1e-08 | TRUE |
| Pianka      |                  0 |     1e-08 | TRUE |
| connectance |                  0 |     1e-08 | TRUE |

``` r

stopifnot(all(result$pass))
```

The tolerance is absolute (percentage points for shares and unitless for
Schoener, Pianka and other unitless indicators). Agreement establishes
numerical consistency for these inputs and definitions only. Other
currencies, bootstrap coverage, network partitions and taxonomic
sensitivity require separate benchmarks.
