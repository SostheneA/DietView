# Changelog

## DietView 0.1.0.9000

### Audit follow-up

- Reconcile unambiguous ancestry even with synthetic gap labels.
- Handle empty food-web results and distinguish observed empty samples
  from excluded-only units.
- Suppress occurrence fields in estimated trees and preserve historical
  positional arguments.

### Additional pre-release hardening (11 December)

- Composition denominators are local to each analytical group; bootstrap
  IDs must be nonmissing and intervals use finite replicates.
- DNA zero-read rows are not detections; samples without positive reads
  are explicitly excluded. Estimated contributions must be complete and
  sum to one per sampling unit. Occurrence-based indicators and views
  are disabled for estimated data; the exported dashboard supports
  quantitative bands.
- Wide-table conversion preserves numeric factor labels; mixed lineage
  formats are parsed row by row. Taxonomic identifiers and missing
  ancestry, invalid numeric inputs, and empty networks receive stricter
  handling.
- Regression tests cover these cases; estimated examples use valid
  closed compositions rather than partial mixtures.

### Independent audit before 0.2.0 (11 December)

Every metric was rerun on simulated diets with a known truth
(composition, diversity, overlap, network weights, selectivity, prey
size, accumulation, turnover). Estimates converge on the truth; the
changes below follow from what the simulations showed.

