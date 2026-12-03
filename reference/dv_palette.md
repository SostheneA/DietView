# Build a color dictionary for taxon labels

Every distinct taxon label gets one flat color from the d3 category-20
set, at every rank, with no shading by lineage: this is DietView's
default (used by
[`dv_sunburst()`](https://sosthenea.github.io/DietView/reference/dv_sunburst.md),
[`dv_build_html()`](https://sosthenea.github.io/DietView/reference/dv_build_html.md),
[`run_dietview()`](https://sosthenea.github.io/DietView/reference/run_dietview.md)
and
[`dv_script()`](https://sosthenea.github.io/DietView/reference/dv_script.md)).
Labels are sorted before colors are assigned, so a label gets the same
color whatever the order of `labels`; build the dictionary from the
pooled tree to give a taxon the same color in every panel. The palette
cycles after 20 colors, so in a large survey several taxa share a color;
[`dv_palette_tree()`](https://sosthenea.github.io/DietView/reference/dv_palette_tree.md)
is the alternative that follows the hierarchy. The unidentified (`"NA"`)
category is always white; the sunburst draws a gray outline around every
wedge so white wedges stay visible. Lineage gaps (labels such as
`"Polychaeta (no order)"`, see the `gaps` argument of
[`dv_prepare()`](https://sosthenea.github.io/DietView/reference/dv_prepare.md))
are light gray.

## Usage

``` r
dv_palette(labels, palette = .DV_D3)
```

## Arguments

- labels:

  Character vector of taxon labels (any rank).

- palette:

  Colors to cycle through. Defaults to a d3 category-20 set.

## Value

A named character vector mapping label -\> hex color.

## Examples

``` r
dv_palette(c("Teleostei", "Malacostraca", "Polychaeta", "NA"))
#> Malacostraca   Polychaeta    Teleostei           NA 
#>    "#1f77b4"    "#aec7e8"    "#ff7f0e"    "#FFFFFF" 
```
