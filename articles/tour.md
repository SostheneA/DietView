# A guided tour of the main functions

This tour follows a diet analysis from the input table to the figures
and exports. Along the way, it explains when to use each function, which
choices affect the result, and how to interpret the returned objects.
Three examples at the end compare results across quantities, taxonomic
ranks and levels of identification.

``` r

library(DietView)
```

Everything runs offline on the southern Gulf of St. Lawrence survey data
that ship with the package
([`?sgsl_diet`](https://sosthenea.github.io/DietView/reference/sgsl_diet.md)):
42,126 prey records from 15,854 stomachs of 40 fish predators caught
during the September bottom-trawl survey of Fisheries and Oceans Canada
in 2004-2006 and 2018-2019. The package also ships a public extract of
the ICES Stomach Content Database
([`?ices_diet`](https://sosthenea.github.io/DietView/reference/ices_diet.md)),
with its own case study, and keeps a 24-record invented table
(`inst/extdata/dietview_example.csv`) for checking the mechanics on
something you can read in full.

## The pipeline

DietView is a short pipeline. Every step returns an object you can
print, inspect and save.

| Step | Function | Returns |
|----|----|----|
| Declare | [`dv_spec()`](https://sosthenea.github.io/DietView/reference/dv_spec.md) | `dietview_spec`: which column plays which role |
| Check | [`dv_validate()`](https://sosthenea.github.io/DietView/reference/dv_validate.md) | the data, invisibly, with messages about it |
| Prepare | [`dv_prepare()`](https://sosthenea.github.io/DietView/reference/dv_prepare.md) | `dietview_prep`: data, taxonomy and matching log |
| Review | [`dv_taxonomy_report()`](https://sosthenea.github.io/DietView/reference/dv_taxonomy_report.md) | the matches that need a look |
| Count | [`dv_build_tree()`](https://sosthenea.github.io/DietView/reference/dv_build_tree.md), [`dv_tree()`](https://sosthenea.github.io/DietView/reference/dv_tree.md) | `dietview_tree`: one row per node, with records, weight and shares |
| Read | [`dv_rank_table()`](https://sosthenea.github.io/DietView/reference/dv_rank_table.md) | the rows of one ring |
| Draw | [`dv_sunburst()`](https://sosthenea.github.io/DietView/reference/dv_sunburst.md) | a plotly figure |
| Relate | [`dv_foodweb()`](https://sosthenea.github.io/DietView/reference/dv_foodweb.md), [`dv_overlap()`](https://sosthenea.github.io/DietView/reference/dv_overlap.md), [`dv_size_diet()`](https://sosthenea.github.io/DietView/reference/dv_size_diet.md), [`dv_iri()`](https://sosthenea.github.io/DietView/reference/dv_iri.md) | who eats whom, diet overlap, diet by size, %IRI and %PSIRI |
| Share | [`dv_build_html()`](https://sosthenea.github.io/DietView/reference/dv_build_html.md), [`run_dietview()`](https://sosthenea.github.io/DietView/reference/run_dietview.md), [`dv_script()`](https://sosthenea.github.io/DietView/reference/dv_script.md) | an HTML file, a Shiny app, an R script |

Two helpers
([`dv_add_period()`](https://sosthenea.github.io/DietView/reference/dv_add_period.md),
[`dv_size_bins()`](https://sosthenea.github.io/DietView/reference/dv_size_bins.md))
build covariates,
[`dv_palette()`](https://sosthenea.github.io/DietView/reference/dv_palette.md)
and
[`dv_palette_tree()`](https://sosthenea.github.io/DietView/reference/dv_palette_tree.md)
set the colors,
[`dv_digestion_diagnostic()`](https://sosthenea.github.io/DietView/reference/dv_digestion_diagnostic.md)
relates identification depth to digestion, and
[`dv_species_card_assets()`](https://sosthenea.github.io/DietView/reference/dv_species_card_assets.md)
finds a photo and a description for a predator. The functions that
describe and aggregate the sample before any figure
([`dv_summary()`](https://sosthenea.github.io/DietView/reference/dv_summary.md),
[`dv_fo_table()`](https://sosthenea.github.io/DietView/reference/dv_fo_table.md),
[`dv_aggregate_threshold()`](https://sosthenea.github.io/DietView/reference/dv_aggregate_threshold.md),
…) have their own article, “Exploring and aggregating diet data”.

## The data, and what to keep

``` r

str(sgsl_diet[, c("stomach_id", "predator_common", "prey_aphia_id",
                  "prey_name", "item_type", "prey_count", "prey_weight_g",
                  "digestion_label", "period", "year", "area", "length_cm")],
    vec.len = 2, give.attr = FALSE)
#> 'data.frame':    42126 obs. of  12 variables:
#>  $ stomach_id     : chr  "JR41241" "JR41242" ...
#>  $ predator_common: chr  "Alewife" "Alewife" ...
#>  $ prey_aphia_id  : int  105 1080 158355 1066 1080 ...
#>  $ prey_name      : chr  "Bivalvia" "Copepoda" ...
#>  $ item_type      : chr  "prey" "prey" ...
#>  $ prey_count     : int  1 1 1 1 1 ...
#>  $ prey_weight_g  : num  0.001 0.001 0.713 0.157 0.001 ...
#>  $ digestion_label: chr  "1 undigested" "2 slight" ...
#>  $ period         : chr  "2004-2006" "2004-2006" ...
#>  $ year           : int  2004 2004 2004 2004 2004 ...
#>  $ area           : chr  "Northumberland" "Northumberland" ...
#>  $ length_cm      : num  21 19.5 19.5 19.5 9.3 ...
table(sgsl_diet$item_type)
#> 
#>  eggs_larvae plants_algae         prey 
#>          396          700        41030
```

One row is one prey record: one prey taxon found in one stomach, with
the stomach and set variables repeated on each row. There are no
`kingdom` to `species` columns; DietView adds them from the frozen WoRMS
lineage `sgsl_lineage`.

Two kinds of rows are not diet. The 700 records of seaweed, algae,
eelgrass and foraminifera are flagged by `item_type`, and nematodes in
fish stomachs are mostly parasites rather than prey. The data keep both,
because deciding is the analyst’s job; here we drop them:

``` r

phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]
nrow(dat)
#> [1] 40538
```

That removes 888 nematode records and leaves 40,538 records. The 396
records of eggs and larvae stay: they are part of what the predators
ate.

## `dv_spec()`: declare your columns once

Every survey names its columns differently. Instead of renaming them
before the analysis, which leaves published code working on a table that
no longer matches the archived data, you record which column plays which
role. The original table stays as it is, and the specification can be
printed, archived and compared between studies.

It stores the mapping and nothing else. Your data are not touched.

``` r

spec <- dv_spec(
  predator       = "predator_common",
  predator_latin = "predator_latin",
  stomach        = "stomach_id",
  prey_id        = "prey_aphia_id",
  prey_name      = "prey_name",
  weight         = "prey_weight_g",
  count          = "prey_count",
  digestion      = "digestion_label",
  covariates     = c("period", "year", "area", "size_class")
)

str(spec)
#> List of 12
#>  $ predator      : chr "predator_common"
#>  $ stomach       : chr "stomach_id"
#>  $ prey_name     : chr "prey_name"
#>  $ prey_id       : chr "prey_aphia_id"
#>  $ weight        : chr "prey_weight_g"
#>  $ count         : chr "prey_count"
#>  $ digestion     : chr "digestion_label"
#>  $ covariates    : chr [1:4] "period" "year" "area" "size_class"
#>  $ ranks         : chr [1:7] "kingdom" "phylum" "class" "order" ...
#>  $ predator_latin: chr "predator_latin"
#>  $ weight_type   : chr "mass"
#>  $ unit_label    : chr "stomach"
#>  - attr(*, "class")= chr "dietview_spec"
```

*`prey_id` is used before `prey_name`.* Give both when you have both.
The ID is used for the lookup, and the name lets DietView check that the
two agree. When a record has no ID, its name is used.

*`prey_name` must be the scientific name*, because it is sent to WoRMS,
which does not know common names. A common name either fails to match
or, with fuzzy matching, can match a wrong taxon. The predator, by
contrast, is never looked up: it is only a grouping and display label,
so a common name such as “Atlantic cod” is fine. `predator_latin` is
used for the species cards.

*The name does not have to be a species.* In the survey data,
“Gammaridae” (5010 records), “Polychaeta” (4447) and “Crustacea” (2798)
are the three most frequent prey names: they record the rank at which
identification stopped. Do not replace them with a guessed species;
DietView shows such records as unidentified below the rank they reached.

*`ranks` defaults to seven ranks*, kingdom to species. Shorten it if
your prey are never identified past family; the sunburst then has fewer
rings.

*`covariates` lists what you can later compare diets across.* Declaring
a column costs nothing.

*`count`* declares a column of individuals per record, for the numerical
share (%N). Build trees with `dv_tree(prep, "numbers")` when you want
%N, and note that records without a count then contribute nothing (see
[`dv_build_tree()`](https://sosthenea.github.io/DietView/reference/dv_build_tree.md)
below).

## `dv_validate()`: check the table before anything else

Run
[`dv_validate()`](https://sosthenea.github.io/DietView/reference/dv_validate.md)
before anything else. It stops if a column you declared is missing, if
there is no prey key column or if a weight is negative. It warns if
weights are not numbers, if records have no prey key or if stomach IDs
repeat across predators, and it ends with a one-line description of the
sample: how many records, stomachs and predators, and how many records
lack a weight. It never changes your data.

``` r

dv_validate(dat, spec)
#> 40538 records from 15733 stomachs of 40 predator(s); 6223 stomachs hold a single record; 0 record(s) lack a weight.
```

No warning here: every record has a prey key (an AphiaID or, for the
unidentified eggs and larvae, a name), and stomach IDs are unique across
predators. More than a third of the stomachs hold a single prey record,
which matters for every statistic that counts stomachs.

The data, invisibly, with the counts in the `dv_report` attribute. The
information is in the messages and warnings.

With `strict_covariates = FALSE`, a declared covariate missing from the
data is dropped from the specification with a warning instead of
stopping.
[`dv_prepare()`](https://sosthenea.github.io/DietView/reference/dv_prepare.md)
takes the same argument.

## `dv_prepare()`: attach the taxonomy, and log how

Here prey are placed in a taxonomic hierarchy taken from an external
authority or from a lineage table you supply, instead of being grouped
by hand. Two surveys prepared against the same authority can then be
compared without recoding.

It validates the table, looks up each distinct prey key, joins the
lineage back to every record, and leaves the ranks below the last
identified rank empty.

``` r

prep <- dv_prepare(
  dat, spec,
  taxonomy = "table",       # offline: use the frozen lineage supplied
  lineage  = sgsl_lineage,
  verbose  = FALSE
)

prep
#> <dietview_prep>
#>   records   : 40538 
#>   stomachs  : 15733 
#>   predators : 40 
#>   ranks     : kingdom > phylum > class > order > family > genus > species 
#>   covariates: period, year, area, size_class 
#>   source    : table
```

A `dietview_prep` list. Its main components are:

- `data`: your table plus one column per rank;
- `spec`: the specification;
- `ranks`: the ranks used;
- `taxonomy_log`: on the WoRMS path, one row per distinct prey with how
  it was matched.

``` r

ex <- match(c("Crangon septemspinosa", "Ammodytes", "Crustacea", "Eggs - unidentified"),
            prep$data$prey_name)
prep$data[ex, c("prey_name", prep$ranks)]
#>                  prey_name  kingdom     phylum        class       order
#> 3    Crangon septemspinosa Animalia Arthropoda Malacostraca    Decapoda
#> 1212             Ammodytes Animalia   Chordata    Teleostei Perciformes
#> 4                Crustacea Animalia Arthropoda         <NA>        <NA>
#> 287    Eggs - unidentified     <NA>       <NA>         <NA>        <NA>
#>           family     genus               species
#> 3    Crangonidae   Crangon Crangon septemspinosa
#> 1212 Ammodytidae Ammodytes                  <NA>
#> 4           <NA>      <NA>                  <NA>
#> 287         <NA>      <NA>                  <NA>
```

The sand shrimp is resolved to species. Sand lances (*Ammodytes*) stop
at genus, “Crustacea” (a WoRMS subphylum) stops at phylum, and the
unidentified eggs have no rank at all.

*`taxonomy` chooses the source.*

| Value | Behavior | When to use |
|----|----|----|
| `"auto"` | use rank columns if present, else the lineage table if one is given, else WoRMS | quick exploration |
| `"columns"` | use rank columns already in the data | taxonomy resolved elsewhere |
| `"worms"` | query WoRMS online | first pass on a new dataset |
| `"table"` | join a lineage table you supply | reruns, offline work, non-marine prey |

*Resolve once, then freeze.* Run once with `taxonomy = "worms"`, read
the log, save the resulting lineage table, and use `taxonomy = "table"`
for every later run. Later runs are then offline and fast, and they use
one fixed taxonomic snapshot. `sgsl_lineage` is such a snapshot: 321
AphiaIDs with their lineage, joined on `prey_aphia_id`. Different
versions of an authority can return different lineages, so an archived
lineage table plays the same role for the taxonomy as a lockfile does
for package versions.

*`fuzzy = TRUE` has a cost.* It can match a misspelled name, and it can
also match a different taxon whose name is close. Every such match is
logged with `match_type = "fuzzy"`, and you need to read the log to
catch the wrong ones.

*The number of lookups depends on the number of distinct prey, not on
the number of records.* The 40,538 records here hold 315 distinct
AphiaIDs, so a WoRMS run needs that many lookups.

## `dv_taxonomy_report()`: read the log before you plot

Fuzzy and unresolved matches are where a diet description most often
goes wrong without anyone noticing.

It returns the rows of the matching log that need a look, largest number
of records first.

``` r

prep_online <- dv_prepare(dat, spec, taxonomy = "worms")

dv_taxonomy_report(prep_online, which = "review")   # the matches to check
dv_taxonomy_report(prep_online, which = "all",      # the whole log, to archive
                   file = file.path(tempdir(), "taxonomy_log.csv"))
```

The log exists only on the WoRMS path. A `prep` built with
`taxonomy = "table"`, as everywhere else in this article, has no
matching history, because the matching was done when the table was
built, and this function stops with a message saying so. The review
therefore belongs to the one online run in the resolve-once-then-freeze
workflow, not to every rerun.

`which = "review"` (the default) returns fuzzy and unresolved matches,
unaccepted IDs that were replaced by their accepted ID, IDs that could
not be checked, names that differ from the name WoRMS holds for their
ID, and prey whose classification could not be retrieved. `"fuzzy"` and
`"unresolved"` return one of those groups; `"all"` returns the whole
log. Pass `file` to write it out.

An unresolved prey is not always an error. In the survey data “Eggs -
unidentified” has no AphiaID and no taxonomic name, so it should not
match anything; its records are unidentified at every rank. The
unresolved prey you did not expect are the ones to chase.

## `dv_build_tree()` and `dv_tree()`: count the diet at every rank

This is where the shares at every rank are computed.

It counts at the finest rank and adds up toward the kingdom. Each node
carries three values: `value_item` (the number of distinct prey items
below it), `value_occ` (the number of prey records) and `value_w` (the
summed weight). Dividing by the total gives `pct_occ` and `pct_w`.
`dv_tree(prep)` is the short form that reads the columns from the
specification.

``` r

tree <- dv_build_tree(
  prep$data,
  ranks      = prep$ranks,
  weight_col = spec$weight
)

nrow(tree)
#> [1] 920
head(tree, 4)
#>                    id      label   parent    rank value_item value_occ
#> 1            Animalia   Animalia          Kingdom        305     40449
#> 2                  NA         NA          Kingdom          1        89
#> 3   Animalia|Annelida   Annelida Animalia  Phylum         30      4771
#> 4 Animalia|Arthropoda Arthropoda Animalia  Phylum        118     28359
#>      value_w    pct_occ      pct_w
#> 1 45809.5101 99.7804529 99.8908749
#> 2    50.0443  0.2195471  0.1091251
#> 3  2263.1802 11.7692042  4.9350245
#> 4 20639.3979 69.9565839 45.0056659
```

A `dietview_tree` data frame with `id`, `label`, `parent`, `rank`, the
three values and the two shares; here 920 nodes over seven rings.

Every record has one place in every ring: under the taxon it was
identified to at that rank or, if identification stopped earlier, in an
unidentified node below the last rank it reached. Two properties follow,
and it is worth checking them once:

``` r

# 1. every ring holds all the records, so each sums to 100%
round(tapply(tree$pct_occ, tree$rank, sum), 6)
#>   Class  Family   Genus Kingdom   Order  Phylum Species 
#>     100     100     100     100     100     100     100

# 2. a parent's value equals the sum of its children's (largest gap: 0)
kid_sums <- tapply(tree$value_occ, tree$parent, sum)
parents  <- intersect(tree$id, names(kid_sums))
max(abs(tree$value_occ[match(parents, tree$id)] - kid_sums[parents]))
#> [1] 0
```

The first lets you read any ring on its own. The second is what lets the
rings nest in a sunburst. Because every ring holds the same records, the
denominator is the same at every rank: here all 40,538 records.

*`weight_col = NULL` is allowed* and leaves the weight view empty. The
share of prey records still works. Use it when weights are too sparse to
trust; here 0 records (0%) have no weight.

*`count_col` changes what one record counts for.* Left `NULL`, each
record counts once and `pct_occ` is the share of prey records. Given a
column of counts, each record counts its number of individuals and
`pct_occ` becomes the numerical share (%N). `dv_tree(prep, "numbers")`
does this from the specification, and it warns about the records without
a count:

``` r

tree_n <- dv_tree(prep, "numbers")
```

In the survey data every record has a count, so no warning is given and
%N covers the same records as the share of records. They still rank prey
differently: the largest record holds 450 individuals, so it counts 450
times in %N and once in the share of records. Prey eaten in numbers,
such as copepods and amphipods, grow in %N. Say in your methods which
one you used.

*`value_occ` counts prey records, not stomachs.* This is the quantity
most likely to be misread. Its share is not the frequency of occurrence
(%FO) of the diet literature, which is the share of stomachs containing
a prey. %FO does not add up from children to parent: a stomach holding
two species of one genus counts once for the genus and once for each
species. A nested sunburst needs values that add up, so it cannot show
%FO. Use
[`dv_fo_table()`](https://sosthenea.github.io/DietView/reference/dv_fo_table.md)
for %FO, and report each quantity under its own name.

## `dv_rank_table()`: the numbers behind one ring

A figure is for looking; a table is for reporting and checking.

It returns the rows of one rank, sorted by share of prey records, with
the unidentified rows included.

``` r

cls <- dv_rank_table(tree, "Class")
head(cls, 10)
#>           label value_item value_occ    pct_occ    value_w       pct_w
#> 22 Malacostraca        104     22756 56.1349845 19174.5591 41.81148138
#> 16   Polychaeta         25      4692 11.5743253  2245.8716  4.89728186
#> 33    Teleostei         59      4447 10.9699541 20037.4551 43.69308710
#> 26           NA          1      3112  7.6767477  1165.8516  2.54222182
#> 20     Copepoda          5      2354  5.8068972   296.5303  0.64660528
#> 45     Bivalvia         31      1119  2.7603730   708.4588  1.54484449
#> 41   Echinoidea          5       394  0.9719276   397.6694  0.86714624
#> 43  Ophiuroidea          6       366  0.9028566   273.0867  0.59548479
#> 47   Gastropoda         16       314  0.7745819   101.2024  0.22067899
#> 36     Hydrozoa          2       115  0.2836844     9.6452  0.02103204
```

Rank labels are title case (`"Class"`, `"Family"`, `"Genus"`), built
from the specification’s `ranks`. The rows labeled `NA` are the records
unidentified at this rank, one row per parent. The tree says which
parent each one hangs from:

``` r

tree[tree$rank == "Class" & tree$label == "NA", c("parent", "value_occ", "pct_occ")]
#>                      parent value_occ     pct_occ
#> 17        Animalia|Annelida        67 0.165277024
#> 26      Animalia|Arthropoda      3112 7.676747743
#> 27     Animalia|Brachiopoda         1 0.002466821
#> 28         Animalia|Bryozoa        10 0.024668213
#> 34        Animalia|Chordata        72 0.177611130
#> 39        Animalia|Cnidaria        80 0.197345700
#> 44   Animalia|Echinodermata        11 0.027135034
#> 50        Animalia|Mollusca        90 0.222013913
#> 51        Animalia|Nemertea        36 0.088805565
#> 52 Animalia|Platyhelminthes         5 0.012334106
#> 53        Animalia|Porifera        10 0.024668213
#> 54                    NA|NA        89 0.219547092
```

`Animalia|Arthropoda` holds “Crustacea” and “Arthropoda”, named above
class; `Animalia|Mollusca` and `Animalia|Cnidaria` the molluscs and
cnidarians named only to phylum; and the parent `NA|NA` the eggs and
larvae placed nowhere. Keep these rows: dropping them would rescale the
remaining shares to the identified records only. At class, 8.8% of all
records sit in such rows.

## `dv_sunburst()`: the whole diet in one figure

A taxonomy is a hierarchy, and a bar chart shows one rank at a time. A
sunburst shows every rank at once.

It draws the tree, with records unidentified at a rank in white wedges
with gray edges.

``` r

dv_sunburst(tree, mode = "occurrence", title = "40 predators pooled",
            subtitle = "share of prey records")
```

Pooling 40 predators is useful for seeing the whole dataset, not for
describing a diet. The rest of the article mostly uses one predator,
Atlantic cod:

``` r

cod      <- dat[dat$predator_common == "Atlantic cod", ]
prep_cod <- dv_prepare(cod, spec, taxonomy = "table", lineage = sgsl_lineage,
                       verbose = FALSE)
tree_cod <- dv_tree(prep_cod)

dv_sunburst(tree_cod, mode = "weight", title = "Atlantic cod",
            subtitle = "share of prey weight")
```

*`mode` chooses what sizes the wedges:* `"occurrence"` is the
**default** (share of prey records, or share of individuals when the
tree uses the `"numbers"` currency); `"count"` counts distinct prey
items; and `"weight"` uses the declared mass, reads or sample-normalized
relative DNA signal. These measures can rank prey differently (see
Application 1), so report the currency explicitly rather than treating
the views as interchangeable.

*`colors` matters as soon as you compare panels.* Left `NULL`, each call
builds its own palette from its own labels, so two panels can give the
same taxon different colors. Build one palette from the pooled tree and
pass it to every panel:

``` r

colors <- dv_palette(tree$label)   # from the pooled tree: covers every taxon
length(colors)
#> [1] 547
colors["NA"]                       # unidentified is always white
#>        NA 
#> "#FFFFFF"
```

[`run_dietview()`](https://sosthenea.github.io/DietView/reference/run_dietview.md)
and
[`dv_build_html()`](https://sosthenea.github.io/DietView/reference/dv_build_html.md)
do this for you. You only need to do it when you draw panels yourself.

*`rotation = 90` puts the start angle at the top*, and the figure keeps
the node order from
[`dv_build_tree()`](https://sosthenea.github.io/DietView/reference/dv_build_tree.md)
instead of sorting wedges by size. Panels therefore start at the same
angle and list taxa in the same order.

That does not keep a taxon at the same angle in every panel. If a taxon
is absent from one stratum, the wedges after it move round to close the
gap. Use color, not position, to find a taxon across panels.

## `dv_palette()` and `dv_palette_tree()`: colors, and white for unidentified records

Across panels, a taxon is recognized by its color, and unidentified
records need to look different from everything else.

[`dv_palette()`](https://sosthenea.github.io/DietView/reference/dv_palette.md),
the default of every DietView figure, gives each label one flat color
from a 20-color palette and makes `"NA"` white. The pooled survey tree
has 546 distinct taxon names, so each color is shared by about 27 taxa:
check the hover labels before you read a color as a taxon.

[`dv_palette_tree()`](https://sosthenea.github.io/DietView/reference/dv_palette_tree.md)
is the alternative when a color should at least tell the phylum. It
gives one hue to each phylum and lighter tints of that hue to its
descendants, so a color at least tells you the phylum:

``` r

pal_tree <- dv_palette_tree(tree)
dv_sunburst(tree_cod, mode = "occurrence", colors = pal_tree,
            title = "Atlantic cod", subtitle = "share of prey records, colors by phylum")
```

Both palettes should be built from the pooled tree, not from one
stratum: only the pooled tree is sure to contain every taxon.
[`dv_palette_tree()`](https://sosthenea.github.io/DietView/reference/dv_palette_tree.md)
is keyed by node id, so it works for any tree built with the same ranks.

## `dv_add_period()` and `dv_size_bins()`: covariates in one line

Predator size is one of the strongest structuring variables in fish
diets, partly through gape limitation (Scharf et al. 2000). A diet
averaged over a predator’s whole size range mixes what small and large
individuals eat, so it is worth splitting by size. Years are grouped
into periods for the same reason: a single year rarely holds enough
stomachs.

``` r

table(cod$year)
#> 
#> 2004 2005 2006 2018 2019 
#> 1062 1442 7430  994  400
cod$period2  <- dv_add_period(cod$year, breaks = c(2003.5, 2006, 2019))
cod$size_bin <- dv_size_bins(cod$length_cm, breaks = c(0, 20, 35, 50, 100))

table(cod$period2, useNA = "ifany")
#> 
#> 2003.5-2006   2007-2019 
#>        9934        1394
table(cod$size_bin, useNA = "ifany")
#> 
#>   [0, 20)  [20, 35)  [35, 50) [50, 100]      <NA> 
#>       312      2824      6084      2056        52
```

The survey data already carry a `period` column; `period2` rebuilds it
from the year. The lower break 2003.5 keeps 2004 in the first period:
the first period includes its lower break, so `c(2004, 2006, 2019)`
would also work, but a break between two years makes the choice visible.
The 52 records without a length class are fish whose length was not
recorded.

[`dv_add_period()`](https://sosthenea.github.io/DietView/reference/dv_add_period.md)
labels each period with the years it contains, such as `"2004-2006"`,
unless you pass `labels`; a year equal to an inner break belongs to the
earlier period.
[`dv_size_bins()`](https://sosthenea.github.io/DietView/reference/dv_size_bins.md)
uses `right = FALSE` by default, so bins include their lower edge
(`"[0, 20)"`) and a fish of exactly 20 cm falls in the second bin. A
value outside the breaks gets no level. Choose breaks on biology
(maturity, gape, the size at which a predator turns to fish) rather than
on quantiles, and state them in your methods. The article on covariates
uses these columns.

## `dv_digestion_diagnostic()`: identification depth and digestion

Digestion affects both what can still be identified and what is left to
weigh. A table of identification depth by digestion score is what
Buckland et al. (2017) asked diet studies to report.

It cross-tabulates the digestion score against the deepest rank each
record was identified to, in records and in weight.

``` r

dg <- dv_digestion_diagnostic(prep)
dg$p_records <- round(dg$p_records, 1)
dg$p_weight  <- round(dg$p_weight, 1)
dg[dg$finest_rank %in% c("Species", "Class", "Phylum", "Unresolved"),
   c("digestion", "finest_rank", "n_records", "p_records", "p_weight")]
#>         digestion finest_rank n_records p_records p_weight
#> 1    1 undigested      Phylum        71       2.0      0.7
#> 2    1 undigested       Class       967      27.5      7.2
#> 6    1 undigested     Species      1047      29.7     68.8
#> 7    1 undigested  Unresolved        30       0.9      0.7
#> 8        2 slight      Phylum       238       1.5      1.3
#> 9        2 slight       Class      3016      19.0     13.5
#> 13       2 slight     Species      3152      19.9     57.9
#> 14       2 slight  Unresolved        51       0.3      0.0
#> 15 3 intermediate      Phylum       419       3.0      1.0
#> 16 3 intermediate       Class      4351      30.7     21.0
#> 20 3 intermediate     Species      1923      13.6     54.5
#> 21 3 intermediate  Unresolved         3       0.0      0.0
#> 22     4 advanced      Phylum      2731      41.6     17.5
#> 23     4 advanced       Class      1842      28.1     34.0
#> 27     4 advanced     Species       119       1.8     14.6
#> 28   not recorded      Phylum        35       8.4      9.5
#> 29   not recorded       Class       213      51.1     31.9
#> 33   not recorded     Species        31       7.4     40.4
#> 34   not recorded  Unresolved         5       1.2      0.0
```

The survey scores digestion from 1 (undigested) to 4 (advanced), and
only 1% of the records have no level (“not recorded”). The profile is
steep: 29.7% of the undigested records reach species, against 1.8% of
the advanced ones, most of which stop at class or phylum.

A data frame with `digestion`, `finest_rank`, `n_records`, `weight`, and
the percentages within each digestion score, `p_records` and `p_weight`.

Percentages are computed within each digestion score, so each score adds
up to 100 whatever its sample size; always read them next to `n_records`
(here only 3,522 records are undigested). Pass `by` to split the table
by a covariate when you suspect the profile differs between strata. A
steep profile is a reason to be cautious with the weight currency in
particular. The vignette “Identification depth and digestion” explains
how to read the table.

## `dv_taxonomy_worms()`: the WoRMS lookup on its own

`dv_prepare(taxonomy = "worms")` calls it for you. Call it directly to
build the lineage table you will freeze.

It takes a data frame of distinct prey keys and returns their lineages
and how each was matched. It tries, in order: retrieval by AphiaID, the
accepted ID behind an unaccepted name, exact name match, then fuzzy
match.

``` r

keys <- unique(dat[, c("prey_aphia_id", "prey_name")])
names(keys) <- c("prey_id", "prey_name")

tax <- dv_taxonomy_worms(keys, fuzzy = TRUE)

table(tax$match_type)
write.csv(tax, "my_lineage.csv", row.names = FALSE)   # freeze it
```

It expects columns named `prey_id` and `prey_name`, one row per distinct
prey, not your full record table. Each row carries its `match_type` and
`matched_name`, so you can correct a fuzzy match by hand before you save
the lineage. Successful lookups are cached under `cache_dir`, so a rerun
after correcting a spelling only queries what changed. Failed lookups
are not cached.

## `dv_species_card_assets()`: a photo and a description for a predator

People who read a dashboard often need to recognize the predators, not
only read their diets: technicians, students new to the fauna, managers.

``` r

dv_species_card_assets(
  predator     = "Atlantic cod",
  latin        = "Gadus morhua",
  photo_source = "inaturalist",
  image_dir    = tempdir()
)
```

It works for one predator at a time. `photo_source` is `"none"` (the
default), `"inaturalist"` or `"wikipedia"`; with `"none"` the card has
no photo and no description unless you supply them in `species_info`.
With iNaturalist, only photos whose license is in `licenses` (by default
CC0, CC BY, CC BY-SA) are used, and the result carries the photographer,
the license and the photo’s page. Photos are embedded in the HTML file,
so the dashboard keeps working when `image_dir` is deleted. The article
on species cards covers image licenses.

## `dv_build_html()`, `run_dietview()`: sharing the result

Many of the people who need a diet description do not use R. A single
HTML file reaches them without a running R session.

``` r

# one HTML file that opens in any browser, without R
dv_build_html(
  prep,
  output     = file.path(tempdir(), "sgsl_diet.html"),
  strata     = c("period", "area", "size_class"),
  cross      = list(c("size_class", "period")),   # inner, outer
  length_col = "length_cm"
)

# interactive exploration
run_dietview(prep)
```

`cross = list(c(inner, outer))` reads “inner within outer”: one row per
level of `outer`, one sunburst per level of `inner`. Crossing multiplies
panels: two size classes in two periods give four sunbursts per
predator, and four areas crossed with two periods would give eight,
several of them nearly empty.

A dashboard is a snapshot: it holds the data as they were when you built
it. That is a limit for monitoring and an advantage for archiving.

## Application 1: records and weight disagree

Same cod tree, same records, two currencies.

``` r

cc <- dv_rank_table(tree_cod, "Class")
cc <- cc[cc$pct_occ >= 1 & cc$label != "NA", ]

data.frame(
  taxon       = cc$label,
  records_pct = round(cc$pct_occ, 1),
  weight_pct  = round(cc$pct_w, 1),
  difference  = round(cc$pct_w - cc$pct_occ, 1)
)
#>          taxon records_pct weight_pct difference
#> 1 Malacostraca        56.0       38.0      -18.0
#> 2    Teleostei        25.2       50.3       25.1
#> 3   Polychaeta         7.6        2.6       -4.9
#> 4     Bivalvia         1.6        2.4        0.9
```

Crustaceans (Malacostraca) are 56% of the cod’s prey records but 38% of
the prey weight; bony fish (Teleostei) are 25.2% of the records and
50.3% of the weight. Large prey that are eaten less often rank high by
weight; small prey eaten often do the reverse. Neither column is the
right one on its own. If you report only one, say which and why.

## Application 2: how much does the reporting rank change the picture?

The tree holds every rank, so you can compare the leading prey at
several ranks in a few lines:

``` r

for (r in c("Class", "Order", "Family", "Species")) {
  tb <- tree_cod[tree_cod$rank == r, ]
  tb <- tb[order(-tb$pct_occ), ]
  # the deepest named taxon above each node
  tb$below <- vapply(strsplit(tb$parent, "|", fixed = TRUE), function(p) {
    p <- p[p != "NA"]; if (length(p)) p[length(p)] else "(nothing)"
  }, character(1))
  tb$pct_occ <- round(tb$pct_occ, 1)
  cat("\n", r, ": top 4 by share of prey records\n")
  print(head(tb[, c("label", "below", "pct_occ")], 4), row.names = FALSE)
}
#> 
#>  Class : top 4 by share of prey records
#>         label      below pct_occ
#>  Malacostraca Arthropoda    56.0
#>     Teleostei   Chordata    25.2
#>    Polychaeta   Annelida     7.6
#>            NA Arthropoda     6.6
#> 
#>  Order : top 4 by share of prey records
#>        label        below pct_occ
#>     Decapoda Malacostraca    29.1
#>    Amphipoda Malacostraca    13.6
#>           NA    Teleostei    11.5
#>  Perciformes    Teleostei    11.4
#> 
#>  Family : top 4 by share of prey records
#>        label       below pct_occ
#>           NA   Teleostei    11.5
#>           NA      Mysida     8.4
#>   Gammaridae   Amphipoda     8.3
#>  Stichaeidae Perciformes     7.6
#> 
#>  Species : top 4 by share of prey records
#>  label       below pct_occ
#>     NA   Teleostei    11.5
#>     NA      Mysida     8.4
#>     NA  Gammaridae     8.3
#>     NA Stichaeidae     7.5
```

At class and order, the cod diet is crustaceans first (decapods, then
amphipods) and fish second. At family and species the largest single
nodes are unidentified ones: fish not identified below class (`NA` below
Teleostei), mysids not identified to family, gammarid amphipods not
identified to genus. No named species makes the top four. Two strata
that look alike at class can differ at genus. The change is then
happening inside the coarse categories, and an analysis made only at
class would not see it.

## Application 3: how much of the diet was identified?

The unidentified share at a rank tells you how much of the material a
statement at that rank rests on.

``` r

na_share <- function(tr) {
  sapply(unique(tr$rank), function(r)
    round(sum(tr$pct_occ[tr$rank == r & tr$label == "NA"]), 1))
}
rbind(pooled = na_share(tree), cod = na_share(tree_cod))
#>        Kingdom Phylum Class Order Family Genus Species
#> pooled     0.2    0.2   8.8  34.5   55.0  78.1    84.5
#> cod        0.2    0.2   7.4  28.8   48.8  70.4    75.1
```

In cod, 70.4% of the records are unidentified at genus, so a genus-level
statement rests on the other 29.6%. Digestion does not remove prey at
random with respect to taxon (soft-bodied prey lose their identifying
features first), so that part is not a random sample. The vignette “A
known diet” shows what this does on a simulated survey.

## What changes what

| Argument | Where | Changes |
|----|----|----|
| `prey_id` / `prey_name` | [`dv_spec()`](https://sosthenea.github.io/DietView/reference/dv_spec.md) | which key is looked up; the ID is used first |
| `ranks` | [`dv_spec()`](https://sosthenea.github.io/DietView/reference/dv_spec.md) | the number of rings |
| `covariates` | [`dv_spec()`](https://sosthenea.github.io/DietView/reference/dv_spec.md) | what you can compare diets across |
| `taxonomy` | [`dv_prepare()`](https://sosthenea.github.io/DietView/reference/dv_prepare.md) | where the hierarchy comes from |
| `fuzzy` | [`dv_prepare()`](https://sosthenea.github.io/DietView/reference/dv_prepare.md) | whether misspelled names can match; the log must then be read |
| `weight_col` | [`dv_build_tree()`](https://sosthenea.github.io/DietView/reference/dv_build_tree.md) | whether the weight share exists |
| `count_col`, `currency` | [`dv_build_tree()`](https://sosthenea.github.io/DietView/reference/dv_build_tree.md), [`dv_tree()`](https://sosthenea.github.io/DietView/reference/dv_tree.md) | share of prey records becomes the numerical share (%N) |
| `mode` | [`dv_sunburst()`](https://sosthenea.github.io/DietView/reference/dv_sunburst.md) | what sizes the wedges |
| `colors` | [`dv_sunburst()`](https://sosthenea.github.io/DietView/reference/dv_sunburst.md) | whether colors match across panels; pass one palette |
| `rotation` | [`dv_sunburst()`](https://sosthenea.github.io/DietView/reference/dv_sunburst.md) | start angle; keep it the same across panels |
| `breaks` | [`dv_add_period()`](https://sosthenea.github.io/DietView/reference/dv_add_period.md), [`dv_size_bins()`](https://sosthenea.github.io/DietView/reference/dv_size_bins.md) | the strata themselves |
| `by` | [`dv_digestion_diagnostic()`](https://sosthenea.github.io/DietView/reference/dv_digestion_diagnostic.md) | whether the table is split further |
| `cross` | [`dv_build_html()`](https://sosthenea.github.io/DietView/reference/dv_build_html.md) | the panel grid, inner within outer |

## Three things to keep in mind

Every ring holds all the records. A record not identified to a rank
still appears in that rank’s ring, as unidentified, so no share is
rescaled to the identified records only, and each ring can be read on
its own.

The share of prey records is not %FO. %FO counts stomachs and does not
add up across ranks;
[`dv_fo_table()`](https://sosthenea.github.io/DietView/reference/dv_fo_table.md)
computes it. Name the quantity you report.

A DietView figure can be reproduced from three files: the data, the
specification and the lineage table. Resolve the taxonomy once, read the
report, archive the lineage table, and run everything from that
snapshot.

## References

Buckland, A., Baker, R., Loneragan, N., & Sheaves, M. (2017).
Standardising fish stomach content analysis: the importance of prey
condition. *Fisheries Research*, 196, 126–140.

Scharf, F. S., Juanes, F., & Rountree, R. A. (2000). Predator size–prey
size relationships of marine fish predators: interspecific variation and
effects of ontogeny and body size on trophic-niche breadth. *Marine
Ecology Progress Series*, 208, 229–248.
