Development version

## Describe and compare predator diets

An R package for summarising prey composition, comparing diets and
reporting how precisely prey were identified.

[Get
started](https://sosthenea.github.io/DietView/dev/articles/getting-started.md)
[Case
studies](https://sosthenea.github.io/DietView/dev/articles/stomach-content-case-studies.md)
[Dashboards](#explore-diets)
[Training](https://sosthenea.github.io/DietView/dev/articles/training.md)

    pak::pak("SostheneA/DietView@DietView_dev")

## Choose a workflow for your data

Work with stomach contents, prey remains, assigned DNA reads or diet
proportions estimated by a mixing model. The case studies show which
measures each input supports.

[Browse the six case
studies](https://sosthenea.github.io/DietView/dev/articles/stomach-content-case-studies.md)
· [Compare measures by data
type](https://sosthenea.github.io/DietView/dev/articles/reporting-by-data-type.md)

### A typical analysis in R

1.  **Prepare** ·
    [`dv_spec()`](https://sosthenea.github.io/DietView/dev/reference/dv_spec.md)
    and
    [`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md)
2.  **Summarise** ·
    [`dv_composition()`](https://sosthenea.github.io/DietView/dev/reference/dv_composition.md)
    and
    [`dv_diversity()`](https://sosthenea.github.io/DietView/dev/reference/dv_diversity.md)
3.  **Compare** ·
    [`dv_overlap()`](https://sosthenea.github.io/DietView/dev/reference/dv_overlap.md)
    and
    [`dv_network_metrics()`](https://sosthenea.github.io/DietView/dev/reference/dv_network_metrics.md)
4.  **Share** ·
    [`dv_sunburst()`](https://sosthenea.github.io/DietView/dev/reference/dv_sunburst.md)
    and
    [`dv_export_dashboard()`](https://sosthenea.github.io/DietView/dev/reference/dv_export_dashboard.md)

## Explore diets interactively

Explore five predators from the southern Gulf of St. Lawrence in the
[CADI
Explorer](https://sosthenea.github.io/DietView/dev/cadi-explorer/index.md)
or the [DietView
dashboard](https://sosthenea.github.io/DietView/dev/cadi-explorer-package/index.md).

[Prey
remains](https://sosthenea.github.io/DietView/dev/case-study-dashboards/hardparts.md)
· [DNA
detections](https://sosthenea.github.io/DietView/dev/case-study-dashboards/dna.md)
· [Stable
isotopes](https://sosthenea.github.io/DietView/dev/case-study-dashboards/isotopes.md)
· [Fatty
acids](https://sosthenea.github.io/DietView/dev/case-study-dashboards/fatty-acids.md)

## Learn and cite DietView

Work through the [hands-on training
course](https://sosthenea.github.io/DietView-training-2026/), check the
[ICES numerical
benchmark](https://sosthenea.github.io/DietView/dev/articles/stomach-content-validation.md)
or read about [scientific scope and
validation](https://sosthenea.github.io/DietView/dev/articles/science.md).

Related tools: [MixSIAR · model
estimates](https://brianstock.github.io/MixSIAR/) · [QFASA · fatty-acid
estimates](https://cran.r-project.org/package=QFASA) · [vegan ·
multivariate ecology](https://cran.r-project.org/package=vegan) · [dietr
· diet-analysis tools](https://cran.r-project.org/package=dietr) ·
[WoRMS · marine taxonomy](https://www.marinespecies.org/) · [GBIF ·
taxonomic backbone](https://www.gbif.org/)

[Cite
DietView](https://sosthenea.github.io/DietView/dev/authors.html#citation)
· [Source code](https://github.com/SostheneA/DietView) · [Report an
issue](https://github.com/SostheneA/DietView/issues)
