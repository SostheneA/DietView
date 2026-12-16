# Predator x prey food web at one taxonomic rank

The diet of every predator at one rank, as a long table or a predator x
prey matrix: the trophic links of the data, with the share of each prey
in each currency. This is the table behind a food-web heatmap, a sankey
or a network of who eats whom. It describes the feeding links observed
in the stomachs, at the resolution of the identifications; it is not a
model of energy flow through a food web.

## Usage

``` r
dv_foodweb(
  prep,
  rank = "family",
  by = NULL,
  include_na = TRUE,
  format = c("long", "matrix"),
  currency = c("weight", "records", "number", "fo")
)
```

## Arguments

- prep:

  A `dietview_prep` from
  [`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md).

- rank:

  The rank of the prey (one of `prep$ranks`, e.g. `"family"`;
  case-insensitive).

- by:

  Optional covariate column(s): one diet per predator and level (for
  example `"period"`).

- include_na:

  Keep the unidentified material as an `"NA"` prey.

- format:

  `"long"` (default: one row per predator x prey) or `"matrix"`
  (predators in rows, prey in columns, cells in `currency`, 0 where the
  prey was not observed in the predator's stomachs (which is not proof
  that it was never eaten), and `NA` across a whole row when the
  currency was not recorded for that predator, for example no weights).
  A recorded prey also has a missing cell if none of its values were
  measured.

- currency:

  For `format = "matrix"`: `"weight"`, `"records"`, `"number"` or
  `"fo"`. Default: weight if the spec has it, otherwise counts,
  otherwise records.

## Value

With `format = "long"`, a data.frame with the predator column, the `by`
column(s), `taxon`, `n_stomachs` (stomachs holding the prey), `n_total`
(stomachs of the predator), `n_records`, `number`, `weight`, `pct_fo`,
`pct_records`, `pct_number` and `pct_weight`, sorted by predator and
decreasing weight (or records). With `format = "matrix"`, a numeric
matrix whose row names are the predators (with the `by` levels after
`" | "`), and with the number of stomachs of each row in the attribute
`"n_stomachs"`.

## Details

Four currencies are given side by side, each with its own denominator:
`pct_fo` is the share of the predator's stomachs holding the prey
(frequency of occurrence, over stomachs with records; it does not sum to
100), `pct_records` the share of its prey records, `pct_number` the
share of its prey individuals (needs `count` in the spec) and
`pct_weight` the share of its prey weight (needs `weight`). The last
three sum to 100 within a predator. `pct_weight` is a share in the unit
of `weight`: volume, reads, RRA or proportions when `weight_type` says
so (see
[`dv_spec()`](https://sosthenea.github.io/DietView/dev/reference/dv_spec.md)).
With `weight_type = "estimated"`, only the contributions are given
(`weight`, `pct_weight`); the columns of observed prey (`n_stomachs`,
`n_records`, `number`, `pct_fo`, `pct_records`, `pct_number`) are `NA`:
every source has an estimated contribution above 0, so presence means
nothing.

A missing weight or count is "not measured", not 0: shares are shares of
the measured records, and a prey never weighed (or counted) in a group
gets `NA`. A long table with no row means that no prey is identified at
`rank`; the matrix then stops with a message.

Unlike the metrics added in 0.2.0, `include_na` is `TRUE` by default
here, as in DietView 0.1.0.

Prey not identified at `rank` form an explicit `"NA"` prey with
`include_na = TRUE` (default), so the shares stay shares of everything
the predator ate. With `include_na = FALSE` they are dropped before the
shares are computed: the shares become shares of the material identified
at that rank, and `n_total` (the denominator of `pct_fo`) still counts
every stomach.

## See also

[`dv_overlap()`](https://sosthenea.github.io/DietView/dev/reference/dv_overlap.md)
for the diet overlap between the rows of this table,
[`dv_size_diet()`](https://sosthenea.github.io/DietView/dev/reference/dv_size_diet.md)
for the diet by size class.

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
fw <- dv_foodweb(prep, rank = "class")
head(fw[, c("predator_common", "taxon", "pct_fo", "pct_weight")])
#>   predator_common        taxon    pct_fo pct_weight
#> 1 American plaice Malacostraca 76.889849  40.488567
#> 2 American plaice    Teleostei 11.951044  16.894713
#> 3 American plaice   Echinoidea  2.879770  15.633718
#> 4 American plaice   Polychaeta 22.534197  10.174832
#> 5 American plaice  Ophiuroidea 10.079194   8.253674
#> 6 American plaice     Bivalvia  5.615551   3.941671
round(dv_foodweb(prep, rank = "class", format = "matrix"), 1)[, 1:5]
#>                 Annelida (no class) Ascidiacea Asteroidea Bivalvia Cephalopoda
#> American plaice                   0          0          0      3.9         0.0
#> Atlantic cod                      0          0          0      2.4         1.7
#> White hake                        0          0          0      0.0         2.9
```
