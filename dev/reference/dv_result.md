# DietView results

The metrics of DietView return a `dv_result`: a data.frame with one row
per group and metric, and a record of how it was computed. The columns
are the group columns (the predator and any `by` column), `metric`,
`estimate`, `lo` and `hi` (with `ci = TRUE`), `n_stomachs` (the stomachs
behind the estimate) and `coverage` (the percentage of the group's
material identified at the rank used: its records for most metrics, its
shares in the chosen currency for
[`dv_overlap()`](https://sosthenea.github.io/DietView/dev/reference/dv_overlap.md);
when it applies). The attributes `method`, `reference`, `denominator`,
`rank`, `currency`, `filters`, `ci`, `seed` and `version` say how it was
obtained; they are printed in a header and can be read with
`dv_provenance()`.

## Usage

``` r
# S3 method for class 'dv_result'
print(x, ...)

dv_provenance(x, format = c("list", "table"))
```

## Arguments

- x:

  A `dv_result`.

- ...:

  Passed to the data.frame print method.

- format:

  `"list"` (default) or `"table"`: a two-column data.frame (`field`,
  `value`), for a file written next to the results.

## Value

[`print()`](https://rdrr.io/r/base/print.html) returns `x` invisibly;
`dv_provenance()` returns a named list, or a data.frame with
`format = "table"`.

## Details

The intervals are percentile bootstrap intervals: the stomachs (or the
`boot_unit`) are resampled within each group and the metric recomputed.
They describe sampling variation between stomachs, not the bias of an
estimator. In simulations with known diets, 95% intervals covered the
true value in about 90-95% of samples of 150 stomachs, less for the
dominant and the rarest prey and for indices that are biased in small
samples (Shannon, Schoener); they are a guide, not an exact test.

A `dv_result` is a data.frame: it can be filtered, merged, written to
CSV or passed to ggplot2 as it is. A CSV file keeps the columns, not the
attributes: write the provenance next to it with
`write.csv(dv_provenance(r, "table"), "r_provenance.csv")`, or keep the
whole object with `saveRDS(r, "r.rds")`.

## Examples

``` r
d <- data.frame(pred = "cod", id = c("a", "b", "c"),
                family = c("Gadidae", "Gadidae", "Clupeidae"), w = c(2, 1, 3))
s <- dv_spec("pred", "id", prey_name = "family", ranks = "family", weight = "w")
p <- dv_prepare(d, s, taxonomy = "columns", verbose = FALSE)
r <- dv_composition(p, rank = "family")
dv_provenance(r, "table")
#>         field
#> 1      method
#> 2   reference
#> 3 denominator
#> 4        rank
#> 5    currency
#> 6     filters
#> 7          ci
#> 8        seed
#> 9     version
#>                                                                          value
#> 1                                  Diet composition (%FO, %N, %W, IRI, %PSIRI)
#> 2                                        Pinkas et al. 1971; Brown et al. 2012
#> 3 %FO: stomachs with food in each group; other shares: prey identified at rank
#> 4                                                                       family
#> 5                                                                          all
#> 6                        records not identified at rank left out of the shares
#> 7                                                                         <NA>
#> 8                                                                         <NA>
#> 9                                                                        0.2.0
```
