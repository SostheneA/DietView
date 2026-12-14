# Identification depth and digestion

Digestion can make prey harder to identify, but the effect depends on
the type of prey and the structures that survive. Soft-bodied organisms
may lose diagnostic features sooner than prey with otoliths or hard
external parts. The identifiable fraction of a stomach sample can
therefore differ from its original composition. Following the concern
raised by Buckland et al. (2017),
[`dv_digestion_diagnostic()`](https://sosthenea.github.io/DietView/dev/reference/dv_digestion_diagnostic.md)
summarizes taxonomic resolution by recorded digestion stage.

The data are the stomach contents of the September bottom-trawl survey
of the southern Gulf of St. Lawrence (Fisheries and Oceans Canada; see
[`?sgsl_diet`](https://sosthenea.github.io/DietView/dev/reference/sgsl_diet.md)),
prepared as in the getting-started vignette.

``` r

library(DietView)

# drop plants, algae and foraminifera (incidental) and nematodes (mostly parasites)
phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]

spec <- dv_spec(
  predator       = "predator_common",
  predator_latin = "predator_latin",
  stomach        = "stomach_id",
  prey_id        = "prey_aphia_id",
  prey_name      = "prey_name",
  weight         = "prey_weight_g",
  count          = "prey_count",
  digestion      = "digestion_label",
  covariates     = c("period", "size_class", "area")
)
prep <- dv_prepare(dat, spec, taxonomy = "table", lineage = sgsl_lineage,
                   verbose = FALSE)
```

## The digestion scale

Each prey record was given one of four digestion levels at the
laboratory: 1 undigested (freshly eaten), 2 slight, 3 intermediate and 4
advanced. Read them as an ordered scale from fresh to digested. A few
records have no level; they are kept as “not recorded”.

## What the diagnostic computes

For every record, DietView finds the deepest rank with a name: its
*finest resolved rank*. Records with no name at any rank are
“Unresolved”. Within each digestion level it then reports the share of
records, and of weight, at each finest rank.

``` r

diag <- dv_digestion_diagnostic(prep)
head(diag[, c("digestion", "finest_rank", "n_records", "p_records", "p_weight")], 7)
#>      digestion finest_rank n_records  p_records   p_weight
#> 1 1 undigested      Phylum        71  2.0159001  0.6866479
#> 2 1 undigested       Class       967 27.4559909  7.2370101
#> 3 1 undigested       Order       402 11.4139693  5.4356511
#> 4 1 undigested      Family       681 19.3356048  4.6338739
#> 5 1 undigested       Genus       324  9.1993186 12.5224345
#> 6 1 undigested     Species      1047 29.7274276 68.7887820
#> 7 1 undigested  Unresolved        30  0.8517888  0.6956005
```

Side by side, the record shares are easier to read:

``` r

round(xtabs(p_records ~ finest_rank + digestion, data = diag), 1)
#>             digestion
#> finest_rank  1 undigested 2 slight 3 intermediate 4 advanced not recorded
#>   Kingdom             0.0      0.0            0.0        0.0          0.0
#>   Phylum              2.0      1.5            3.0       41.6          8.4
#>   Class              27.5     19.0           30.7       28.1         51.1
#>   Order              11.4     20.3           22.8       21.7         14.9
#>   Family             19.3     29.4           25.1        6.0         11.8
#>   Genus               9.2      9.6            4.8        0.7          5.3
#>   Species            29.7     19.9           13.6        1.8          7.4
#>   Unresolved          0.9      0.3            0.0        0.0          1.2
n_stage <- tapply(diag$n_records, diag$digestion, sum)
n_stage
#>   1 undigested       2 slight 3 intermediate     4 advanced   not recorded 
#>           3522          15871          14166           6562            417
```

Percentages are computed within each level, so each level adds up to
100% whatever its sample size. Always read them next to `n_records`:
here the columns hold 3,522, 15,871, 14,166, 6,562, 417 records
respectively.

The share named to genus or species falls steadily with digestion: from
38.9% of the undigested records to 29.5% at level 2, 18.4% at level 3
and 2.5% at level 4. At the advanced level, 41.6% of the records are
named only to a phylum, against 1.5% at level 2: what is left of a
well-digested prey is often just “Crustacea” or “Polychaeta”.

Weight tells the same story from another side. Undigested records named
to species carry 68.8% of the undigested weight, but at level 4 the
species share of the weight is 14.6%. The heavy, identifiable prey
(fish, large decapods) are mostly the fresh ones.

The “not recorded” column is small (417 records) but not random: 51.1%
of it is named only to a class, more than at any recorded level.

## Drawing it

``` r

w_plot <- w[rowSums(w) > 0, ]            # no record stops at kingdom
cols <- c(grDevices::hcl.colors(nrow(w_plot) - 1, "Blues 3", rev = TRUE), "grey85")
barplot(w_plot, col = cols, xlim = c(0, 7.8), legend.text = TRUE,
        args.legend = list(x = "right", cex = 0.75, bty = "n"),
        names.arg = sub(" ", "\n", colnames(w_plot)),
        xlab = "Digestion level", ylab = "% of records", cex.names = 0.75)
```

![Stacked bars, one per digestion level: the share of records whose
finest identification is each rank, from kingdom to species, and the
records whose digestion was not
recorded.](digestion_files/figure-html/plot-1.png)

## Predator by predator

Pooled profiles mix predators that eat different prey. `by =` takes any
column of the prepared data, including the predator:

``` r

top <- c("Atlantic cod", "American plaice", "Thorny skate", "Capelin")
by_pred <- dv_digestion_diagnostic(prep, by = "predator_common")
by_pred <- by_pred[by_pred$predator_common %in% top, ]
fine <- by_pred[by_pred$finest_rank %in% c("Genus", "Species"), ]
round(xtabs(p_records ~ predator_common + digestion, data = fine), 1)   # % named to genus or species
#>                  digestion
#> predator_common   1 undigested 2 slight 3 intermediate 4 advanced not recorded
#>   American plaice         34.0     20.7           16.8        3.0          7.7
#>   Atlantic cod            60.6     42.5           24.4        3.7         18.7
#>   Capelin                  4.5     30.2            7.5        6.6          0.0
#>   Thorny skate            19.1     26.1           20.5        1.4          7.9
xtabs(n_records ~ predator_common + digestion, data = by_pred)          # records per cell
#>                  digestion
#> predator_common   1 undigested 2 slight 3 intermediate 4 advanced not recorded
#>   American plaice          306     1301            847        201           26
#>   Atlantic cod            1037     3769           4212       2219           91
#>   Capelin                   22      397            240        106            2
#>   Thorny skate             188     1038            912        432           38
```

- **Atlantic cod** shows the profile in its clearest form: the share
  named to genus or species falls from 60.6% at level 1 to 42.5% at
  level 2, 24.4% at level 3 and 3.7% at level 4. Cod eat fish and large
  decapods, which are easy to name when fresh.
- **American plaice** starts much lower, at 34.0%, then 20.7%, 16.8% and
  3.0%. Its most frequent prey names are Mysida (405), Polychaeta (325),
  Gammaridae (300): much of what plaice eat is recorded at order, family
  or class whatever its level.
- **Thorny skate** does not start at its maximum: only 188 of its
  records are undigested, and the genus-or-species share is higher at
  level 2 (26.1%) than at level 1 (19.1%).
- **Capelin** eat zooplankton (Copepoda (203), Calanus (141),
  Euphausiacea (110), Mysida (65)). Its level 1 has only 22 records, so
  its first column means little, and the genus-or-species share peaks at
  level 2 (30.2%), where most of its *Calanus* records sit.

So the same level does not mean the same identification depth in two
predators, and a pooled profile can hide both a steep and a flat one.

## Between periods

Identification also depends on who sorted the stomachs and when. The
survey data come from two periods fifteen years apart:

``` r

by_per <- dv_digestion_diagnostic(prep, by = "period")
fine_per <- by_per[by_per$finest_rank %in% c("Genus", "Species"), ]
round(xtabs(p_records ~ period + digestion, data = fine_per), 1)
#>            digestion
#> period      1 undigested 2 slight 3 intermediate 4 advanced not recorded
#>   2004-2006         38.7     31.8           20.2        2.2         15.9
#>   2018-2019         39.4     21.7           11.3        3.7          6.8
```

At the undigested level the two periods name the same share to genus or
species (38.7% and 39.4%). At level 2 the share is 31.8% in 2004-2006
against 21.7% in 2018-2019, and at level 3 20.2% against 11.3%. Part of
that gap is diet (the predators and their prey changed between the
periods), part may be practice. Before comparing fine-rank diets between
periods, check this table: a taxon that “disappears” at species level
may only be named less often.

## How to read it

- If the species share falls steeply with digestion, as for cod,
  fine-rank results rest mostly on fresh material. Consider reporting
  them for the freshest levels separately, with the sample size you lose
  by doing so.
- Weight is affected twice: digested prey are both harder to name and
  lighter. A steep profile is a reason to be cautious with the weight
  currency in particular.
- Use `by =` with other strata too, as above with `period`, when
  observers or protocols differ between them or changed over time.

The diagnostic describes identification; it does not correct for it.
What digestion does to the diet estimate itself cannot be measured on
real data, because the true diet is unknown. The vignette “A known diet”
shows it on simulated data where the truth is known: how much a diet
description moves when unidentified material is kept or dropped.

## Reference

Buckland, A., Baker, R., Loneragan, N., & Sheaves, M. (2017).
Standardising fish stomach content analysis: the importance of prey
condition. *Fisheries Research*, 196, 126–140.