- [`dv_diversity()`](https://sosthenea.github.io/DietView/dev/reference/dv_diversity.md):
  `inv_simpson` and `levins` are removed. Both were `1 / sum p^2`, the
  same value as `hill_2`, which is kept (documented as the inverse
  Simpson index and Levins’ B). `levins_std` is unchanged.
- [`dv_accumulation()`](https://sosthenea.github.io/DietView/dev/reference/dv_accumulation.md)
  no longer gives bootstrap intervals (`ci = TRUE` only warns, as in
  [`dv_turnover()`](https://sosthenea.github.io/DietView/dev/reference/dv_turnover.md)):
  with 60 prey taxa in the simulations, the intervals of `n_taxa` and
  `chao2` covered the true richness in 0 to 3% of samples. Chao (1987)
  is cited for Chao2, and the Bizzarro et al. (2007) criterion is
  described as it was defined.
- [`dv_foodweb()`](https://sosthenea.github.io/DietView/dev/reference/dv_foodweb.md):
  with `weight_type = "estimated"`, `pct_fo` and `pct_records` are `NA`.
  [`dv_size_diet()`](https://sosthenea.github.io/DietView/dev/reference/dv_size_diet.md)
  refuses the records and number currencies for estimated data and
  labels its axis with the quantity declared (volume, reads, RRA,
  proportions, estimated contributions) instead of always “weight”.
- [`dv_network_metrics()`](https://sosthenea.github.io/DietView/dev/reference/dv_network_metrics.md):
  the denominator reads “%FO \>= min_fo”, as the filter does.
- Documentation: the bootstrap intervals are described as percentile
  intervals with their simulated coverage
  ([`?dv_result`](https://sosthenea.github.io/DietView/dev/reference/dv_result.md));
  the small-sample bias of Schoener’s index
  ([`?dv_overlap`](https://sosthenea.github.io/DietView/dev/reference/dv_overlap.md)),
  of the diversity indices
  ([`?dv_diversity`](https://sosthenea.github.io/DietView/dev/reference/dv_diversity.md))
  and of turnover
  ([`?dv_turnover`](https://sosthenea.github.io/DietView/dev/reference/dv_turnover.md))
  is quantified; %FO of pooled samples counts samples; the selectivity
  notes are back in the details of
  [`?dv_selectivity`](https://sosthenea.github.io/DietView/dev/reference/dv_selectivity.md)
  (they had slipped under `currency`); Jaccard
  1912. is cited.
- README and articles: mixing-model contributions are no longer called
  out of scope; they are read with `weight_type = "estimated"`. The
  README no longer says that DietView does not compute selectivity.

### Recentering (10 December)

DietView stays a descriptive framework: ecological indicators computed
from the stomachs, with their uncertainty, and no model that needs
biological parameters from outside the data.

- `dv_consumption()` (daily ration from evacuation models) is removed
  from the API before any release: it needs an evacuation model and
  assumptions on feeding that DietView cannot check.
- `dv_merge_markers()` is removed: merging DNA markers needs choices on
  amplification and detection biases that belong upstream. Give DietView
  a table already harmonised by the metabarcoding analysis.
- [`dv_prey_size()`](https://sosthenea.github.io/DietView/dev/reference/dv_prey_size.md)
  is descriptive only: mean, minimum, quantiles (10, 25, 50, 75, 90 %)
  and maximum of prey size, quartiles of the prey-to-predator ratio, and
  the Spearman correlation. The log-log slope and the slope of the 90th
  percentile are gone; the points are in `attr(, "points")` for any
  model fitted outside DietView. New `plot = TRUE`.
- [`dv_selectivity()`](https://sosthenea.github.io/DietView/dev/reference/dv_selectivity.md)
  states that the indices compare two observed distributions, need
  availability data supplied by the user, and must be checked for
  spatial, temporal, taxonomic and quantitative comparability.
- [`dv_turnover()`](https://sosthenea.github.io/DietView/dev/reference/dv_turnover.md)
  states that a link not seen is a link not detected, not a link that no
  longer exists.

### Volume and estimated contributions (11 December)

Two more kinds of diet data enter the way DNA did: through
`weight_type`, with the results that make sense for each, and no new
function.

- `weight_type = "volume"`: prey volume (ml by displacement, or points).
  The share is %V (`pct_volume`), labelled “Volume” in trees, sunbursts
  and the dashboard, and IRI keeps its original volumetric form (Pinkas
  et al. 1971). The numbers are those of mass; only the names change.
- `weight_type = "estimated"`: diet contributions estimated upstream by
  a stable-isotope or fatty-acid mixing model (MixSIAR, QFASA…), one row
  per consumer (or group) and source. They are checked as proportions.
  Mixing models give every source a contribution above 0 (down to 1e-11
  in [`QFASA::p.QFASA()`](https://rdrr.io/pkg/QFASA/man/p.QFASA.html) on
  real seal biopsies), so whether a source is “present” would rest on an
  arbitrary threshold, and results that rest on prey presence are not
  computed:
  [`dv_composition()`](https://sosthenea.github.io/DietView/dev/reference/dv_composition.md)
  reports `pct_estimated` only (no %FO, %records, IRI, %PSIRI),
  [`dv_diversity()`](https://sosthenea.github.io/DietView/dev/reference/dv_diversity.md)
  drops richness,
  [`dv_network_metrics()`](https://sosthenea.github.io/DietView/dev/reference/dv_network_metrics.md)
  keeps the weighted metrics, and
  [`dv_accumulation()`](https://sosthenea.github.io/DietView/dev/reference/dv_accumulation.md),
  [`dv_turnover()`](https://sosthenea.github.io/DietView/dev/reference/dv_turnover.md),
  the Jaccard overlap and the currencies “records” and “fo” stop with a
  message. Shares, diversity, Morisita-Horn, Schoener and Pianka overlap
  and selectivity remain. Mixing models stay outside DietView, and their
  uncertainty is not carried over. A QFASA table (consumers x prey)
  enters through
  [`dv_wide_to_long()`](https://sosthenea.github.io/DietView/dev/reference/dv_wide_to_long.md).
  The trees and the dashboard still show %FO, which is 100% for every
  source with this kind of data: read the shares only. Checked on the
  QFASA diet estimates `bal.diet.data` (100 diets, 11 sources) and
  `unbal.diet.data` (96 diets, unbalanced repeated measures): every
  contribution is above 0 (down to 1e-12) and each diet sums to 1, as
  expected; the shares equal the mean contribution per year. A test
  reads `bal.diet.data` when QFASA is installed. Raw fatty-acid or
  isotope signatures stay outside DietView.
- Run on real open data from around the world:
  - volume: 425 *Herichthys minckleyi* from 11 lakes of Cuatro Cienegas,
    Mexico (Magalhaes et al. 2015, shipped in dietr): %V matches a hand
    calculation to 1e-10; a test reads it when dietr is installed;
  - fatty acids: 14 cladocerans from Finnish lakes (Galloway et
    al. 2014) and isotopes: 66 wolves in 8 packs of British Columbia
    (Semmens et al. 2009), both fitted with MixSIAR 3.1
    (`run = "short"`), posterior means per consumer or pack entered as
    `"estimated"`; contributions sum to 1 and stay above 0 (min 4e-4 and
    0.05);
  - fatty acids: 10 grey seal biopsies fitted with
    [`QFASA::p.QFASA()`](https://rdrr.io/pkg/QFASA/man/p.QFASA.html) on
    the package’s prey library: every one of the 110 contributions is
    above 0 (min 5e-11), which is why presence is not used.
- A grouping column with no value at all now stops with a clear message
  (it crashed); the denominators and network weights name the currency
  (volume, reads, estimated contributions) instead of “weight”.
- Bootstrap provenance names the unit of the data (`unit_label`), not
  always “stomach”.

### Scientific hardening (10 December, final)

An external read-only audit of `fbf7989` raised seven points; each was
checked by running R, and these were confirmed and fixed:

- [`dv_turnover()`](https://sosthenea.github.io/DietView/dev/reference/dv_turnover.md):
  the partition of `beta_wn` now follows Fruend (2021) by default
  (`partition = "commondenom"`): rewiring and species turnover share the
  denominator of `beta_wn`, add up to it and are both in \[0, 1\]. The
  former split (`partition = "poisot"`) remains available; its `beta_os`
  overstates rewiring (sGSL periods, family level: 0.53 of 0.68, against
  0.37 with the common denominator). Both agree with
  [`bipartite::betalinkr()`](https://rdrr.io/pkg/bipartite/man/betalinkr.html)
  to 1e-10. (The audit’s negative `beta_st` cannot occur with this
  binary Sorensen form, but the scale problem is real.) Predators and
  prey are now distinct nodes, so a name that is a predator in one
  network and a prey in the other is not a shared species. Networks with
  no link left after `min_fo` no longer crash. `ci = TRUE` gives no
  interval and says why: resampled networks miss rare links, and the
  interval of `beta_wn` lay above the estimate on the sGSL data.
- [`dv_selectivity()`](https://sosthenea.github.io/DietView/dev/reference/dv_selectivity.md):
  a group that ate none of the prey of the availability table got Ivlev
  and Jacobs of -1 (false avoidance); its indices are now `NA`, with a
  warning. `available = 0` (absent) and `NA` (unknown, left out) are
  distinguished; infinite values are refused; groups without
  availability are reported; a prey eaten but recorded as absent makes
  Chesson’s alpha `NA`. Intervals are stated to cover the diet only.
- Molecular data: with `weight_type = "reads"`, `"rra"` or
  `"proportion"`,
  [`dv_composition()`](https://sosthenea.github.io/DietView/dev/reference/dv_composition.md)
  reports `pct_reads`, `pct_rra` or `pct_proportion`, never
  `pct_weight`, and leaves out IRI, %IRI and %PSIRI. The provenance of
  every metric names reads or RRA as such, and
  [`dv_selectivity()`](https://sosthenea.github.io/DietView/dev/reference/dv_selectivity.md)
  warns.
- [`dv_network_metrics()`](https://sosthenea.github.io/DietView/dev/reference/dv_network_metrics.md):
  new `weighting = "diet"` (default), where each predator’s links are
  its diet shares, so a predator sampled 1,000 times weighs no more than
  one sampled 50 times; `weighting = "pooled"` keeps the summed totals
  (the bipartite web of raw sums).
- [`dv_prey_size()`](https://sosthenea.github.io/DietView/dev/reference/dv_prey_size.md):
  new `pct_measured` (share of the group’s food records that are
  measured); infinite sizes are left out with a warning; the help
  documents `rank` (default `NULL`), the unit requirement and that each
  record counts once.
- [`dv_overlap()`](https://sosthenea.github.io/DietView/dev/reference/dv_overlap.md):
  the help says that Jaccard intervals tend to sit low.

### Final checks before freezing dev (10 December)

Every metric was run on the ten datasets of the stress tests (tuna, harp
seal, larval fish, dottyback 18S and COI, shrimp 12S and COI, Arctic
spiders, Salish Sea seals, DAPSTOM, sGSL, ICES), with checks of their
invariants: shares that add up to 100, indices within their bounds,
`beta_os + beta_st = beta_wn`, Chesson’s alpha adding up to 1. Fixes:

- [`dv_overlap()`](https://sosthenea.github.io/DietView/dev/reference/dv_overlap.md)
  and
  [`dv_foodweb()`](https://sosthenea.github.io/DietView/dev/reference/dv_foodweb.md)
  no longer stop on data without prey weights: the default currency is
  weight if the spec has it, otherwise counts, otherwise records (as in
  the other metrics).
- The new metrics no longer fail on column names with spaces
  (`"Fish species"`): the group columns keep their names.
- A grouping column that varies within a stomach (a length class that
  changes inside a DAPSTOM pooled sample) is now reported with a
  warning; such stomachs are counted in each group, and the bootstrap
  refuses them.
- [`dv_network_metrics()`](https://sosthenea.github.io/DietView/dev/reference/dv_network_metrics.md):
  a prey linked to a predator but never weighed no longer turns weighted
  vulnerability into `NA`; connectance, links per species and weighted
  generality and vulnerability are checked against bipartite (Suggests)
  in the tests.
- `dv_spec(n_pooled = )`: a pool size that changes within a sample is
  now an error, not a warning that kept the largest value: DietView does
  not choose for the user.
- [`dv_compare_methods()`](https://sosthenea.github.io/DietView/dev/reference/dv_compare_methods.md):
  the help says what `metric` does (the axis of the plot only) next to
  `currency` (the unit of the shares).

### Lot D: network structure, prey size and selectivity

- New
  [`dv_network_metrics()`](https://sosthenea.github.io/DietView/dev/reference/dv_network_metrics.md):
  size, connectance, link density, generality and vulnerability of the
  predator-prey network, plain and weighted by the diet shares (Bersier
  et al. 2002), per level of `by`, with node degrees in
  `attr(, "nodes")`. `min_fo` keeps only the links above a %FO. On the
  sGSL data at family level: 637 links and connectance 0.19 in
  2004-2006, 602 and 0.16 in 2018-2019 (with fewer stomachs).
- [`dv_spec()`](https://sosthenea.github.io/DietView/dev/reference/dv_spec.md)
  gains `prey_size` (size of each prey item) and `prey_stage` (life
  stage), both checked by
  [`dv_validate()`](https://sosthenea.github.io/DietView/dev/reference/dv_validate.md)
  and written by `dv_script()`.
- New
  [`dv_prey_size()`](https://sosthenea.github.io/DietView/dev/reference/dv_prey_size.md):
  prey size against predator size, per predator and `by` group (made
  descriptive only by the recentering above).
- `dv_composition(by_stage = TRUE)` splits each prey taxon by life
  stage; the denominators do not change.
- New
  [`dv_selectivity()`](https://sosthenea.github.io/DietView/dev/reference/dv_selectivity.md):
  Ivlev, Jacobs, Chesson (Manly’s alpha) and Strauss indices from a
  table of prey availability, on the prey of that table, with
  `diet_matched`, the share of the diet it covers (a warning below 80%).
- Bootstrap intervals are no longer given for counts of taxa or links
  (richness in
  [`dv_diversity()`](https://sosthenea.github.io/DietView/dev/reference/dv_diversity.md),
  the unweighted metrics of
  [`dv_network_metrics()`](https://sosthenea.github.io/DietView/dev/reference/dv_network_metrics.md)):
  a bootstrap sample misses the rare prey, so those intervals sat below
  the estimate. On the sGSL data, Thorny skate had 51 families and an
  interval of 38 to 48. Use Chao2 in
  [`dv_accumulation()`](https://sosthenea.github.io/DietView/dev/reference/dv_accumulation.md).

### Lot C: reorganisation, overlap and robustness

- New
  [`dv_turnover()`](https://sosthenea.github.io/DietView/dev/reference/dv_turnover.md):
  one predator-prey network per level of `by` (period, area…), compared
  two by two with the decomposition of Poisot et al. (2012): species
  turnover (`beta_s`), whole-network dissimilarity (`beta_wn`), rewiring
  among shared species (`beta_os`) and the part due to species turnover
  (`beta_st`), with the links shared, lost, gained and rewired. Every
  link and its fate are in `attr(, "links")`. `min_fo` keeps only the
  links above a %FO, and `ci = TRUE` shows how much turnover the
  sampling alone can produce. On the sGSL data at family level,
  2004-2006 vs 2018-2019: `beta_wn` 0.69, of which 0.52 is rewiring.
- New
  [`dv_rank_sensitivity()`](https://sosthenea.github.io/DietView/dev/reference/dv_rank_sensitivity.md):
  runs any metric that returns a `dv_result` at several ranks and stacks
  the results with their coverage, to check that a result seen at family
  level holds at order or class level.
- [`dv_overlap()`](https://sosthenea.github.io/DietView/dev/reference/dv_overlap.md)
  gains the Morisita-Horn and Jaccard indices, and `format = "long"`:
  one row per pair of diets, a `dv_result` with the stomachs and
  coverage of both, and bootstrap intervals (`ci = TRUE`). The default
  matrix output is unchanged. Schoener, Morisita-Horn and Jaccard are
  checked against
  [`vegan::vegdist()`](https://vegandevs.github.io/vegan/reference/vegdist.html).

### Lot B: composition, diversity and sample adequacy

- New
  [`dv_composition()`](https://sosthenea.github.io/DietView/dev/reference/dv_composition.md):
  %FO, %N, %W, %records, IRI and %IRI (Pinkas et al.
  1971. and %PSIRI (Brown et al. 2012) in one long table per predator,
        `by` group and prey, with `coverage` and bootstrap intervals on
        request. %N, %W and %records are shares of the prey identified
        at the rank, as in the rest of DietView; %FO is over all
        stomachs with food.
- New
  [`dv_diversity()`](https://sosthenea.github.io/DietView/dev/reference/dv_diversity.md):
  richness, Shannon, Simpson, inverse Simpson, Hill numbers of order 1
  and 2, Pielou evenness, Levins breadth and its standardised form, from
  the shares in weight, number, records or %FO. Checked against
  [`vegan::diversity()`](https://vegandevs.github.io/vegan/reference/diversity.html).
- New
  [`dv_accumulation()`](https://sosthenea.github.io/DietView/dev/reference/dv_accumulation.md):
  exact sample-based rarefaction curve of prey taxa against stomachs,
  Chao2 richness and completeness, sample coverage for incidence data
  (Chao & Jost 2012) and the slope at the end of the curve. Checked
  against `vegan::specaccum(method = "exact")` and
  [`vegan::specpool()`](https://vegandevs.github.io/vegan/reference/specpool.html).
- All three return a `dv_result`, take `by`, `include_na`,
  `min_stomachs`, `ci`, `n_boot`, `conf`, `seed` and `boot_unit` (to
  resample sets instead of stomachs), and share a vectorised core: on
  the full sGSL data (15,733 stomachs, 26 predators) a bootstrap
  replicate takes about 0.08 s.
- `vegan` is added to Suggests, for the tests only.

### Lot A: foundations for the predator-prey metrics

- New result format `dv_result`: the metrics added from now on return a
  data.frame with `metric`, `estimate`, `lo`, `hi`, `n_stomachs` and
  `coverage`, and record how they were computed (method, reference,
  denominator, rank, currency, filters, seed, version), printed as a
  header and read with
  [`dv_provenance()`](https://sosthenea.github.io/DietView/dev/reference/dv_result.md).
  It stays a data.frame when subset.
- An internal bootstrap engine, shared by the coming metrics: stomachs
  (or sets, for a cluster bootstrap) are drawn with replacement within
  each group, a stomach drawn twice counts twice, percentile intervals,
  a `seed` that leaves the user’s random stream untouched.
- `dv_prepare(exclude = )` takes out what is not food before any share
  or RRA is computed: stones, bait, “gut everted”, or parasites named by
  taxon (“Trematoda”). The removed records are counted in
  `prep$excluded`; a stomach left with nothing is tracked as
  excluded-only, with `reason = "only excluded items"`.
- `dv_spec(n_pooled = )` declares samples that pool several stomachs
  (the DAPSTOM export pools up to 277). The pool stays the sampling
  unit, so %FO is a share of samples;
  [`dv_summary()`](https://sosthenea.github.io/DietView/dev/reference/dv_summary.md)
  adds `n_individuals`, the stomachs the samples hold.

### API changes before 0.2.0

- Clearer function names, before any CRAN release (no aliases are kept):
  [`dv_export_dashboard()`](https://sosthenea.github.io/DietView/dev/reference/dv_export_dashboard.md)
  (was `dv_build_html()`),
  [`dv_diet_matrix()`](https://sosthenea.github.io/DietView/dev/reference/dv_diet_matrix.md)
  (`dv_matrix()`),
  [`dv_aggregate_rare_prey()`](https://sosthenea.github.io/DietView/dev/reference/dv_aggregate_rare_prey.md)
  (`dv_aggregate_threshold()`),
  [`dv_check_lineage()`](https://sosthenea.github.io/DietView/dev/reference/dv_check_lineage.md)
  (`dv_lineage_check()`),
  [`dv_clear_cache()`](https://sosthenea.github.io/DietView/dev/reference/dv_clear_cache.md)
  (`dv_cache_clear()`), and for the DNA functions
  [`dv_wide_to_long()`](https://sosthenea.github.io/DietView/dev/reference/dv_wide_to_long.md)
  (`dv_from_wide()`) and
  [`dv_filter_reads()`](https://sosthenea.github.io/DietView/dev/reference/dv_filter_reads.md)
  (`dv_read_filter()`). The rule: a function that does something starts
  with a verb, a function that returns a result is named after it.

- Argument names now follow one pattern across the DNA functions: a bare
  column name, as in `dv_filter_reads(sample = , reads = , taxon = )`.
  [`dv_wide_to_long()`](https://sosthenea.github.io/DietView/dev/reference/dv_wide_to_long.md)
  gains `sample`, `value` and `taxon` (formerly `sample_col`,
  `value_col`, `taxon_col`);
  [`dv_parse_lineage()`](https://sosthenea.github.io/DietView/dev/reference/dv_parse_lineage.md)
  gains `taxon` (formerly `name_col`). The old names still work and give
  a deprecation warning; they will be removed in a later release.

- A test now checks the argument names of the DNA functions, so that a
  rename cannot slip into a release by accident.

### Tested on nine open diet datasets

DietView was run on DFO bluefin tuna and harp seal stomachs, Conception
Bay larval fish, Cefas DAPSTOM cod stomachs, Salish Sea seal hard parts,
reef-fish 18S/COI and brown-shrimp 12S/COI metabarcoding, and Arctic
wolf-spider DNA detections. What broke or misled is fixed here and
covered by `tests/testthat/test-stress-cases.R`.

- Empty stomachs: `dv_prepare(empty = )` takes the label of an empty
  stomach (e.g. `"Empty"`) or a logical column. Those rows are set aside
  in `prep$empty` instead of being read as an unidentified prey, the
  shares and %FO use the stomachs that held food, and
  [`dv_summary()`](https://sosthenea.github.io/DietView/dev/reference/dv_summary.md)
  adds `n_empty` and `pct_empty`. A prey name that reads “empty” without
  `empty =` gives a warning. (In the harp seal data, 1,180 of 2,132
  stomachs are empty.)
- Safer WoRMS and GBIF name matching. The name sent to the service is
  cleaned, without changing the label shown: “sp.”/“spp.”/“cf.” cut to
  the genus, all-capital names, trailing notes such as “(female)”,
  bracketed subgenera or former genera, “Copepoda-Calanoida”, anglicised
  families (“Cyclopterid spp.” -\> Cyclopteridae), and “unident.
  Pleuronectidae”. A label naming two taxa (“Gadus morhua or G. ogac”)
  goes to their shared genus or stays unresolved, with a warning; it was
  matched to *Gadus macrocephalus* before. Unidentified material
  (“Digested remains”, “Rock/stones”) is never sent to a fuzzy matcher.
  A fuzzy hit is kept only when it is the same kind of name (word count,
  family-group ending, one edit in four characters, at least six
  characters): “Pholididae” no longer becomes a bivalve, nor “Mud” a
  polychaete. Cached name lookups from earlier versions are not reused.
- `dv_prepare(taxonomy = "worms")` warns when more than a quarter of the
  names are not in WoRMS and points to `taxonomy = "gbif"`.
- [`dv_filter_reads()`](https://sosthenea.github.io/DietView/dev/reference/dv_filter_reads.md)
  no longer drops records under one “read” when the column holds shares
  or percentages: the default then keeps every non-zero record, and
  `min_reads`/`min_sample_reads` are an error (use `min_rra`). With a
  percentage table, the old default removed 87% of the records.
- [`dv_wide_to_long()`](https://sosthenea.github.io/DietView/dev/reference/dv_wide_to_long.md)
  warns when the taxon key repeats (a table stacking stomach and
  sediment samples under the same column names), reports the samples
  left with no record in the attributes `empty_samples` and
  `missing_samples`, and with `collapse_by` keeps the columns that hold
  one value per group (the rank columns) instead of dropping them.
- `dv_merge_markers()`, added here, was removed again by the
  recentering.

### Diet data beyond stomach contents

- Brings in the fixes of the stable version: stomach IDs shared by two
  predators stop the validation; a prey_id that is not a whole number is
  not truncated; a predator or size class without any weight is `NA`,
  not a diet of zeros;
  [`dv_summary()`](https://sosthenea.github.io/DietView/dev/reference/dv_summary.md)
  reports `weight_coverage` and `count_coverage`;
  [`dv_overlap()`](https://sosthenea.github.io/DietView/dev/reference/dv_overlap.md)
  reports the identified `"coverage"` behind each index.

- [`dv_filter_reads()`](https://sosthenea.github.io/DietView/dev/reference/dv_filter_reads.md):
  a blank is subtracted once per sample and taxon (several ASVs of one
  taxon in a sample no longer receive it several times), and negative or
  infinite read counts are an error.

- [`dv_compare_methods()`](https://sosthenea.github.io/DietView/dev/reference/dv_compare_methods.md):
  a bootstrap resample in which an estimator is undefined is left out of
  its interval instead of being read as a diet of zeros; the summary
  reports the valid resamples of each estimator (`n_boot_valid_share_a`,
  `_share_b`, `_schoener`, `_jaccard`, and their minimum
  `n_boot_valid`). A method with no quantity at all has `NA` shares. The
  help says when a pooled read share equals the mean of the units’
  compositions.

- [`dv_filter_reads()`](https://sosthenea.github.io/DietView/dev/reference/dv_filter_reads.md):
  a taxon’s count in a blank is its total over the rows of that blank
  (several ASVs add up) before the largest blank is taken; records
  without a sample id are an error.

- New
  [`dv_filter_reads()`](https://sosthenea.github.io/DietView/dev/reference/dv_filter_reads.md):
  cleans a long table of reads in a fixed order and logs the records and
  reads each step removed: negative controls (`blanks`; the largest
  count of each taxon in a blank is subtracted everywhere), the
  predator’s own DNA, parasites and contaminants (`exclude`, by name or
  by rank), unassigned reads, shallow samples (`min_sample_reads`), taxa
  rare over the whole dataset (`min_taxon_share`) and low-abundance
  records (`min_reads`, `min_rra`). Exclusion comes before the
  thresholds, so they apply to the prey reads.

- New
  [`dv_compare_methods()`](https://sosthenea.github.io/DietView/dev/reference/dv_compare_methods.md):
  compares two methods applied to the same sampling units (visual
  examination and DNA metabarcoding of the same stomachs, hard parts and
  DNA of the same scats) at one rank: frequency of occurrence in each,
  units where both, only one or the other detect each prey, shares of
  the diet, Schoener overlap and mean per-unit Jaccard similarity;
  `by =` repeats it within strata (size classes, areas); `ci = TRUE`
  adds paired bootstrap intervals for every frequency, share and
  difference; `plot = TRUE` draws one method against the other, with the
  intervals as error bars. Labels are built from both datasets together,
  so a homonym is qualified the same way in both.

- New `weight_type = "proportion"` in
  [`dv_spec()`](https://sosthenea.github.io/DietView/dev/reference/dv_spec.md):
  diet proportions made by the user (for example their own combination
  of two DNA markers) are taken as they are and only checked, never
  rescaled. The new `merge_note` argument says how they were made; it is
  printed with the prepared data and shown in the dashboard and the
  Shiny app.

- New data `gsl_redfish_sca`, `gsl_redfish_dna` and
  `gsl_redfish_lineage`: 185 beaked redfish stomachs from the estuary
  and northern Gulf of St. Lawrence, examined by eye and by COI
  metabarcoding (Brown-Vuillemin et al. 2025, CC0), with nothing
  filtered from the reads.

- New articles “Two methods, the same stomachs” (the redfish case study,
  with a sensitivity to the read threshold, bootstrap intervals, the
  comparison by size class and a comparison with the published analysis)
  and “Which diet question, which DietView tool” (the needs documented
  in published diet studies, how to bring in a combination of several
  DNA markers, and what DietView does not do).

- [`dv_taxonomy_worms()`](https://sosthenea.github.io/DietView/dev/reference/dv_taxonomy_worms.md):
  when a name has several accepted WoRMS records and one is an animal,
  the animal is kept (`"Rossia"` is a bobtail squid and a diatom); the
  record stays flagged as a homonym. A species written with its subgenus
  (`"Boreomysis (Boreomysis) arctica"`) is labelled without it. When the
  WoRMS batch name service fails, the names are looked up one by one
  before being reported as failed.

## DietView 0.1.0

- Initial CRAN release.

### Focus: predator-prey relationships

- New
  [`dv_foodweb()`](https://sosthenea.github.io/DietView/dev/reference/dv_foodweb.md):
  the predator x prey food web at any rank, as a long table or a matrix,
  with frequency of occurrence and the shares of records, individuals
  and weight side by side.
- New
  [`dv_overlap()`](https://sosthenea.github.io/DietView/dev/reference/dv_overlap.md):
  diet overlap between predators, or between strata of one predator
  (periods, size classes), with Schoener’s or Pianka’s index;
  unidentified material is left out by default.
- New
  [`dv_size_diet()`](https://sosthenea.github.io/DietView/dev/reference/dv_size_diet.md):
  diet composition by predator size class, as a table or as stacked
  bars, one panel per predator.
- New article “Predator-prey relationships: food web, overlap and size”.
- One flat color per taxon is the only palette of
  [`dv_sunburst()`](https://sosthenea.github.io/DietView/dev/reference/dv_sunburst.md),
  [`dv_export_dashboard()`](https://sosthenea.github.io/DietView/dev/reference/dv_export_dashboard.md)
  and
  [`run_dietview()`](https://sosthenea.github.io/DietView/dev/reference/run_dietview.md)
  ([`dv_palette()`](https://sosthenea.github.io/DietView/dev/reference/dv_palette.md),
  which now sorts the labels so a taxon’s color does not depend on their
  order).
  [`dv_export_dashboard()`](https://sosthenea.github.io/DietView/dev/reference/dv_export_dashboard.md)
  takes `colors`, as
  [`dv_sunburst()`](https://sosthenea.github.io/DietView/dev/reference/dv_sunburst.md)
  does.
- Removed `dv_deploy()`: give `dv_export_dashboard(output = )` a path in
  the folder you serve.
- Removed the survey-catch and benthic-community case studies, and the
  mentions of catch and community data: DietView describes predator
  diets, from stomachs, scat DNA or prey remains.

### Pruned: what does not describe a diet

- Removed the empty-stomach (vacuity) machinery: the `stomachs` and
  `empty_col` arguments of
  [`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md),
  the vacuity columns of
  [`dv_summary()`](https://sosthenea.github.io/DietView/dev/reference/dv_summary.md),
  `dv_fo_table(denominator = "examined")`,
  `dv_diet_matrix(include_empty = )` and the `ices_stomachs` dataset.
  Vacuity describes feeding activity, not diet; %FO is over the stomachs
  holding prey.
- Removed `dv_fo_table()`:
  [`dv_foodweb()`](https://sosthenea.github.io/DietView/dev/reference/dv_foodweb.md)
  gives %FO (`pct_fo`) next to the other currencies, and the Shiny app’s
  frequency-of-occurrence tab uses it.
- Removed `dv_prey_accumulation()`: sampling sufficiency is outside the
  description of a diet.
- Removed `dv_iri()` (%IRI, %PSIRI): composite indices that mix
  currencies;
  [`dv_foodweb()`](https://sosthenea.github.io/DietView/dev/reference/dv_foodweb.md)
  reports %FO, %N and %W side by side.
- Dashboard cards now show the predator’s Latin name. `knitr` moves to
  Suggests (photos are embedded without it).
- Removed `dv_palette_tree()`, `dv_threshold_sweep()` (a loop over
  [`dv_aggregate_rare_prey()`](https://sosthenea.github.io/DietView/dev/reference/dv_aggregate_rare_prey.md)),
  and `dv_add_period()` and `dv_size_bins()` (use
  [`cut()`](https://rdrr.io/r/base/cut.html)).
- `dv_script()` is internal: it writes the script of the Shiny app’s
  Reproduce tab.
- Documentation: the articles “A guided tour”, “Exploring and
  aggregating”, “Covariate stratification”, “Adapting DietView”,
  “Within-rank importance”, “Species identification cards” and “The
  interactive Shiny explorer” are folded into the remaining vignettes
  (the cards and the app now have sections of the dashboard vignette).

### Fixes

- [`dv_overlap()`](https://sosthenea.github.io/DietView/dev/reference/dv_overlap.md)
  leaves out, with a warning, a group with nothing in the chosen
  currency (e.g. no weight recorded). It used to give it an all-zero
  diet, hence a Schoener index of 0.5 and a Pianka index of NaN against
  every other group.
- [`dv_validate()`](https://sosthenea.github.io/DietView/dev/reference/dv_validate.md)
  warns on counts of 0: a prey record holds at least one individual, so
  an uncounted prey counts as 1.
- `sgsl_diet$prey_count` is 1, no longer 0, for the 2,469 records whose
  prey were not counted in the source: a prey present is at least one
  individual.
- [`dv_size_diet()`](https://sosthenea.github.io/DietView/dev/reference/dv_size_diet.md)
  colors each prey as the sunburst and the dashboard do (the palette of
  every taxon of `prep`), no longer from the prey shown only; two prey
  drawn together never share a color.
- The sunburst of “Getting started” is drawn on the website only, so the
  installed package stays under 5 MB.

### Example data

- New datasets `sgsl_diet` and `sgsl_lineage`: 42,126 prey records from
  15,854 stomachs of 40 fish species from the September bottom-trawl
  survey of the southern Gulf of St. Lawrence (Fisheries and Oceans
  Canada, 2004-2006 and 2018-2019), with their frozen WoRMS lineage. The
  vignettes “Getting started”, “Identification depth and digestion” and
  “Building a self-contained diet dashboard” now use them. The ICES data
  stay for the ICES case study.
- New article “Rebuilding the CADI diet explorer with DietView”: five
  commercial fish of the survey, shown as two explorers published with
  the pkgdown site, the dashboard
  [`dv_export_dashboard()`](https://sosthenea.github.io/DietView/dev/reference/dv_export_dashboard.md)
  writes in one call and the diet explorer website DietView grew out of,
  now computed by DietView.

### Beyond stomach contents

- `dv_prepare(taxonomy = "gbif")` and the new
  [`dv_taxonomy_gbif()`](https://sosthenea.github.io/DietView/dev/reference/dv_taxonomy_gbif.md)
  resolve prey against the GBIF Backbone Taxonomy (all kingdoms), for
  terrestrial and freshwater diets. Same rules as WoRMS: key, exact
  name, then fuzzy name, a per-prey provenance log, an on-disk cache and
  [`dv_taxonomy_report()`](https://sosthenea.github.io/DietView/dev/reference/dv_taxonomy_report.md).
  GBIF adds two review flags: `"higherrank"` matches and
  `low_confidence`. No new dependency.
- [`dv_parse_lineage()`](https://sosthenea.github.io/DietView/dev/reference/dv_parse_lineage.md)
  splits lineage strings from metabarcoding pipelines (QIIME 2, DADA2,
  SILVA, MIDORI, BOLD, BLAST) into rank columns, so the reference
  taxonomy used for assignment (NCBI, SILVA, BOLD…) can be kept with
  `taxonomy = "columns"`.
- [`dv_wide_to_long()`](https://sosthenea.github.io/DietView/dev/reference/dv_wide_to_long.md)
  reshapes wide sample-by-taxon tables (ASV/OTU tables, counts of prey
  remains) into the long format and joins sample metadata.
- `dv_spec(weight_type = )`: `"mass"` (default), `"reads"` (pooled read
  share) or `"rra"` (relative read abundance, the mean over samples of
  per-sample read proportions). Labels of the weight views follow.
- [`dv_resolution()`](https://sosthenea.github.io/DietView/dev/reference/dv_resolution.md):
  the finest rank each record reaches, by any grouping, without needing
  a digestion column (the identification-resolution diagnostic for DNA
  data);
  [`dv_digestion_diagnostic()`](https://sosthenea.github.io/DietView/dev/reference/dv_digestion_diagnostic.md)
  now builds on it, and the Shiny app shows a “Resolution” tab when
  there is no digestion column.
- `dv_spec(unit_label = )`: names the sampling unit (“scat”, “pellet”,
  “sample”…) in messages, printouts, the dashboard and the Shiny app.
  Argument and column names are unchanged.
- New example data: `salish_seal_dna` and `salish_seal_lineage`, the DNA
  metabarcoding diet of 4,625 Salish Sea harbour seal scats (Thomas et
  al. 2022, CC0).
- [`dv_clear_cache()`](https://sosthenea.github.io/DietView/dev/reference/dv_clear_cache.md)
  gains `source = c("all", "worms", "gbif")`.
- WoRMS ranks with a qualifier, such as `"Phylum (Division)"` for plants
  and algae, are now read: Chlorophyta and other plant taxa keep their
  phylum. Run
  [`dv_clear_cache()`](https://sosthenea.github.io/DietView/dev/reference/dv_clear_cache.md)
  once if lineages were cached by an earlier build.
- A WoRMS or GBIF cache written by an earlier build, with time stamps in
  another format, no longer stops
  [`dv_taxonomy_worms()`](https://sosthenea.github.io/DietView/dev/reference/dv_taxonomy_worms.md),
  [`dv_taxonomy_gbif()`](https://sosthenea.github.io/DietView/dev/reference/dv_taxonomy_gbif.md)
  or
  [`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md):
  such entries are treated as expired and looked up again.
- New article: “Beyond stomachs: diets from scat DNA and prey remains”.
- [`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md)
  gains `marine_only`, passed to
  [`dv_taxonomy_worms()`](https://sosthenea.github.io/DietView/dev/reference/dv_taxonomy_worms.md):
  set it to `FALSE` to match freshwater or terrestrial prey names in
  WoRMS.
- `dv_digestion_diagnostic(by = )` names the split column after the
  covariate (e.g. `period`) instead of `by`.
- Lineage gaps are described in the hover text as absent from “the
  reference taxonomy”, not from WoRMS, since they also arise with GBIF
  and lineage tables.
- `taxonomy = "table"` matches numeric prey keys whatever their storage
  type (a double `100000` now matches an integer `100000`).
- Messages about sampling units follow `unit_label` (“scat”, “sample”…).
