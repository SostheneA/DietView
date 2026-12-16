# Prey selectivity: diet against what is available

Compares the share of each prey in the diet (`r`) with its share in the
environment (`p`), given in a table of availability from an independent
survey (trawl, grab, plankton net...). Four indices:

- `ivlev`:

  Ivlev's electivity, `(r - p) / (r + p)`, from -1 to 1.

- `jacobs`:

  Jacobs' D, `(r - p) / (r + p - 2rp)`, from -1 to 1, less dependent on
  the prey's abundance than Ivlev's.

- `chesson`:

  Chesson's alpha (Manly's standardised selection ratio),
  `(r / p) / sum(r / p)`; random feeding gives `1 / m` for `m` prey.

- `strauss`:

  Strauss' linear index, `(r - p)`.

## Usage

``` r
dv_selectivity(
  prep,
  availability,
  rank = "family",
  by = NULL,
  currency = NULL,
  min_stomachs = 1,
  ci = FALSE,
  n_boot = 999,
  conf = 0.95,
  seed = NULL,
  boot_unit = NULL
)
```

## Arguments

- prep:

  A `dietview_prep` from
  [`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md).

- availability:

  A data.frame with a column named as `rank` (the prey taxon), a column
  `available` (abundance, biomass or proportion), and the `by` columns
  if availability differs between levels. `0` means the prey is known to
  be absent; `NA` means unknown, and the row is left out. Infinite or
  negative values are refused.

- rank:

  Taxonomic rank of the prey (default `"family"`).

- by:

  Optional column(s) to split each predator by (area, year, size
  class...).

- currency:

  Diet share: `"weight"`, `"number"` or `"records"`. Default: weight if
  present, otherwise counts, otherwise records.

- min_stomachs:

  Groups with fewer stomachs are dropped (default 1).

- ci:

  Add bootstrap percentile intervals `lo`, `hi` (default `FALSE`).
  Stomachs are resampled within each group, or the units of `boot_unit`.

- n_boot, conf, seed:

  Number of bootstrap replicates (default 999), interval level (0.95)
  and seed (none). The seed does not change the random stream of the
  session.

- boot_unit:

  Optional column of a coarser unit to resample instead of stomachs (a
  set or haul), for a cluster bootstrap when stomachs of one set are not
  independent.

## Value

A
[dv_result](https://sosthenea.github.io/DietView/dev/reference/dv_result.md):
the group columns, `prey`, `metric`, `estimate` (`lo`, `hi`), `r`, `p`,
`n_stomachs`, `diet_matched` (the % of the diet in `currency` that
belongs to prey of the availability table).

## Details

The indices compare two observed distributions; they do not by
themselves establish a preference. Stomach contents alone cannot give
selectivity: the availability must come from independent data supplied
by the user. Before reading the indices, check that the two tables match
in space (same area), time (same season), taxonomy (same rank, same
names) and quantity (abundance against counts, biomass against mass),
and that the survey catches the prey sizes the predator eats.

Selectivity is only as good as the availability table: the survey must
sample the prey the predator can reach, at the same place and time, and
at the same rank. Only the prey present in the availability table are
compared, and both `r` and `p` are rescaled to them; the share of the
diet left out is reported as `diet_matched`. Prey absent from the diet
get a diet share of 0. A prey recorded in the stomachs but never
measured in `currency` (no weight or count) is not absent from the diet:
its indices are `NA`, with a warning, as in
[`dv_composition()`](https://sosthenea.github.io/DietView/dev/reference/dv_composition.md).

A group that ate none of the prey of the table gets `NA` for every index
(its diet shares over the table are undefined), not -1: absence from the
stomachs is not shown to be avoidance. A prey eaten but recorded with
availability 0 makes Chesson's alpha `NA` for that group. Bootstrap
intervals resample the stomachs only: they carry no uncertainty of the
availability table.

## References

Ivlev V.S. (1961) Experimental ecology of the feeding of fishes. Yale
University Press.

Jacobs J. (1974) Quantitative measurement of food selection. Oecologia
14: 413-417.

Chesson J. (1978) Measuring preference in selective predation. Ecology
59: 211-215.

Strauss R.E. (1979) Reliability estimates for Ivlev's electivity index,
the forage ratio, and a proposed linear index of food selection.
Transactions of the American Fisheries Society 108: 344-352.

## Examples

``` r
phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]
dat <- dat[dat$predator_common == "Atlantic cod", ]
spec <- dv_spec(predator = "predator_common", stomach = "stomach_id",
                prey_id = "prey_aphia_id", prey_name = "prey_name",
                weight = "prey_weight_g")
prep <- dv_prepare(dat, spec, taxonomy = "table", lineage = sgsl_lineage,
                   verbose = FALSE)
# an invented availability table, for the example only
avail <- data.frame(class = c("Malacostraca", "Teleostei", "Polychaeta", "Bivalvia"),
                    available = c(40, 20, 30, 10))
sel <- dv_selectivity(prep, avail, rank = "class")
sel[sel$metric == "jacobs", ]
#> <dv_result> Prey selectivity (Ivlev, Jacobs, Chesson, Strauss)
#>   rank: class | currency: weight | denominator: diet shares by weight and availability, both over the prey of the availability table
#>   ref: Ivlev 1961; Jacobs 1974; Chesson 1978; Strauss 1979
#>   predator_common         prey metric estimate       r   p diet_matched
#> 5    Atlantic cod     Bivalvia jacobs -0.61010 0.02620 0.1        96.82
#> 6    Atlantic cod Malacostraca jacobs  0.01511 0.40730 0.4        96.82
#> 7    Atlantic cod   Polychaeta jacobs -0.87290 0.02825 0.3        96.82
#> 8    Atlantic cod    Teleostei jacobs  0.64680 0.53830 0.2        96.82
#>   n_stomachs
#> 5       2539
#> 6       2539
#> 7       2539
#> 8       2539
```
