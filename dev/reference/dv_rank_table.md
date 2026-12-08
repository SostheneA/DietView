# Importance table for one rank

Convenience wrapper returning the within-rank importance for a single
rank (e.g. "Class"), sorted by share of prey records, the unidentified
(`"NA"`) row included.

## Usage

``` r
dv_rank_table(tree, rank)
```

## Arguments

- tree:

  A `dietview_tree` (or a data.frame from
  [`dv_build_tree()`](https://sosthenea.github.io/DietView/dev/reference/dv_build_tree.md)).

- rank:

  Rank to extract, by its display label or column name, case-insensitive
  (`"Class"`, `"class"` and `" CLASS "` are the same). An unknown rank
  is an error.

## Value

A data.frame: `label, value_item, value_occ, pct_occ, value_w, pct_w`.

## Details

The shares are pooled: records, individuals and weights are summed over
all stomachs before dividing, so a full stomach weighs more than a
nearly empty one. This is the ratio estimator of the diet of the sample,
not the mean of the compositions of individual stomachs, and the two
answer different questions. Weight shares are shares of the measured
weight: a record without a weight adds nothing (see the coverage columns
of
[`dv_summary()`](https://sosthenea.github.io/DietView/dev/reference/dv_summary.md)).
The share of records depends on how the data were recorded (one row per
prey item, or one row per taxon with a count), so compare it only
between data recorded the same way.

## Examples

``` r
# the standard set-up: public ICES data, non-food items and nematodes dropped
phylum <- ices_lineage$phylum[match(ices_diet$prey_aphia_id, ices_lineage$prey_aphia_id)]
dat <- ices_diet[ices_diet$item_type != "non_food" & !phylum %in% "Nematoda", ]
spec <- dv_spec(
  predator       = "predator_common",
  predator_latin = "predator_latin",
  stomach        = "stomach_id",
  prey_id        = "prey_aphia_id",
  prey_name      = "prey_name",
  weight         = "prey_weight_g",
  count          = "prey_count",
  digestion      = "digestion_label",
  covariates     = c("region", "year", "quarter")
)
prep <- dv_prepare(dat, spec, taxonomy = "table", lineage = ices_lineage,
                   verbose = FALSE)
tree <- dv_build_tree(prep$data, prep$ranks, weight_col = spec$weight)
dv_rank_table(tree, "Class")
#>                    label value_item value_occ     pct_occ    value_w
#> 23          Malacostraca         92      2085 24.44314185  2948.8905
#> 29             Teleostei         63      1614 18.92145369 14366.4605
#> 48                    NA          1      1553 18.20633060  1115.2120
#> 20            Polychaeta         29       758  8.88628370   584.2752
#> 30                    NA          1       713  8.35873388  1328.6695
#> 25                    NA          1       662  7.76084408   501.2407
#> 36           Ophiuroidea          4       493  5.77960141   526.9670
#> 38              Bivalvia         12       317  3.71629543   231.8770
#> 40            Gastropoda          3        72  0.84407972    26.4690
#> 37                    NA          1        67  0.78546307    26.1870
#> 39           Cephalopoda          7        48  0.56271981    89.2940
#> 35            Echinoidea          2        31  0.36342321    49.9250
#> 22              Copepoda          3        30  0.35169988     0.4480
#> 21                    NA          1        23  0.26963658    12.0040
#> 34            Asteroidea          1        11  0.12895662     1.0410
#> 41                    NA          1        10  0.11723329    11.1470
#> 43             Trematoda          1        10  0.11723329     0.0110
#> 28                Myxini          1         7  0.08206331    24.6800
#> 46                    NA          1         6  0.07033998    36.8600
#> 44                    NA          1         4  0.04689332     0.3750
#> 19              Gephyrea          1         3  0.03516999     4.2900
#> 24           Thecostraca          1         2  0.02344666     0.3400
#> 26                    NA          1         2  0.02344666     0.5100
#> 18            Clitellata          1         1  0.01172333     0.0700
#> 27           Leptocardii          1         1  0.01172333     0.2970
#> 31          Hexacorallia          1         1  0.01172333     1.5320
#> 32              Hydrozoa          1         1  0.01172333     6.5000
#> 33                    NA          1         1  0.01172333     0.0010
#> 42         Hoplonemertea          1         1  0.01172333     0.0010
#> 45 Priapulida (no class)          1         1  0.01172333     2.5500
#> 47          Phaeophyceae          1         1  0.01172333     0.0000
#> 49                    NA          1         1  0.01172333     0.1480
#>           pct_w
#> 23 1.346632e+01
#> 29 6.560545e+01
#> 48 5.092694e+00
#> 20 2.668134e+00
#> 30 6.067463e+00
#> 25 2.288951e+00
#> 36 2.406432e+00
#> 38 1.058883e+00
#> 40 1.208725e-01
#> 37 1.195848e-01
#> 39 4.077673e-01
#> 35 2.279860e-01
#> 22 2.045823e-03
#> 21 5.481711e-02
#> 34 4.753800e-03
#> 41 5.090356e-02
#> 43 5.023227e-05
#> 28 1.127030e-01
#> 46 1.683238e-01
#> 44 1.712464e-03
#> 19 1.959059e-02
#> 24 1.552634e-03
#> 26 2.328951e-03
#> 18 3.196599e-04
#> 27 1.356271e-03
#> 31 6.995986e-03
#> 32 2.968271e-02
#> 33 4.566570e-06
#> 42 4.566570e-06
#> 45 1.164475e-02
#> 47 0.000000e+00
#> 49 6.758524e-04
```
