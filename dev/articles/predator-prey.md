# Predator-prey relationships: food web, overlap and size

The sunburst answers “what did this predator eat?”. Diet studies then
ask questions about the links between predators and prey: who eats whom,
which predators share their prey, and how a diet changes as the fish
grows. This article answers each with one DietView function, on five
commercial fish of the southern Gulf of St. Lawrence.

| Question | Function |
|----|----|
| Who eats whom, and how much? | [`dv_foodweb()`](https://sosthenea.github.io/DietView/dev/reference/dv_foodweb.md) |
| Do two predators, or two periods, eat the same prey? | [`dv_overlap()`](https://sosthenea.github.io/DietView/dev/reference/dv_overlap.md) |
| How does the diet change as the predator grows? | [`dv_size_diet()`](https://sosthenea.github.io/DietView/dev/reference/dv_size_diet.md) |

All three keep the rule of the package: prey not identified at the
chosen rank form an explicit `"NA"` category, so the shares are shares
of everything the predator ate, unless you choose otherwise and say so.

## The data

``` r

library(DietView)

phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]
commercial <- c("Atlantic cod", "American plaice", "Yellowtail flounder",
                "Winter flounder", "White hake")
dat <- dat[dat$predator_common %in% commercial, ]
dat$size_bin <- cut(dat$length_cm, seq(0, 100, by = 10), right = FALSE)

spec <- dv_spec(
  predator   = "predator_common",
  stomach    = "stomach_id",
  prey_id    = "prey_aphia_id",
  prey_name  = "prey_name",
  weight     = "prey_weight_g",
  count      = "prey_count",
  digestion  = "digestion_label",
  covariates = c("period", "size_class", "size_bin")
)
prep <- dv_prepare(dat, spec, taxonomy = "table", lineage = sgsl_lineage,
                   verbose = FALSE)
dv_summary(prep)[, c("predator_common", "n_stomachs", "n_records", "n_taxa")]
#>       predator_common n_stomachs n_records n_taxa
#> 1        Atlantic cod       2539     11328    156
#> 2     American plaice       1389      2681    163
#> 3 Yellowtail flounder        723      2476    105
#> 4     Winter flounder        501      1412    104
#> 5          White hake        478      1186     82
```

Plants, algae, foraminifera and nematodes are removed, as in every
DietView article. The survey kept only stomachs with prey, so
frequencies of occurrence are over stomachs that held food.

## Who eats whom: `dv_foodweb()`

[`dv_foodweb()`](https://sosthenea.github.io/DietView/dev/reference/dv_foodweb.md)
gives the diet of every predator at one rank, in four currencies side by
side, each with its own denominator:

``` r

fw <- dv_foodweb(prep, rank = "class")
cols <- c("predator_common", "taxon", "pct_fo", "pct_records", "pct_number", "pct_weight")
fw_cod <- fw[fw$predator_common == "Atlantic cod", cols]
fw_cod[, -(1:2)] <- round(fw_cod[, -(1:2)], 1)
head(fw_cod, 6)
#>    predator_common        taxon pct_fo pct_records pct_number pct_weight
#> 19    Atlantic cod    Teleostei   38.3        25.2       20.9       50.3
#> 20    Atlantic cod Malacostraca   87.9        56.0       61.5       38.0
#> 21    Atlantic cod           NA   31.4         7.4        6.1        3.5
#> 22    Atlantic cod   Polychaeta   32.3         7.6        6.5        2.6
#> 23    Atlantic cod     Bivalvia    6.6         1.6        1.3        2.4
#> 24    Atlantic cod  Cephalopoda    0.7         0.2        0.1        1.7
```

`pct_fo` is the share of cod stomachs holding the prey; it does not sum
to 100. The three other columns are shares of the cod’s prey records,
prey individuals and prey weight, and each sums to 100 over prey, the
`"NA"` material included. The currencies disagree, and the disagreement
is information: crustaceans are found in most cod stomachs and are most
of the individuals, while fish are fewer and heavier and carry about
half the prey weight.

As a matrix, the same table is the food web, ready for a heatmap:

``` r

m <- dv_foodweb(prep, rank = "class", format = "matrix", currency = "weight")
m <- m[, order(-colSums(m))][, 1:8]
round(m, 1)
#>                     Malacostraca Teleostei Polychaeta Echinoidea   NA Bivalvia
#> American plaice             40.5      16.9       10.2       15.6  3.8      3.9
#> Atlantic cod                38.0      50.3        2.6        0.0  3.5      2.4
#> White hake                  29.8      66.1        0.5        0.0  0.5      0.0
#> Winter flounder              4.4       2.6       51.1       10.0 10.8     10.0
#> Yellowtail flounder         29.9       2.8       43.0       12.3  8.9      1.3
#>                     Ophiuroidea Cephalopoda
#> American plaice             8.3         0.0
#> Atlantic cod                0.5         1.7
#> White hake                  0.0         2.9
#> Winter flounder             2.1         0.0
#> Yellowtail flounder         0.5         0.0
plotly::plot_ly(x = colnames(m), y = rownames(m), z = m, type = "heatmap",
                colorscale = "YlGnBu", hovertemplate = "%{y} eats %{x}: %{z:.1f}%<extra></extra>") |>
  plotly::layout(title = "Share of prey weight, by predator and prey class",
                 xaxis = list(title = ""), yaxis = list(title = ""))
```

`attr(m, "n_stomachs")` gives the number of stomachs behind each row;
add `by = "period"` to get one row per predator and period.

## Who shares prey: `dv_overlap()`

Schoener’s index is the share of the diet that two predators have in
common, from 0 (no prey in common) to 1 (identical diets). Values above
0.6 are often read as a biologically significant overlap (Wallace 1981).

``` r

o <- dv_overlap(prep, rank = "family")
round(o[, ], 2)        # [, ] leaves the attributes out of the printout
#>                     American plaice Atlantic cod White hake Winter flounder
#> American plaice                1.00         0.48       0.24            0.21
#> Atlantic cod                   0.48         1.00       0.42            0.11
#> White hake                     0.24         0.42       1.00            0.04
#> Winter flounder                0.21         0.11       0.04            1.00
#> Yellowtail flounder            0.18         0.07       0.05            0.31
#>                     Yellowtail flounder
#> American plaice                    0.18
#> Atlantic cod                       0.07
#> White hake                         0.05
#> Winter flounder                    0.31
#> Yellowtail flounder                1.00
attr(o, "n_stomachs")
#>     American plaice        Atlantic cod          White hake     Winter flounder 
#>                1389                2539                 478                 501 
#> Yellowtail flounder 
#>                 723
```

No pair of these five predators reaches 0.6 at family level. Cod
overlaps most with American plaice and white hake; winter and yellowtail
flounder, the two worm eaters, overlap with each other more than with
anyone else.

Unidentified material is left out by default: two predators that both
hold much digested, unidentified material are not eating the same prey,
and counting `"NA"` as a shared prey would inflate the overlap. Overlap
also depends on the rank, so always report the rank with the index:

``` r

cod_hake <- function(r) dv_overlap(prep, rank = r)["Atlantic cod", "White hake"]
round(vapply(c("class", "order", "family", "species"), cod_hake, numeric(1)), 2)
#>   class   order  family species 
#>    0.84    0.75    0.42    0.38
```

The same function compares strata of one predator. Here cod in its two
periods:

``` r

cod <- prep
cod$data <- cod$data[cod$data$predator_common == "Atlantic cod", ]
o_cod <- dv_overlap(cod, rank = "family", group = "period")
round(o_cod[, ], 2)
#>           2004-2006 2018-2019
#> 2004-2006      1.00      0.41
#> 2018-2019      0.41      1.00
attr(o_cod, "n_stomachs")
#> 2004-2006 2018-2019 
#>      2096       443
```

`index = "pianka"` gives Pianka’s index, and `currency = "records"` or
`"number"` compares shares of records or individuals instead of weight.

## How the diet changes with size: `dv_size_diet()`

``` r

dv_size_diet(cod, size = "size_bin", rank = "order", top = 7)
```

Cod under 10 cm eat mostly mysids and amphipods, decapods dominate from
10 to 50 cm, and from 50 cm on herring and other fish take over. Each
bar prints its number of stomachs: the bars above 70 cm rest on fewer
than ten fish and should not be read on their own. The size classes can
be any column, for example the juvenile and adult classes of
`size_class`. `plot = FALSE` gives the table behind the figure.

## References

Pianka, E. R. (1973). The structure of lizard communities. *Annual
Review of Ecology and Systematics*, 4, 53-74.

Schoener, T. W. (1970). Nonsynchronous spatial overlap of lizards in
patchy habitats. *Ecology*, 51, 408-418.

Wallace, R. K. (1981). An assessment of diet-overlap indexes.
*Transactions of the American Fisheries Society*, 110, 72-76.
