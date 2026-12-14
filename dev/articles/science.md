# Science, validation and citation

## Scientific scope

DietView is a descriptive framework for predator diet data. It does not
estimate consumption rates or fit mixing models. Measurements from
different acquisition methods are not interchangeable. See [reporting by
data
type](https://sosthenea.github.io/DietView/dev/articles/reporting-by-data-type.md).
The definitions, assumptions and known biases of each metric are in
[diet metrics and their
uncertainty](https://sosthenea.github.io/DietView/dev/articles/diet-metrics.md).

## Reproducibility and validation

The [ICES
benchmark](https://sosthenea.github.io/DietView/dev/articles/stomach-content-validation.md)
compares selected indicators with independent base R calculations. Other
[case
studies](https://sosthenea.github.io/DietView/dev/articles/stomach-content-case-studies.md)
contain additional numerical checks, citations, data provenance and
limitations. Agreement checks arithmetic, not biological accuracy or the
adequacy of a sampling design.

## Publications and citation

Use the [package
citation](https://sosthenea.github.io/DietView/dev/authors.html#citation),
or run:

``` r

citation("DietView")
```

    ## To cite DietView in publications, please use:
    ## 
    ##   Akia SAV (2026). _DietView: An R package for reproducible,
    ##   resolution-aware analysis of predator stomach-content data_. R
    ##   package version 0.1.0.9000, <https://sosthenea.github.io/DietView/>.
    ## 
    ## A BibTeX entry for LaTeX users is
    ## 
    ##   @Manual{,
    ##     title = {{DietView}: An {R} package for reproducible, resolution-aware analysis of predator stomach-content data},
    ##     author = {Sosthène A. V. Akia},
    ##     year = {2026},
    ##     note = {R package version 0.1.0.9000},
    ##     url = {https://sosthenea.github.io/DietView/},
    ##   }

Cite the original dataset and method papers listed in each case study,
as well as the version of DietView used.
