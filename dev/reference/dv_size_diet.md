# Diet by predator size class

How the diet of a predator changes as it grows: the diet composition at
one rank in each size class, as a table or as stacked bars (one bar per
size class, one panel per predator). Use length bins made with
[`cut()`](https://rdrr.io/r/base/cut.html), the maturity classes of the
data, or any other size covariate.

## Usage

``` r
dv_size_diet(
  prep,
  size,
  rank = "class",
  currency = c("weight", "records", "number"),
  top = 8,
  include_na = TRUE,
  plot = TRUE,
  colors = NULL
)
```

## Arguments

- prep:

  A `dietview_prep` from
  [`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md).

- size:

  The size column, for example `"size_bin"` or `"size_class"`.

- rank:

  The rank of the prey (one of `prep$ranks`, e.g. `"family"`;
  case-insensitive).

- currency:

  `"weight"`, `"records"` or `"number"`. Default: weight if the spec has
  it, otherwise counts, otherwise records.

- top:

  Number of prey kept in the figure (default 8).

- include_na:

  Keep the unidentified material as an `"NA"` prey.

- plot:

  `TRUE` (default) for a plotly figure, `FALSE` for the table.

- colors:

  Optional label-keyed palette (as from
  [`dv_palette()`](https://sosthenea.github.io/DietView/dev/reference/dv_palette.md)).
  Default:
  [`dv_palette()`](https://sosthenea.github.io/DietView/dev/reference/dv_palette.md)
  of every taxon label of `prep`, the colors of the sunburst and the
  dashboard; when two of the prey drawn would share a color, the smaller
  one takes a free color. A palette given here is used as is.

## Value

With `plot = FALSE`, the long table of
[`dv_foodweb()`](https://sosthenea.github.io/DietView/dev/reference/dv_foodweb.md)
with `by = size`, the size column as a factor in size order. With
`plot = TRUE`, a plotly figure.

## Details

Size classes are ordered by their factor levels, or else by the first
number of their label (`"[5, 10)"` before `"[10, 20)"`). The figure
keeps the `top` prey with the largest share over all bars and lumps the
others into `"Other prey"` (gray); unidentified material stays a white
`"NA"` segment, so each bar sums to 100. Each bar is labeled with its
number of stomachs: read classes with few stomachs with care.

## Examples

``` r
phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]
cod <- dat[dat$predator_common == "Atlantic cod", ]
# Keep complete stomachs for this small illustration.
ids <- head(unique(cod$stomach_id), 40L)
cod <- cod[as.character(cod$stomach_id) %in% as.character(ids), ]
cod$size_bin <- cut(cod$length_cm, c(0, 10, 20, 30, 40, 50, 60, 70, 100), right = FALSE)
spec <- dv_spec(predator = "predator_common", stomach = "stomach_id",
                prey_id = "prey_aphia_id", prey_name = "prey_name",
                weight = "prey_weight_g", count = "prey_count",
                covariates = "size_bin")
prep <- dv_prepare(cod, spec, taxonomy = "table", lineage = sgsl_lineage,
                   verbose = FALSE)
tb <- dv_size_diet(prep, size = "size_bin", rank = "class", plot = FALSE)
head(tb[, c("size_bin", "taxon", "n_total", "pct_weight")])
#>   size_bin        taxon n_total pct_weight
#> 1  [20,30) Malacostraca       7 95.5445759
#> 2  [20,30)           NA       7  3.9266675
#> 3  [20,30)   Polychaeta       7  0.5287566
#> 4  [30,40) Malacostraca      12 84.1773013
#> 5  [30,40)    Teleostei      12  6.2001033
#> 6  [30,40)           NA      12  6.0356645
# For a figure, use plot = TRUE in the call above.
```
