# Declare how your columns map to DietView's roles

DietView never hard-codes column names. You describe your long table
once with `dv_spec()`, then pass the spec to every other function. One
row of the table must be one prey record in a stomach.

## Usage

``` r
dv_spec(
  predator,
  stomach,
  prey_name = NULL,
  prey_id = NULL,
  weight = NULL,
  count = NULL,
  digestion = NULL,
  covariates = character(0),
  ranks = c("kingdom", "phylum", "class", "order", "family", "genus", "species"),
  predator_latin = NULL,
  weight_type = c("mass", "reads", "rra", "proportion", "volume", "estimated"),
  unit_label = "stomach",
  merge_note = NULL,
  n_pooled = NULL,
  prey_size = NULL,
  prey_stage = NULL
)
```

## Arguments

- predator:

  Column with the predator name/species.

- stomach:

  Column with the stomach identifier (unit of occurrence). It must be
  unique across the whole table, not only within a predator.

- prey_name:

  Column with the prey latin name (used if `prey_id` is missing).

- prey_id:

  Column with the WoRMS AphiaID of the prey (preferred key).

- weight:

  Column with prey weight (for the weight currency). Optional.

- count:

  Column with the number of prey individuals. Optional. It is used only
  when an output is asked for the numbers currency
  (`currency = "numbers"` in
  [`dv_tree()`](https://sosthenea.github.io/DietView/dev/reference/dv_tree.md),
  [`dv_export_dashboard()`](https://sosthenea.github.io/DietView/dev/reference/dv_export_dashboard.md)
  and
  [`run_dietview()`](https://sosthenea.github.io/DietView/dev/reference/run_dietview.md));
  otherwise each record counts once.

- digestion:

  Column with the digestion level (enables digestion diagnostics).
  Optional.

- covariates:

  Character vector of covariate columns to allow as strata (e.g.
  `c("period", "year", "size_class")`).

- ranks:

  Taxonomic ranks to display, coarse to fine. Defaults to the seven
  flagship ranks kingdom..species. If your table already carries these
  columns, keep the default; otherwise they are filled by
  [`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md).

- predator_latin:

  Optional column with the predator Latin name, shown in italics under
  the common name on the cards of
  [`dv_export_dashboard()`](https://sosthenea.github.io/DietView/dev/reference/dv_export_dashboard.md).

- weight_type:

  What the `weight` column measures:

  - `"mass"` (default): prey mass; the weight views show %W;

  - `"reads"`: sequence reads (DNA metabarcoding); the weight views show
    the pooled share of all reads;

  - `"rra"`: sequence reads, turned into relative read abundance by
    [`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md):
    the reads of each sample (the `stomach` column) are divided by the
    sample total, so every sample weighs the same and the weight share
    at a rank is the mean RRA over samples (Deagle et al. 2019,
    Molecular Ecology 28: 391-406). The raw reads are kept and the
    proportions are added as a new column;

  - `"proportion"`: diet proportions computed by the user and taken as
    they are, never rescaled: for example the authors' own combination
    of two DNA markers, or proportions from which non-prey were removed.
    [`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md)
    only checks them: every value must lie in \[0, 1\], and the
    proportions of one sample should not sum to more than 1 (a warning
    lists the samples that do, beyond a rounding tolerance of 0.001).
    The weight share at a rank is the share of the summed proportions,
    which is the mean proportion over samples when each sample sums
    to 1. Say how they were made with `merge_note`.

  - `"volume"`: prey volume (ml by displacement, or points of a fullness
    scale). The share is reported as %V (`pct_volume`) and IRI keeps its
    original volumetric form (Pinkas et al. 1971);

  - `"estimated"`: diet contributions estimated upstream, typically by a
    stable-isotope or fatty-acid mixing model (one row per consumer, or
    per group, and source, with its contribution in \[0, 1\]; `stomach`
    is then the consumer or group). They are estimates, not prey
    observed in a gut. Mixing models (MixSIAR, QFASA) give every source
    a contribution above 0, down to 1e-11 or less, so whether a source
    is "present" would depend on an arbitrary threshold. Results built
    on presence are therefore not computed (%FO, %records, IRI, %PSIRI,
    richness, accumulation, turnover, Jaccard overlap, unweighted
    network metrics). Shares, diversity, overlap and weighted network
    metrics remain. Contributions must be complete and sum to 1 per unit
    (tolerance 0.001). Mixing models are not part of DietView, and their
    uncertainty is not carried over: keep it in extra columns;

  With reads or proportions, `stomach` is still the sampling unit (a
  stomach, a scat, a pellet, a sample); `count` and `digestion` are
  usually absent.

- unit_label:

  What one `stomach` is, for messages, the dashboard and the Shiny app:
  `"stomach"` (default), `"scat"`, `"pellet"`, `"sample"`... Give one
  word, or `c(singular, plural)` when the plural is not formed with an
  "s". Argument and column names (`stomachs =`, `min_stomachs`,
  `n_stomachs`) do not change.

- merge_note:

  Optional sentence saying how the weights were obtained, e.g.
  `"16S and COI combined; salmonids split by COI (Thomas et al. 2022)"`.
  It is printed with the prepared data, written at the top of the
  dashboard of
  [`dv_export_dashboard()`](https://sosthenea.github.io/DietView/dev/reference/dv_export_dashboard.md)
  and kept by the script of the Shiny app, so a reader knows where the
  shares come from.

- n_pooled:

  Optional column giving how many individual stomachs one `stomach`
  holds, for surveys that pool the stomachs of several fish of a set or
  length class into one sample (1 for a single stomach). The value must
  be a whole number \>= 1, the same on every record of a sample (a value
  that changes within a sample is an error: correct the data). DietView
  keeps the pool as its sampling unit: %FO is then the percentage of
  samples, not of individual stomachs, because a prey found in a pool
  says nothing of how many of its stomachs held it.
  [`dv_summary()`](https://sosthenea.github.io/DietView/dev/reference/dv_summary.md)
  reports `n_individuals` (the stomachs the samples hold), and the
  weight and count shares are not affected.

- prey_size:

  Optional column with the size of each prey item (length or mass, one
  value per record; for a record of several prey, their mean size). Used
  by
  [`dv_prey_size()`](https://sosthenea.github.io/DietView/dev/reference/dv_prey_size.md).
  Values must be \> 0; NA means not measured.

- prey_stage:

  Optional column with the life stage of the prey (egg, larva, juvenile,
  adult...). `dv_composition(by_stage = TRUE)` then splits each prey
  taxon by stage.

## Value

An object of class `dietview_spec`.

## Examples

``` r
# the column roles of the public ICES data (see ?ices_diet)
spec <- dv_spec(
  predator       = "predator_common",
  predator_latin = "predator_latin",
  stomach        = "stomach_id",
  prey_id        = "prey_aphia_id",
  prey_name      = "prey_name",
  weight         = "prey_weight_g",
  count          = "prey_count",
  digestion      = "digestion_label",
  covariates     = c("region", "year", "quarter")
)
spec$ranks
#> [1] "kingdom" "phylum"  "class"   "order"   "family"  "genus"   "species"
```
