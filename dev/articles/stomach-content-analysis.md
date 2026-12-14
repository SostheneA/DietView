# Case study 01: stomach content analysis

Case study 01 · Direct observations

SGSL visual exploration and ICES quantitative analysis

[← All scientific case
studies](https://sosthenea.github.io/DietView/dev/articles/stomach-content-case-studies.md)

*Two stomach-content datasets: one to explore, one to analyse*

Stomach contents provide direct evidence of prey recovered from
individual predators. A diet record is not necessarily one prey
individual: a record may represent several individuals or partially
digested material. Count, mass and frequency of occurrence answer
different questions and must not be interchanged.

## Two datasets, one analytical framework

| Dataset | Role | Sampling context |
|----|----|----|
| Southern Gulf of St. Lawrence (SGSL) | Visual exploration | September bottom-trawl survey; 2004-2006 and 2018-2019 |
| ICES stomach database | Quantitative analysis | Public extract; North Sea, Skagerrak-Kattegat and Baltic Sea, 2020-2024 |

Both datasets and their frozen taxonomic lineages are distributed with
DietView. See
[`?sgsl_diet`](https://sosthenea.github.io/DietView/dev/reference/sgsl_diet.md)
and
[`?ices_diet`](https://sosthenea.github.io/DietView/dev/reference/ices_diet.md)
for source details, processing and citations. They are separate studies,
not samples from one pooled population.

## Choose your path

### Part A. Exploring the southern Gulf of St. Lawrence

[Open the SGSL visual workflow and mini CADI
explorer](https://sosthenea.github.io/DietView/dev/articles/cadi-explorer.md).

Follow the same five commercial predators through taxonomic hierarchies,
sunbursts, digestion, size classes and interactive dashboards. The
article explains how to reproduce both the generic DietView dashboard
and the CADI front end.

### Part B. Analysing the ICES stomach data

[Open the quantitative
workflow](https://sosthenea.github.io/DietView/dev/articles/stomach-content-ices.md).

Calculate composition, diversity, sample adequacy, overlap, network
structure and observed link turnover. The [extended ICES data
walkthrough](https://sosthenea.github.io/DietView/dev/articles/case-study-ices.md)
provides detailed cleaning, taxonomy and exploratory analysis.

### Scientific validation

[Open the independent numerical
benchmark](https://sosthenea.github.io/DietView/dev/articles/stomach-content-validation.md).
Compare selected DietView outputs against direct calculations on real
ICES records, with explicit denominators and numerical tolerances.

## Interpret with care

Stomach contents are a snapshot of recovered material, not consumption
rates or energy flux. Digestion and taxonomic identification change
detectability. The bundled extracts do not provide a complete
empty-stomach sampling frame; occurrence is conditional on the retained
sampling units. Exclusion rules and missing measurements must be
reported. Differences among regions, years or predator groups are
descriptive; unequal sampling can produce apparent changes without a
change in the underlying food web.

For a first analysis, read [Get
started](https://sosthenea.github.io/DietView/dev/articles/getting-started.md)
and [Core data
concepts](https://sosthenea.github.io/DietView/dev/articles/data-model.md).
The [technical
reference](https://sosthenea.github.io/DietView/dev/articles/technical-reference.md)
provides indicator definitions.
