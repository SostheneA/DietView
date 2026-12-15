# DietView

# DietView

Predator diet analysis in R

[Get
started](https://sosthenea.github.io/DietView/dev/articles/getting-started.md)
  ·   [Case
studies](https://sosthenea.github.io/DietView/dev/articles/stomach-content-case-studies.md)

[![Atlantic cod diet by wet mass. Chordata account for 50.3% and
Arthropoda for
40.8%.](portal/cod-diet.svg)](https://sosthenea.github.io/DietView/dev/portal/cod.md)

DietView is an open-source R package for studying what predators eat.
Use it to describe prey composition, compare diets and see how your
results change when you group prey by family or species.

## Where to begin

Follow a [first
analysis](https://sosthenea.github.io/DietView/dev/articles/getting-started.md)
using fish collected in the southern Gulf of St. Lawrence. You can also
[explore diets in a
dashboard](https://sosthenea.github.io/DietView/dev/articles/explore-diets.md)
before opening R.

Working with seal scats, DNA detections or estimates from a mixing
model? Choose the [case
study](https://sosthenea.github.io/DietView/dev/articles/stomach-content-case-studies.md)
closest to your data.

## Using DietView

[Stable R package](https://sosthenea.github.io/DietView/) [Function
reference](https://sosthenea.github.io/DietView/dev/reference/index.md)
[Guides and
tutorials](https://sosthenea.github.io/DietView/dev/articles/index.md)
[Course
materials](https://sosthenea.github.io/DietView/dev/articles/training.md)
[Cite
DietView](https://sosthenea.github.io/DietView/dev/authors.html#citation)
[Release notes](https://sosthenea.github.io/DietView/dev/news/index.md)
[Ask a question](https://github.com/SostheneA/DietView/issues)

Install the development version

    if (!requireNamespace("pak", quietly = TRUE)) install.packages("pak")
    pak::pak("SostheneA/DietView@DietView_dev")

## Methods and further reading

Which prey matters most? In the [Gulf of St. Lawrence
survey](https://sosthenea.github.io/DietView/dev/reference/sgsl_diet.md),
researchers found mysid shrimp in 941 cod stomachs and Atlantic herring
in just 31. Yet the herring accounted for more than three times as much
prey mass. The [guide to diet
measures](https://sosthenea.github.io/DietView/dev/articles/diet-metrics.md)
explains how to choose between occurrence and mass.

For DNA data, see [Deagle et
al. (2019)](https://doi.org/10.1111/mec.14734) on interpreting read
counts and the [redfish
study](https://sosthenea.github.io/DietView/dev/articles/case-study-redfish-methods.md)
comparing DNA and visual identification. For other methods, check [which
measures your data
support](https://sosthenea.github.io/DietView/dev/articles/reporting-by-data-type.md).

To verify a calculation, follow the [ICES
benchmark](https://sosthenea.github.io/DietView/dev/articles/stomach-content-validation.md).
When reporting your analysis, cite the original data and [the version of
DietView you
used](https://sosthenea.github.io/DietView/dev/authors.html#citation).
