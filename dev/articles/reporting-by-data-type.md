# Choosing a DietView workflow: data types, estimands and reporting

## Start with the *observation*, not the plotting function

Choosing the appropriate DietView workflow begins with the observation.
A stomach record, a DNA detection in a scat and an otolith in a pellet
all describe what a predator ate, but they measure different things,
even when they can be organised in the same taxonomic table. Define the
sampling unit, measured quantity, treatment of missing observations and
scientific question before choosing a summary or figure. Descriptive
composition alone does not estimate consumed biomass or a population
total.

The case studies below show these decisions in practice, from sample
inventories and taxonomic assignments to measures, figures, exports and
reporting limitations.

## Select an end-to-end case study

| Your data | Full worked example | What you can describe |
|----|----|----|
| Prey in dissected stomachs | [Real ICES stomach survey](https://sosthenea.github.io/DietView/dev/articles/case-study-ices.md) | Records, prey numbers, mass, %FO, digestion and hierarchical identification |
| The same stomachs examined by eye and by DNA | [Real northern Gulf redfish](https://sosthenea.github.io/DietView/dev/articles/case-study-redfish-methods.md) | Read cleaning with a logged filter, sensitivity to the read threshold, paired detections and shares by method |
| Real DNA detections in scats | [Real Salish Sea harbour seal DNA](https://sosthenea.github.io/DietView/dev/articles/case-study-dna-seals.md) | DNA detection, mean sample RRA, laboratory/seasonal strata and classification resolution |
| Raw ASV/OTU by sample table | [ASV → taxon → RRA](https://sosthenea.github.io/DietView/dev/articles/case-study-asv-pipeline.md) | Reads per sequence, taxon assignments, pooled reads versus mean RRA; fully simulated |
| Pellets, regurgitates, morphological scat remains | [Morphological remains](https://sosthenea.github.io/DietView/dev/articles/case-study-morphological-remains.md) | Recovered prey records, defensibly estimated individuals and sample detection; fully simulated |

For the needs documented in published diet studies, and what DietView
does not do, see [Which diet question, which DietView
tool](https://sosthenea.github.io/DietView/dev/articles/diet-methods-needs.md).
For the foundations see [Getting
started](https://sosthenea.github.io/DietView/dev/articles/getting-started.md)
and the [data
model](https://sosthenea.github.io/DietView/dev/articles/data-model.md).
For alternative lineage formats see [Beyond
stomachs](https://sosthenea.github.io/DietView/dev/articles/other-data.md).

## Variables and measures: a crosswalk

| Question | DietView output | Denominator / unit | Important caveat |
|----|----|----|----|
| What share of prey **records** is in this taxon? | `dv_rank_table(dv_tree(prep), rank)$pct_occ` | All included records at that rank | Not classical %FO; multiple records may occur in one sample |
| What proportion of units detect this taxon? | `dv_foodweb(prep, rank)$pct_fo` | Unique units with at least one record | In DNA, detection ≠ feeding probability |
| What share of estimated **individuals**? | `dv_tree(prep, currency = "numbers")` then `pct_occ` | Sum of the declared integer `count` | Do not supply fragments, ASV reads or arbitrary scores as individuals |
| What share of measured **mass**? | `pct_w` with `weight_type = "mass"` | Sum of the specified grams or kg | Recovered mass ≠ consumed biomass |
| What share of pooled sequence reads? | `pct_w` with `weight_type = "reads"` | All reads in the prepared records | High-depth libraries dominate |
| What is the mean normalized DNA signal? | `pct_w` with `weight_type = "rra"` | Sample-level proportions normalized to one, then pooled | Same weight per represented read-positive sample, not a biomass estimate; separate failed assays |
| How finely is material identified? | `dv_resolution(prep)` | Record/quantity shares by finest rank | Resolution reflects methods, references and preservation |

**Terminology.** Some function argument and return-column names still
say `stomach` even when the unit is a scat, a pellet or a regurgitate:
there it means the **declared sampling unit** of one predator. Set
`unit_label` to display the correct noun, and label scientific tables
with the actual unit. DietView describes predator-prey links: every
record must be a prey taxon found in the sampling unit of an identified
predator.

## Interpreting percentages

**1. Always state the currency.** A within-rank percentage may be based
on record counts, individual counts, wet weight, pooled reads or
within-sample normalized RRA. All may be visually represented by a
sunburst but do not estimate the same ecological quantity.

**2. Always state the denominator.** The taxonomic tree partitions all
included observations at each rank, including unknown nodes; its shares
add to 100% by rank. %FO is the fraction of *sampling units containing*
a taxon; it generally does **not** add to 100% across taxa. DietView
takes it over the units with at least one record; report the number of
units examined next to it.

**3. Unidentified does not mean absent.** A material identified only as
a fish remains in the denominator. A DNA read unassigned to species must
not be quietly given the most likely species label. NA ranks and lineage
gaps have different meanings;
[`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md)
distinguishes them where possible.

## Minimum information for a publication-quality application

A DietView application should archive the sampling unit and sampling
frame, including evidence distinguishing true zeros, excluded samples
and failed assays; exact input and exclusion rules, taxonomic
identifiers and authority/version, quantity units, zero/unknown
handling, declared currency and %FO denominator, sample size by group,
package version, R session information and reproducible code. For DNA
work add library preparation, marker, primers, pipeline, controls, read
filtering, batch and detection thresholds. For morphological remains add
the basis for counts, preservation and digestion bias.

Present uncertainty appropriate to the **independent sampling unit**: a
stomach or scat may be correlated with others from the same predator,
haul or site. A sunburst is a **descriptive** visualization and does not
provide confidence intervals, hypothesis tests, causal inference or a
study design.

## A small self-contained selection example

``` r

library(DietView)
workflow <- data.frame(
  example = c("sGSL stomach", "Seal scat DNA", "Raptor pellet"),
  unit = c("stomach", "scat", "pellet"),
  quantity = c("prey mass + individuals", "reads/RRA", "individuals"),
  taxonomy = c("frozen WoRMS", "pipeline lineage", "validated columns")
)
workflow
#>         example    unit                quantity          taxonomy
#> 1  sGSL stomach stomach prey mass + individuals      frozen WoRMS
#> 2 Seal scat DNA    scat               reads/RRA  pipeline lineage
#> 3 Raptor pellet  pellet             individuals validated columns
```

Use
[`dv_spec()`](https://sosthenea.github.io/DietView/dev/reference/dv_spec.md)
to state those mappings in code, then
[`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md)
to check them. Contributions estimated by an isotope or fatty-acid
mixing model are read with `weight_type = "estimated"`; the DietView
hierarchy then only groups the sources, and is not a substitute for the
original model and its uncertainty.

**Further reading:** Deagle et al. (2019), *Molecular Ecology*
28:391–406; Thomas et al. (2022), *Scientific Data* 9:68; ICES Stomach
Content Database.
