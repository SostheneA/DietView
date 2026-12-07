# Index of relative importance (%IRI) and prey-specific %PSIRI

The composite importance indices of the diet literature, by predator
(and optionally by covariate), at one rank.

## Usage

``` r
dv_iri(prep, rank = "species", by = NULL, include_na = TRUE)
```

## Arguments

- prep:

  A `dietview_prep` from
  [`dv_prepare()`](https://sosthenea.github.io/DietView/reference/dv_prepare.md).

- rank:

  The rank of the prey (default `"species"`, the usual resolution of
  these indices; coarser ranks give fewer, larger categories).

- by:

  Optional covariate column(s): one diet per predator and level (for
  example `"period"`).

- include_na:

  Keep the unidentified material as an `"NA"` prey.

## Value

A data.frame with the predator column, the `by` column(s), `taxon`,
`pct_n`, `pct_w`, `pct_fo`, `iri`, `pct_iri`, `pn`, `pw` and
`pct_psiri`, sorted by decreasing %IRI within each group.

## Details

- %IRI (Pinkas et al. 1971; Cortés 1997): IRI = %FO x (%N + %W) for each
  prey, then expressed as a percentage of the sum of IRI over prey.

- %PSIRI (Brown et al. 2012): %PSIRI = FO x (%PN + %PW) / 2, with FO the
  proportion of stomachs holding the prey, and %PN and %PW its
  prey-specific abundances: the mean, over the stomachs holding the
  prey, of its share of the numbers and of the weight of each stomach.
  %PSIRI sums to 100 over prey and, unlike %IRI, is additive across
  ranks.

Both indices mix currencies (occurrence, numbers, weight) that measure
different things, and both inherit their biases: numbers favour small
prey eaten in large numbers, weight favours large prey and slowly
digested remains. They are given because reviewers and older studies ask
for them; report the three currencies next to them
([`dv_foodweb()`](https://sosthenea.github.io/DietView/reference/dv_foodweb.md)
gives them).

Unidentified material is kept as an `"NA"` prey by default, as
everywhere in DietView. Without a `count` column in the spec, numbers
are prey records (each record counts one). Records with no count or no
weight contribute 0 to that currency. A stomach with no count (or no
weight) for any of its prey still counts among the stomachs holding each
of its prey, with a share of 0, so %PSIRI then sums to less than 100:
the attribute `"psiri_sum"` gives the sum by group, and a warning names
the groups below 99. A group with no weight at all gets `NA` for %PW and
%IRI, with a warning.

## References

Pinkas, L., Oliphant, M. S., & Iverson, I. L. K. (1971). Food habits of
albacore, bluefin tuna, and bonito in California waters. *Fish
Bulletin*, 152, 1-105. Cortés, E. (1997). A critical review of methods
of studying fish feeding based on analysis of stomach contents.
*Canadian Journal of Fisheries and Aquatic Sciences*, 54, 726-738.
Brown, S. C., Bizzarro, J. J., Cailliet, G. M., & Ebert, D. A. (2012).
Breaking with tradition: redefining measures for diet description with a
case study of the Aleutian skate *Bathyraja aleutica*. *Environmental
Biology of Fishes*, 95, 3-20.

## Examples

``` r
phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]
dat <- dat[dat$predator_common == "White hake", ]
spec <- dv_spec(predator = "predator_common", stomach = "stomach_id",
                prey_id = "prey_aphia_id", prey_name = "prey_name",
                weight = "prey_weight_g", count = "prey_count")
prep <- dv_prepare(dat, spec, taxonomy = "table", lineage = sgsl_lineage,
                   verbose = FALSE)
ir <- dv_iri(prep, rank = "family")
#> Warning: 1 group(s) have a %PSIRI summing to less than 99 (lowest: White hake, 98.2): some stomachs have no count or no weight for any of their prey. See attr(, "psiri_sum").
head(ir[, c("taxon", "pct_fo", "pct_n", "pct_w", "pct_iri", "pct_psiri")])
#>          taxon    pct_fo     pct_n      pct_w    pct_iri pct_psiri
#> 1           NA 61.924686 33.726128 23.6612477 68.1752259 37.194642
#> 2   Pandalidae 28.870293  8.573751 20.7986428 16.2681038 19.451484
#> 3  Crangonidae 24.267782 19.463633  2.8547778 10.3905793 13.764822
#> 4 Euphausiidae  4.184100 18.447785  0.6249441  1.5309512  3.139333
#> 5   Gammaridae 15.481172  3.006908  0.2992783  0.9819232  3.983361
#> 6   Hyperiidae  8.158996  3.047542  0.3523645  0.5321696  3.673172
```
