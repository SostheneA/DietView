OPEN-SOURCE R PACKAGE · DEVELOPMENT VERSION

## Describe and compare predator diets.

DietView brings diet records into a common R workflow for summarising
prey composition, comparing diets and exploring taxonomic resolution.

[Get
started](https://sosthenea.github.io/DietView/dev/articles/getting-started.md)[Explore
case studies
→](https://sosthenea.github.io/DietView/dev/articles/stomach-content-case-studies.md)

`pak::pak("SostheneA/DietView@DietView_dev")`

DietView 0.1.0.9000 · MIT license · R

![Diet data landscape: stomach contents, prey remains, DNA and
model-estimated contributions converge on a common analytical table,
then descriptive indicators and figures.](portal/dietview-workflow.svg)

01 / THE DATA LANDSCAPE

## What kind of diet data do you have?

Start after observation, taxonomic assignment or model estimation.
DietView does not perform molecular sequence identification or fit
isotope and fatty-acid mixing models.

[DIRECT OBSERVATIONS**Stomach contents**Mass, count, volume and
occurrence.](https://sosthenea.github.io/DietView/dev/articles/stomach-content-analysis.md)
[DIRECT OBSERVATIONS**Prey remains**Scats, pellets and recovered
material.](https://sosthenea.github.io/DietView/dev/articles/case-study-hardparts-real.md)
[MOLECULAR DETECTIONS**DNA metabarcoding**Reads, relative read abundance
and
detections.](https://sosthenea.github.io/DietView/dev/articles/case-study-dna-seals.md)
[ESTIMATED CONTRIBUTIONS**Stable isotopes**Post-model composition, not
observed
occurrence.](https://sosthenea.github.io/DietView/dev/articles/case-study-isotopes.md)
[ESTIMATED CONTRIBUTIONS**Fatty acids**QFASA and other estimated source
proportions.](https://sosthenea.github.io/DietView/dev/articles/case-study-fatty-acids.md)
[COMPLEMENTARY METHODS**Multi-method studies**Paired comparisons, shared
taxonomic
resolution.](https://sosthenea.github.io/DietView/dev/articles/case-study-redfish-methods.md)

[See the complete metric compatibility guide
→](https://sosthenea.github.io/DietView/dev/articles/reporting-by-data-type.md)

02 / ANALYTICAL WORKFLOW

## A typical DietView analysis

01**Prepare**[`dv_spec()`](https://sosthenea.github.io/DietView/dev/reference/dv_spec.md)[`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md)

Declare data roles and harmonize classification.

02**Describe**[`dv_composition()`](https://sosthenea.github.io/DietView/dev/reference/dv_composition.md)[`dv_diversity()`](https://sosthenea.github.io/DietView/dev/reference/dv_diversity.md)

Compute compatible descriptive measures.

03**Compare**[`dv_overlap()`](https://sosthenea.github.io/DietView/dev/reference/dv_overlap.md)[`dv_network_metrics()`](https://sosthenea.github.io/DietView/dev/reference/dv_network_metrics.md)

Compare observed or estimated diet patterns.

04**Share**[`dv_sunburst()`](https://sosthenea.github.io/DietView/dev/reference/dv_sunburst.md)[`dv_export_dashboard()`](https://sosthenea.github.io/DietView/dev/reference/dv_export_dashboard.md)

Produce reproducible figures and interactive reports.

[Browse the function reference
→](https://sosthenea.github.io/DietView/dev/reference/index.md)

03 / SCIENTIFIC APPLICATIONS

## Six scientific case studies

Work through examples using published data and model outputs. Each
article explains what the results mean and where caution is needed.

[01 · SGSL & ICES**Stomach Content Analysis**Visual and quantitative
analysis](https://sosthenea.github.io/DietView/dev/articles/stomach-content-analysis.md)
[02 · SALISH SEA**Morphological Prey Remains**Published seal scat
identifications](https://sosthenea.github.io/DietView/dev/articles/case-study-hardparts-real.md)
[03 · SALISH SEA**DNA Metabarcoding**Published molecular
detections](https://sosthenea.github.io/DietView/dev/articles/case-study-dna-seals.md)
[04 · MIXSIAR EXAMPLE**Stable Isotope Analysis**Regional posterior mean
compositions](https://sosthenea.github.io/DietView/dev/articles/case-study-isotopes.md)
[05 · QFASA EXAMPLE**Fatty Acid Analysis**Estimated source
contributions](https://sosthenea.github.io/DietView/dev/articles/case-study-fatty-acids.md)
[06 · GULF OF ST. LAWRENCE**Multi-method Diet Analysis**Paired visual
and COI
observations](https://sosthenea.github.io/DietView/dev/articles/case-study-redfish-methods.md)

[All case studies and learning resources
→](https://sosthenea.github.io/DietView/dev/articles/stomach-content-case-studies.md)

04 / INTERACTIVE EXPLORATION

## Explore diets interactively

FEATURED EXPLORER

### Southern Gulf of St. Lawrence

Explore five commercial predators through the CADI interface or the
package-generated dashboard.

[Open CADI
Explorer](https://sosthenea.github.io/DietView/dev/cadi-explorer/index.md)[Package
dashboard](https://sosthenea.github.io/DietView/dev/cadi-explorer-package/index.md)

◎

[Hard-parts dashboard
→](https://sosthenea.github.io/DietView/dev/case-study-dashboards/hardparts.md)
[DNA dashboard
→](https://sosthenea.github.io/DietView/dev/case-study-dashboards/dna.md)
[Isotope estimates dashboard
→](https://sosthenea.github.io/DietView/dev/case-study-dashboards/isotopes.md)
[Fatty-acid estimates dashboard
→](https://sosthenea.github.io/DietView/dev/case-study-dashboards/fatty-acids.md)

05 / LEARN & REPRODUCE

## Learn DietView with real data

[START HERE**First analysis**Install, prepare a dataset and create a
figure.](https://sosthenea.github.io/DietView/dev/articles/getting-started.md)
[FOUNDATIONS**Core concepts**Sampling units, taxonomy and measurement
rules.](https://sosthenea.github.io/DietView/dev/articles/data-model.md)
[LEARNING PATH**Training & resources**10-hour core course and optional
advanced modules, with slides and
exercises.](https://sosthenea.github.io/DietView/dev/articles/training.md)
[REPRODUCIBILITY**Numerical benchmark**Independent reference
calculations on real ICES
data.](https://sosthenea.github.io/DietView/dev/articles/stomach-content-validation.md)

[Open the complete DietView course
→](https://sosthenea.github.io/DietView-training-2026/)

06 / SCIENTIFIC ECOSYSTEM

## Working with other R packages

[MixSIAR · model estimates](https://brianstock.github.io/MixSIAR/)
[QFASA · fatty-acid estimates](https://cran.r-project.org/package=QFASA)
[vegan · multivariate ecology](https://cran.r-project.org/package=vegan)
[dietr · diet-analysis tools](https://cran.r-project.org/package=dietr)
[WoRMS · marine taxonomy](https://www.marinespecies.org/) [GBIF ·
taxonomic backbone](https://www.gbif.org/)

Compatibility describes data interchange or complementary workflows, not
endorsement or a requirement to install every tool.

[Scientific scope, validation and citation
→](https://sosthenea.github.io/DietView/dev/articles/science.md)

## Open science. Reproducible ecological analysis.

DietView is developed as an open-source R package. Cite the version you
used, report your data and analytical decisions, and share feedback.

[Cite
DietView](https://sosthenea.github.io/DietView/dev/authors.html#citation)[GitHub](https://github.com/SostheneA/DietView)[Report
an issue](https://github.com/SostheneA/DietView/issues)
