# Prepare a diet table for DietView (validate + add taxa)

Validates the long table with
[`dv_validate()`](https://sosthenea.github.io/DietView/dev/reference/dv_validate.md)
and attaches the taxonomic lineage for the declared ranks. The taxonomy
can come from:

- `"columns"` - the rank columns are already in `data`;

- `"worms"` - fetch the lineage from WoRMS by AphiaID/name (marine prey;
  see
  [`dv_taxonomy_worms()`](https://sosthenea.github.io/DietView/dev/reference/dv_taxonomy_worms.md));

- `"gbif"` - fetch the lineage from the GBIF Backbone Taxonomy by GBIF
  taxon key/name (all kingdoms, terrestrial and freshwater prey; a
  frozen checklist, see
  [`dv_taxonomy_gbif()`](https://sosthenea.github.io/DietView/dev/reference/dv_taxonomy_gbif.md));

- `"table"` - join a lineage table you supply via `lineage`;

- `"auto"` - use columns if present, else `lineage` if given, else
  WoRMS.

Ranks that cannot be resolved are kept as `NA` and later shown as an
explicit unidentified category below the deepest identified rank; it is
never dropped.

## Usage

``` r
dv_prepare(
  data,
  spec,
  taxonomy = c("auto", "columns", "worms", "gbif", "table"),
  lineage = NULL,
  fuzzy = TRUE,
  marine_only = TRUE,
  cache_dir = tools::R_user_dir("DietView", "cache"),
  cache_max_age = 180,
  strict_covariates = TRUE,
  gaps = c("label", "keep"),
  verbose = TRUE,
  kingdom = NULL,
  empty = NULL,
  exclude = NULL
)
```

## Arguments

- data:

  A data.frame (the long diet table).

- spec:

  A `dietview_spec` from
  [`dv_spec()`](https://sosthenea.github.io/DietView/dev/reference/dv_spec.md).

- taxonomy:

  One of "auto", "columns", "worms", "gbif", "table". `"auto"` never
  picks `"gbif"`: ask for it explicitly.

- lineage:

  For `taxonomy = "table"`: a data.frame with a key column (`prey_id` or
  `prey_name`, matching your spec) plus one column per rank.

- fuzzy:

  For `taxonomy = "worms"` or `"gbif"`: when the exact name fails, try
  fuzzy matching (WoRMS TAXAMATCH, or GBIF fuzzy matching; default
  `TRUE`). Fuzzy hits are flagged, never silent: review them with
  [`dv_taxonomy_report()`](https://sosthenea.github.io/DietView/dev/reference/dv_taxonomy_report.md).

- marine_only:

  For `taxonomy = "worms"`: restrict name matching to marine taxa
  (default `TRUE`). Set `FALSE` for freshwater or terrestrial prey; for
  diets that are mostly non-marine, `taxonomy = "gbif"` is usually the
  better source.

- cache_dir:

  Cache directory for the WoRMS and GBIF paths. `NULL` disables caching.

- cache_max_age:

  For the WoRMS and GBIF paths: cached lookups older than this many days
  are fetched again (default 180). See
  [`dv_taxonomy_worms()`](https://sosthenea.github.io/DietView/dev/reference/dv_taxonomy_worms.md).

- strict_covariates:

  Passed to
  [`dv_validate()`](https://sosthenea.github.io/DietView/dev/reference/dv_validate.md):
  if `TRUE` (default) a declared covariate missing from `data` is an
  error; if `FALSE` it is dropped from the returned spec with a warning.

- gaps:

  How to show a rank that has no taxon in the lineage between two
  identified ranks: `"label"` (default) fills it with
  `"<ancestor> (no <rank>)"`, e.g. `"Polychaeta (no order)"`; `"keep"`
  leaves it `NA`, so its records sit under the unidentified node of that
  rank.

- verbose:

  Print progress and the validation summary.

- kingdom:

  For `taxonomy = "gbif"`: an optional kingdom hint, e.g. `"Animalia"`.
  See
  [`dv_taxonomy_gbif()`](https://sosthenea.github.io/DietView/dev/reference/dv_taxonomy_gbif.md).

- empty:

  Marks the empty stomachs, so they are not read as a prey. Either the
  label(s) that the prey name column uses for an empty stomach (e.g.
  `"Empty"`; matched without regard to case or surrounding spaces), or
  the name of a logical column of `data` that is `TRUE` on the row
  standing for an empty stomach. Those rows are taken out of `data` and
  kept in `prep$empty`, one row per empty stomach, so the diet shares
  and the %FO are computed over the stomachs that held food, and
  [`dv_summary()`](https://sosthenea.github.io/DietView/dev/reference/dv_summary.md)
  reports `n_empty` and `pct_empty`. A stomach with both an empty row
  and prey records keeps its prey records, with a warning. With
  `empty = NULL` (default) nothing is set aside, and a warning is given
  if the prey names contain "empty".

- exclude:

  Items that are not food, to take out before any share is computed:
  stones, plastic, bait, "Gut everted", parasites ("Trematoda",
  "Nematoda", "Hirudinella")... Each value is matched, without regard to
  case, against the prey name and every rank column once the taxonomy is
  attached, so a whole class or phylum can be named. The removed records
  are counted in `prep$excluded`; a stomach left with nothing is kept
  apart from the stomachs observed empty (`prep$empty`, with
  `reason = "only excluded items"`; see
  [`dv_summary()`](https://sosthenea.github.io/DietView/dev/reference/dv_summary.md)).
  Exclusion comes before the reads are turned into RRA.

## Value

An object of class `dietview_prep`: a list with `data`, `spec` (minus
any dropped covariates), `ranks`, `taxonomy_source` (the taxonomy path
actually used), `taxonomy_log`, `empty` (the empty stomachs, or `NULL`),
`excluded` (the records removed by `exclude`, per matched value, or
`NULL`) and `zero_removed` (the rows with reads or proportions of 0
removed as non-detections). When `taxonomy = "worms"` or `"gbif"`,
`taxonomy_log` is the per-prey provenance table, with the attributes
`retrieved` (time of the run), `source` (`"WoRMS"` or `"GBIF Backbone"`)
and, for WoRMS, `worrms_version`; otherwise it is `NULL`. Its ID column
is `aphia_used` for WoRMS and `gbif_key` for GBIF. The attribute
`lineage_gaps` is a named integer vector: the number of records whose
rank was filled as a lineage gap, per rank, and `lineage_completed` the
number of missing ancestors filled from the other records of the same
taxon, per rank.

## Details

With `taxonomy = "worms"` or `"gbif"`, each record is keyed by its
AphiaID (or GBIF taxon key) when it has one and by its own prey name
otherwise, so records without an AphiaID never share a lineage by
accident. Records with neither key stay fully unidentified, with a
warning.

Some groups have no taxon at a rank in WoRMS: several polychaete
families have no order, lancelets have no order and Priapulida have no
class. A record identified below such a rank would otherwise sit under
an `"NA"` node there and look unidentified. With `gaps = "label"` (the
default) that empty rank is filled with
`"<nearest named ancestor> (no <rank>)"`, e.g. `"Polychaeta (no order)"`
above Opheliidae; the sunburst draws it gray, not white, and its records
no longer inflate the unidentified share of that rank. Only ranks with
an identified rank below them are filled: a record identified to class
and no further keeps `NA` at order, family, genus and species, because
it is truly unidentified there. The number of filled cells per rank is
stored in the attribute `lineage_gaps`.

With `taxonomy = "table"`, the lineage table must hold each key once (a
duplicated key is an error), and prey keys absent from the table are
reported with a warning before their records are treated as fully
unidentified.

One taxon keeps one lineage: when a record names a taxon (say the family
Gadidae) but lacks one of its ancestors (the phylum), and every other
record of that taxon that has this rank agrees on one value, the missing
ancestor is filled with it, so the taxon is not split into two in tables
and figures. A taxon whose records disagree (a true homonym, or an error
to check with
[`dv_check_lineage()`](https://sosthenea.github.io/DietView/dev/reference/dv_check_lineage.md))
is left as it is. The number of cells filled per rank is stored in the
attribute `lineage_completed`.

## Zeros and missing values

A missing weight or count (`NA`) means "not measured", never 0: every
share in weight or number is a share of the measured records, and a prey
never measured in a group gets `NA`, not 0 (see
[`dv_composition()`](https://sosthenea.github.io/DietView/dev/reference/dv_composition.md)).
With `weight_type = "reads"`, `"rra"` or `"proportion"`, a value of 0 is
a taxon that was not detected in the sample: those rows are removed
before anything is computed (`prep$zero_removed` counts them), so they
do not count as detections in %FO, links or overlaps, and a sample left
with no detection is set aside in `prep$empty`
(`reason = "no detection"`). With `weight_type = "estimated"`, zeros are
kept (a source the model rejected), a missing contribution or a consumer
whose contributions are all 0 is an error, and a consumer whose
contributions sum to less than 0.99 gets a warning.

## Examples

``` r
# the standard set-up: public ICES data, non-food items and nematodes dropped
phylum <- ices_lineage$phylum[match(ices_diet$prey_aphia_id, ices_lineage$prey_aphia_id)]
dat <- ices_diet[ices_diet$item_type != "non_food" & !phylum %in% "Nematoda", ]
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
prep <- dv_prepare(dat, spec, taxonomy = "table", lineage = ices_lineage,
                   verbose = FALSE)
prep
#> <dietview_prep>
#>   records   : 8530 
#>   stomachs  : 4222 
#>   predators : 22 
#>   ranks     : kingdom > phylum > class > order > family > genus > species 
#>   covariates: region, year, quarter 
#>   source    : table 
if (FALSE) { # \dontrun{
# online: resolve prey against WoRMS (needs 'worrms' + internet)
prep_worms <- dv_prepare(dat, spec, taxonomy = "worms")
} # }
```
