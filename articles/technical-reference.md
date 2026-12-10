# DietView technical reference

This guide describes the architecture, data structures and exported
functions of DietView. It complements the journal article and the
[function
reference](https://sosthenea.github.io/DietView/reference/index.md) by
explaining how the main components fit together and why particular
design choices were made.

## What DietView is

DietView takes a long table of stomach contents, with one record for
each prey taxon found in a stomach. The table identifies the predator,
the stomach, the prey and any measured quantity or covariates. DietView
uses this information to build interactive sunbursts showing the
taxonomic composition of the diet and to describe predator-prey
relationships. The input table carries *no taxonomy*: DietView adds the
seven flagship Linnaean ranks (kingdom to species) itself, from WoRMS,
rank columns already in the data, or a lineage table you supply. From
that single input it produces per-taxon importance in two currencies, an
explicit “NA” category for unidentified prey, covariate stratified
views, an identification-resolution diagnostic (by any grouping, and by
digestion stage), and three outputs (a Shiny explorer, a self-contained
HTML dashboard, and plain plotly figures).

## Design principles

**One input contract, spec-driven.** DietView never hard-codes column
names. You describe the roles of your columns once, with
[`dv_spec()`](https://sosthenea.github.io/DietView/reference/dv_spec.md),
and every other function reads that spec. This is what lets the same
code serve any survey.

**Taxonomy with documented provenance.** Prey are resolved using known
identifiers first, followed by exact names and, when requested,
approximate names. Unresolved records remain visible, and the matching
route is recorded. Fuzzy and homonym matches are flagged, and
[`dv_taxonomy_report()`](https://sosthenea.github.io/DietView/reference/dv_taxonomy_report.md)
surfaces exactly what needs a human eye. Unaccepted names are followed
to their valid taxon, and results are cached.
[`dv_check_lineage()`](https://sosthenea.github.io/DietView/reference/dv_check_lineage.md)
flags inconsistent lineages (a taxon under two parents, near-duplicate
spellings, a species outside its genus).

**The explicit-NA philosophy.** Where identification stops, DietView
keeps the deeper ranks as `NA` and renders them as an explicit “NA”
category (white). Two consequences: within-rank percentages still sum to
100 %, and identification gaps stay visible instead of being absorbed
into a functional grouping.

**Within-rank percentages.** Importance is the share of each node within
its own rank, so every rank sums to 100 % independently, including the
unidentified category. Each ring of the sunburst is its own complete
pie.

**Different measures.** Diet records, individual counts and measured
quantities answer different questions. A taxon can account for many
records without contributing much mass, so it is useful to compare
measures while stating their denominators. A `count` mode sizes segments
by distinct diet items.

**The roll-up invariant.** Aggregation is done at the finest rank and
rolled up, so a parent’s value equals the sum of its children; a unit
test guards it. The sunburst passes only the leaf values to plotly
(`branchvalues = "remainder"`, parents at 0), so the wedge sizes cannot
drift from the table.

**Consistent orientation for comparability.** Sunbursts use
`sort = FALSE` and a fixed start angle, preserving a shared ordering
convention across covariate cells. However, taxon angles and positions
can change with relative shares and represented taxa; comparison
requires a shared palette and the actual values.

**Self-contained, reproducible outputs.** The HTML dashboard embeds your
images as base64, never goes online, and can render a single
self-contained file; taxonomy can be frozen into a lineage table for a
fully offline run.

## Architecture and data flow

      raw long table  +  dv_spec()                 -> dietview_spec
            |
            v
      dv_prepare(data, spec, taxonomy=)            -> dietview_prep
         |   taxonomy: 'columns' | 'table' | 'worms' | 'auto'
            |
            v
      dv_build_tree(prep$data, ranks, weight/count) -> dietview_tree  (within-rank %)
            |
            +-------------------+--------------------+
            v                   v                    v
      dv_sunburst()      dv_rank_table()   dv_resolution() / dv_digestion_diagnostic()
      dv_export_dashboard() / run_dietview()
      dv_foodweb() / dv_overlap() / dv_size_diet()

Column roles are declared with
[`dv_spec()`](https://sosthenea.github.io/DietView/reference/dv_spec.md)
and checked with
[`dv_validate()`](https://sosthenea.github.io/DietView/reference/dv_validate.md).
[`dv_prepare()`](https://sosthenea.github.io/DietView/reference/dv_prepare.md)
attaches taxonomy; WoRMS, matching reports and lineage checks support
that step. Grouping variables (periods, length classes) are ordinary
columns made with [`cut()`](https://rdrr.io/r/base/cut.html), while
[`dv_build_tree()`](https://sosthenea.github.io/DietView/reference/dv_build_tree.md)
and
[`dv_rank_table()`](https://sosthenea.github.io/DietView/reference/dv_rank_table.md)
calculate summaries. Figures and interactive outputs use
[`dv_sunburst()`](https://sosthenea.github.io/DietView/reference/dv_sunburst.md),
[`dv_export_dashboard()`](https://sosthenea.github.io/DietView/reference/dv_export_dashboard.md)
or
[`run_dietview()`](https://sosthenea.github.io/DietView/reference/run_dietview.md).
Predator-prey relationships are described by
[`dv_foodweb()`](https://sosthenea.github.io/DietView/reference/dv_foodweb.md),
[`dv_overlap()`](https://sosthenea.github.io/DietView/reference/dv_overlap.md)
and
[`dv_size_diet()`](https://sosthenea.github.io/DietView/reference/dv_size_diet.md).
The remaining functions handle taxonomic resolution, digestion, sampling
summaries, aggregation and export.

## Data structures

**`dietview_spec`** (from
[`dv_spec()`](https://sosthenea.github.io/DietView/reference/dv_spec.md)):
the column-role mapping and display ranks, including `predator`,
`stomach`, `prey_name`/`prey_id`, `weight`, `count`, `digestion`,
`covariates`, `ranks` and `predator_latin`.

**`dietview_prep`** (from
[`dv_prepare()`](https://sosthenea.github.io/DietView/reference/dv_prepare.md)):
`data` (long table with rank columns attached), `spec`, `ranks`,
`taxonomy_source`, `taxonomy_log` (NULL unless taxonomy = `"worms"`; its
ID column is `aphia_used`). Its
[`print()`](https://rdrr.io/r/base/print.html) summarizes counts, ranks,
covariates, and the match breakdown.

**`dietview_tree`** (from
[`dv_build_tree()`](https://sosthenea.github.io/DietView/reference/dv_build_tree.md)):
one row per sunburst node, with `id`, `label`, `parent`, `rank`,
`value_item`, `value_occ`, `value_w`, `pct_occ`, `pct_w` (each rank’s
percentages sum to 100), with the attribute `currency`.

## Function reference (summary)

The complete per-argument reference lives on the [reference
index](https://sosthenea.github.io/DietView/reference/index.md). In
brief:

- **[`dv_spec()`](https://sosthenea.github.io/DietView/reference/dv_spec.md)**:
  declare column roles once; a defensive constructor that errors if no
  prey key is given.
- **[`dv_validate()`](https://sosthenea.github.io/DietView/reference/dv_validate.md)**:
  check a table against a spec; hard errors on missing required columns
  or negative quantities, warnings on what changes the figures
  (non-numeric weights, zero counts, stomach ids shared by predators).
- **[`dv_prepare()`](https://sosthenea.github.io/DietView/reference/dv_prepare.md)**:
  validate + attach lineage via `columns` / `table` / `worms` / `auto`;
  normalize “NA”/“” to real `NA`; label lineage gaps.
- **[`dv_taxonomy_worms()`](https://sosthenea.github.io/DietView/reference/dv_taxonomy_worms.md)**:
  resolve prey to WoRMS (id/exact/fuzzy/unresolved), follow unaccepted
  names to valid AphiaID, cache, log provenance.
- **[`dv_taxonomy_report()`](https://sosthenea.github.io/DietView/reference/dv_taxonomy_report.md)**:
  return the matches to review (fuzzy, homonyms, unresolved, synonyms),
  sorted by records affected; optional CSV.
- **[`dv_build_tree()`](https://sosthenea.github.io/DietView/reference/dv_build_tree.md)**:
  the metrics core: roll leaves up rank by rank, guarantee the total
  invariant, compute within-rank shares in both currencies.
- **[`dv_rank_table()`](https://sosthenea.github.io/DietView/reference/dv_rank_table.md)**:
  the sorted importance table for one rank, NA included.
- **[`dv_sunburst()`](https://sosthenea.github.io/DietView/reference/dv_sunburst.md)**:
  render the multi-rank sunburst; fixed orientation, currency-dependent
  sizing and hover.
- **[`dv_palette()`](https://sosthenea.github.io/DietView/reference/dv_palette.md)**:
  the default colors: one flat d3 color per taxon label, assigned in
  sorted order so it is stable; NA forced white, lineage gaps light
  gray.
- **[`dv_foodweb()`](https://sosthenea.github.io/DietView/reference/dv_foodweb.md)**:
  predator (x covariate) x prey at one rank, with %FO over the group’s
  stomachs and the shares of records, individuals and weight; long table
  or matrix.
  **[`dv_overlap()`](https://sosthenea.github.io/DietView/reference/dv_overlap.md)**:
  Schoener or Pianka overlap between the rows of that table (predators,
  or strata of one predator), unidentified material left out by default.
  **[`dv_size_diet()`](https://sosthenea.github.io/DietView/reference/dv_size_diet.md)**:
  the same table by size class, ordered by the numbers in the labels,
  drawn as stacked bars.
- **[`dv_resolution()`](https://sosthenea.github.io/DietView/reference/dv_resolution.md)**:
  finest-resolved-rank shares of records and weight (via a `max.col`
  trick), overall or by any grouping columns; needs no digestion column.
- **[`dv_digestion_diagnostic()`](https://sosthenea.github.io/DietView/reference/dv_digestion_diagnostic.md)**:
  the same by digestion level, optionally crossed with a covariate.
- **[`dv_export_dashboard()`](https://sosthenea.github.io/DietView/reference/dv_export_dashboard.md)**:
  assemble and render the self-contained dashboard (searchable cards +
  per-predator tabs, up to three bands).
- **[`dv_species_card_assets()`](https://sosthenea.github.io/DietView/reference/dv_species_card_assets.md)**:
  the photo, description and credit of a predator card: a local file, or
  an openly licensed photo from iNaturalist or Wikipedia / Wikimedia
  Commons, embedded as base64 with its author and license.
- **[`run_dietview()`](https://sosthenea.github.io/DietView/reference/run_dietview.md)**:
  the interactive Shiny explorer; its Reproduce tab writes an R script
  that rebuilds the current view.
- **[`dv_summary()`](https://sosthenea.github.io/DietView/reference/dv_summary.md)**:
  sample structure per predator (stomachs, records, taxa, weight, and
  the share of records with a measured weight or count).
- **[`dv_aggregate_rare_prey()`](https://sosthenea.github.io/DietView/reference/dv_aggregate_rare_prey.md)**:
  merge rare prey up their lineage until every category reaches a stated
  number of stomachs.
  **[`dv_diet_matrix()`](https://sosthenea.github.io/DietView/reference/dv_diet_matrix.md)**:
  stomach x prey matrix for multivariate analysis.
  **[`dv_check_lineage()`](https://sosthenea.github.io/DietView/reference/dv_check_lineage.md)**:
  flag inconsistent lineages (multiple parents, near-duplicate names,
  genus mismatches).
  **[`dv_clear_cache()`](https://sosthenea.github.io/DietView/reference/dv_clear_cache.md)**:
  empty the taxonomy cache.
- **`print.dietview_prep()`**: compact console summary.

### The metrics core, in detail

[`dv_build_tree()`](https://sosthenea.github.io/DietView/reference/dv_build_tree.md)
carries three quantities through the tree: `value_item` (distinct
items), `value_occ` (occurrence), `value_w` (weight). Missing ranks are
filled with the explicit “NA” string so they become real nodes. Records
are summarized at the finest rank into leaves, then the function loops
from the coarsest rank inward, grouping leaves by the prefix of ranks
and summing:

``` r

lvl <- lapply(seq_along(ranks), function(i) {
  cols_i <- ranks[seq_len(i)]
  g <- summarise(group_by(leaves, across(all_of(cols_i))),
                 value_item = sum(value_item),
                 value_occ  = sum(occ),
                 value_w    = sum(w))
  g$id     <- do.call(paste, c(g[cols_i], sep = '|'))
  g$parent <- if (i == 1) '' else do.call(paste, c(g[cols_i[-i]], sep = '|'))
  g$rank   <- rank_labels[i]
  g
})
```

Because each level is a roll-up of the same leaves, a parent’s value
equals the sum of its children (the total invariant). Within each rank,
the occurrence and weight totals become the denominator, so `pct_occ`
and `pct_w` give each node’s share within its rank.

### The sunburst call

``` r

plot_ly(tree, ids = ~id, labels = ~label, parents = ~parent, values = size_vals,
        type = 'sunburst', branchvalues = 'remainder', sort = FALSE, rotation = rotation,
        textinfo = 'text', text = ~text,   # blank on unidentified ("NA") wedges
        hovertext = ~hovertext, hovertemplate = '%{hovertext}<extra></extra>',
        marker = list(colors = ~color))
```

`branchvalues = "remainder"` reflects the implemented **leaf-only**
plotting strategy: the non-zero values are supplied at terminal nodes,
while the parents’ supplied values are zero and Plotly rolls the leaves
up. Using `branchvalues = "total"` in this example would not describe
the actual call. `sort = FALSE` and a fixed `rotation` maintain the
ordering convention and starting angle across panels, but **do not**
guarantee identical taxon wedge positions when compositions differ. Use
consistent colors and values.

### The resolution trick

For each record, the finest resolved rank is found by multiplying a
logical matrix of “rank is a real taxon” (non-NA and not a lineage-gap
label) by the rank position and taking `max.col(..., ties = 'last')`;
records with no resolved rank become “Unresolved”. Grouping by any
columns
([`dv_resolution()`](https://sosthenea.github.io/DietView/reference/dv_resolution.md))
or by digestion level
([`dv_digestion_diagnostic()`](https://sosthenea.github.io/DietView/reference/dv_digestion_diagnostic.md))
then gives record and weight shares within each group: where digestion,
or the analyst, stops separating taxa.

## Internal helpers and constants

`.DV_RANKS` (default kingdom..species), `.DV_D3` (the d3 category-20
palette), `.dv_titlecase()` / `.dv_slugify()` (display and file-name
formatting), `.dv_fill_na()` (the explicit-NA conversion),
`.dv_empty_tree()` (typed empty tree), `.dv_pct_fmt()` (hover
formatting), `.dv_wlabels()` (labels of the weight views),
`.dv_resolution_table()` (the resolution core), `.dv_image_uri()` (an
image as a base64 data URI), `dv_script()` (the Shiny app’s reproducible
script), and the dashboard pieces `.dv_head_tags()`, `.dv_home()`,
`.dv_render()`.

## Bundled data and the input contract

One row = one prey record in one stomach; free column names mapped via
[`dv_spec()`](https://sosthenea.github.io/DietView/reference/dv_spec.md).
The package ships four kinds of data.

**The southern Gulf of St. Lawrence datasets** (`data/`, lazy-loaded;
documented in
[`?sgsl_diet`](https://sosthenea.github.io/DietView/reference/sgsl_diet.md)),
the data of most vignettes and articles. They are the stomach contents
of the September bottom-trawl survey of Fisheries and Oceans Canada, as
compiled for the CADI diet explorer, and are built by
`data-raw/sgsl_data.R`.

| Dataset | Rows | Content |
|----|----|----|
| `sgsl_diet` | 42,126 prey records | 15,854 stomachs of 40 predators, 2004-2006 and 2018-2019; prey AphiaID and name, `item_type` (prey / eggs_larvae / plants_algae), digestion level 1-4 and label, count, prey weight, set, date, position, depth, bottom temperature, area, predator length, estimated predator weight and size class |
| `sgsl_lineage` | 321 AphiaIDs | the frozen WoRMS lineage (kingdom to species, plus `scientific_name` and `worms_rank`), keyed by `prey_aphia_id` |

Only stomachs with at least one prey were kept, so these data have no
empty stomachs. The standard set-up drops plants, algae and
foraminifera, and nematodes:

``` r

phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]
spec <- dv_spec(predator = "predator_common", predator_latin = "predator_latin",
                stomach = "stomach_id", prey_id = "prey_aphia_id",
                prey_name = "prey_name", weight = "prey_weight_g",
                count = "prey_count", digestion = "digestion_label",
                covariates = c("period", "size_class", "area"))
prep <- dv_prepare(dat, spec, taxonomy = "table", lineage = sgsl_lineage,
                   verbose = FALSE)
```

**The ICES datasets** (`data/`, lazy-loaded; documented in
[`?ices_diet`](https://sosthenea.github.io/DietView/reference/ices_diet.md)),
the data of the ICES case study. They are a public extract of the ICES
Stomach Content Database (ICES, Copenhagen), distributed with the R
package stomachr (Lindmark 2026), and built by `data-raw/ices_data.R`.

| Dataset | Rows | Content |
|----|----|----|
| `ices_diet` | 9,639 prey records | 4,231 stomachs of 22 predators, North Sea, Skagerrak-Kattegat and Baltic Sea, 2020-2024; prey AphiaID and name, `item_type` (prey / unidentified / non_food), digestion code and label, count, weight, length, haul, date, position, region, predator length and weight |
| `ices_lineage` | 461 AphiaIDs | the frozen WoRMS lineage (kingdom to species, plus `scientific_name` and `worms_rank`), keyed by `prey_aphia_id` for `taxonomy = "table"` |

The data are kept close to the ICES export: prey identified to very
uneven depth, 1,553 records of unidentified material, 67 non-food items
and about 1,000 nematode records (mostly parasites) kept for the analyst
to decide on, and digestion stage missing for many records. The
digestion labels are inferred from the older ICES format. The standard
set-up used throughout the ICES examples drops non-food items and
nematodes:

``` r

phylum <- ices_lineage$phylum[match(ices_diet$prey_aphia_id, ices_lineage$prey_aphia_id)]
dat <- ices_diet[ices_diet$item_type != "non_food" & !phylum %in% "Nematoda", ]
spec <- dv_spec(predator = "predator_common", predator_latin = "predator_latin",
                stomach = "stomach_id", prey_id = "prey_aphia_id",
                prey_name = "prey_name", weight = "prey_weight_g",
                count = "prey_count", digestion = "digestion_label",
                covariates = c("region", "year", "quarter"))
prep <- dv_prepare(dat, spec, taxonomy = "table", lineage = ices_lineage,
                   verbose = FALSE)
```

**The small example** (`inst/extdata/dietview_example.csv`, 24 invented
records, with `dietview_example_lineage.csv` and a data dictionary)
stays for the unit tests and for checking the mechanics on a table you
can read in full. It includes class-only, order/family-only and fully
unidentified prey.

**The simulated survey** (`inst/extdata/dietview_sim.csv` and its
lineage), built by `data-raw/simulate_known_diet.R`, has a known true
diet; the “A known diet” vignette uses it to show what keeping or
dropping unidentified prey does, which real data cannot show.

## Dependencies

`dplyr` (aggregation), `plotly` (sunburst), `htmltools` (dashboard
HTML), `jsonlite` (dashboard data and embedded images), `stats` /
`tools` / `utils` (statistics, paths, cache). Suggested: `worrms`
(WoRMS), `shiny` + `DT` (app), `knitr` + `rmarkdown` (vignettes),
`testthat` + `withr` (tests).

## Testing

The testthat suite locks the invariants that make the sunburst coherent:
within-rank shares sum to 100 (NA included); the explicit “NA” node
exists; the roll-up invariant holds; empty input yields a typed empty
tree, not an error. WoRMS is tested offline, against mocked answers that
copy the shape of its API (synonyms, fuzzy matches, homonyms, failures
that must not be cached). The predator-prey indices are checked against
hand-computed values, and
[`dv_resolution()`](https://sosthenea.github.io/DietView/reference/dv_resolution.md)
on small tables.

## Extending DietView

Any survey works once it is shaped to one-row-per-prey-record and mapped
with
[`dv_spec()`](https://sosthenea.github.io/DietView/reference/dv_spec.md).
Freeze taxonomy into a lineage table for a fully offline run; pass
custom `ranks` or `colors`; add covariates (periods, length classes made
with [`cut()`](https://rdrr.io/r/base/cut.html)). Scat DNA
metabarcoding, other taxonomic backbones (GBIF) and wide sample-by-taxon
tables are developed in the `DietView_dev` branch. Stable isotopes and
fatty acids, which estimate source contributions rather than identify
prey, are out of scope.

## References

Pianka, E. R. (1973). The structure of lizard communities. *Annual
Review of Ecology and Systematics*, 4, 53-74.

Schoener, T. W. (1970). Nonsynchronous spatial overlap of lizards in
patchy habitats. *Ecology*, 51, 408-418.
