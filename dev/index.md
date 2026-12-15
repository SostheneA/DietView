# DietView

# DietView

DietView is an open-source R package for studying what predators eat.
You can use it to describe a diet, compare predators and see how much of
the picture changes when you group prey by family instead of species.

## What can you learn from a diet sample?

1.  **Which prey are most common?** A prey species may turn up in many
    stomachs yet account for little of the total mass. Compare both
    measures in the [stomach content
    study](https://sosthenea.github.io/DietView/dev/articles/stomach-content-analysis.md).
2.  **How similar are two diets?** Choose a taxonomic rank and a measure
    that both groups share, then [calculate diet
    overlap](https://sosthenea.github.io/DietView/dev/reference/dv_overlap.md).
3.  **What does each method pick up?** See what researchers found when
    they examined the same [redfish stomachs by eye and with DNA
    metabarcoding](https://sosthenea.github.io/DietView/dev/articles/case-study-redfish-methods.md).

The [six case
studies](https://sosthenea.github.io/DietView/dev/articles/stomach-content-case-studies.md)
also cover prey remains and diet estimates from stable isotope and fatty
acid models. The [guide to
measurements](https://sosthenea.github.io/DietView/dev/articles/reporting-by-data-type.md)
explains which comparisons each data type supports.

## Getting started

Install the development version in R

    if (!requireNamespace("pak", quietly = TRUE)) install.packages("pak")
    pak::pak("SostheneA/DietView@DietView_dev")

Try [your first
analysis](https://sosthenea.github.io/DietView/dev/articles/getting-started.md)
with stomach records from the southern Gulf of St. Lawrence or explore
the [interactive
dashboards](https://sosthenea.github.io/DietView/dev/articles/explore-diets.md)
without opening R. For hands-on practice, the [DietView
course](https://sosthenea.github.io/DietView/dev/articles/training.md)
includes exercises and worked solutions.

## Using DietView in your research

Read about the [methods and
validation](https://sosthenea.github.io/DietView/dev/articles/science.md)
and [cite the version you
used](https://sosthenea.github.io/DietView/dev/authors.html#citation).
If a result looks wrong, please [open an issue on
GitHub](https://github.com/SostheneA/DietView/issues) with a small
example we can run.
