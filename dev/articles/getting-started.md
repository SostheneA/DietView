# Getting started with DietView

A stomach sample can contain a shrimp identified to species, fish
material identified only to a broad group, and tissue that cannot be
assigned to a taxon. DietView includes all three. It attaches a lineage
to each record and shows the composition at successive taxonomic ranks
while retaining the material whose identification stopped earlier.

``` r

library(DietView)
```

This vignette runs one complete analysis on real data: the stomach
contents collected during the September bottom-trawl survey of the
southern Gulf of St. Lawrence by Fisheries and Oceans Canada (DFO),
which ship with the package as `sgsl_diet` (see
[`?sgsl_diet`](https://sosthenea.github.io/DietView/dev/reference/sgsl_diet.md)).
They hold 42,126 prey records from 15,854 stomachs of 40 fish species,
sampled in two periods, 2004-2006 and 2018-2019. The package also ships
a public extract of the ICES Stomach Content Database (`ices_diet`),
used in the article “Case study: a complete analysis of public ICES
stomach data”, and a small invented table
(`inst/extdata/dietview_example.csv`) for trying the mechanics on 24
rows. The vignette “A known diet” uses a simulated survey, where the
true diet is known, to show what keeping unidentified records changes.

## 1. One row per prey record

``` r

head(sgsl_diet[sgsl_diet$predator_common == "Atlantic cod",
               c("stomach_id", "prey_name", "item_type", "digestion_label",
                 "prey_count", "prey_weight_g")])
#>     stomach_id    prey_name item_type digestion_label prey_count prey_weight_g
#> 118    SB38882  Ophiuroidea      prey  3 intermediate          1        1.1619
#> 119    SB42822 Euphausiacea      prey  3 intermediate          1        0.7175
#> 120    SB42822   Gammaridae      prey  3 intermediate          1        0.6598
#> 121    SB42822  Pleocyemata      prey  3 intermediate          1        0.6816
#> 122    SB42823    Crustacea      prey  3 intermediate          1        9.1653
#> 123    SB42823   Gammaridae      prey        2 slight          1        1.9359
table(sgsl_diet$item_type)
#> 
#>  eggs_larvae plants_algae         prey 
#>          396          700        41030
```

Each row is one prey record: a prey taxon found in one stomach, with its
WoRMS AphiaID, a count, a wet weight in grams and a digestion level from
1 (undigested) to 4 (advanced). The same taxon can appear in several
records of one stomach, for example when prey were sorted and weighed by
size class. There are no taxonomy columns: DietView adds them in step 3.

Real data need a decision before any figure: what counts as prey? The
700 records of seaweed, algae, eelgrass and foraminifera are mostly
taken in by accident with benthic prey. Nematodes are mostly parasites
of the fish, not food. We drop both, and say so when we report. Fish
eggs and larvae stay: they are prey.

``` r

# drop plants, algae and foraminifera (incidental) and nematodes (mostly parasites)
phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]
```

That removes 888 nematode records, 161 of them from White hake. A choice
like this changes the result more than any setting in the package.

## 2. Say which column is which

``` r

spec <- dv_spec(
  predator       = "predator_common",
  predator_latin = "predator_latin",
  stomach        = "stomach_id",
  prey_id        = "prey_aphia_id",   # WoRMS AphiaID, used first when present
  prey_name      = "prey_name",       # scientific name, used when there is no ID
  weight         = "prey_weight_g",
  count          = "prey_count",
  digestion      = "digestion_label",
  covariates     = c("period", "size_class", "area")
)
dv_validate(dat, spec)
#> 40538 records from 15733 stomachs of 40 predator(s); 6223 stomachs hold a single record; 0 record(s) lack a weight.
```

The specification changes nothing in your table. It records which column
plays which role, so the original data never have to be renamed, and it
can be saved next to your results.
[`dv_validate()`](https://sosthenea.github.io/DietView/dev/reference/dv_validate.md)
stops if a declared column is missing or a weight is negative, warns
about records with no prey key, weights that are not numbers and stomach
IDs shared between predators, and ends with a one-line description of
the sample.

## 3. Attach the taxonomy

The package ships a frozen WoRMS lineage for every AphiaID in the data:
one row per AphiaID, one column per rank.

``` r

sgsl_lineage[sgsl_lineage$scientific_name %in%
               c("Crangon septemspinosa", "Gadidae", "Crustacea", "Teleostei"),
             c("prey_aphia_id", "scientific_name", "worms_rank",
               "phylum", "class", "order", "family", "species")]
#>     prey_aphia_id       scientific_name worms_rank     phylum        class
#> 37           1066             Crustacea  subphylum Arthropoda         <NA>
#> 177        125469               Gadidae     family   Chordata    Teleostei
#> 274        158355 Crangon septemspinosa    species Arthropoda Malacostraca
#> 304        293496             Teleostei      class   Chordata    Teleostei
#>          order      family               species
#> 37        <NA>        <NA>                  <NA>
#> 177 Gadiformes     Gadidae                  <NA>
#> 274   Decapoda Crangonidae Crangon septemspinosa
#> 304       <NA>        <NA>                  <NA>
```

Look at how incomplete identifications are stored. `Gadidae` stops at
family. `Crustacea` is a subphylum, coarser than a class, so it has a
phylum and nothing below it. `Teleostei`, the bony fish, stops at class.
Those empty cells are not errors. They record where identification
stopped, and DietView keeps them. The unidentified eggs and larvae have
no AphiaID at all, so they get no lineage.

``` r

prep <- dv_prepare(dat, spec, taxonomy = "table", lineage = sgsl_lineage,
                   verbose = FALSE)
prep
#> <dietview_prep>
#>   records   : 40538 
#>   stomachs  : 15733 
#>   predators : 40 
#>   ranks     : kingdom > phylum > class > order > family > genus > species 
#>   covariates: period, size_class, area 
#>   source    : table
```

With your own data you would normally query the World Register of Marine
Species once, read the matching report, and save the result as a lineage
table for every later run (the vignette on WoRMS shows how):

``` r

prep_online <- dv_prepare(dat, spec, taxonomy = "worms")   # needs 'worrms' and an internet connection
dv_taxonomy_report(prep_online)                            # doubtful and unresolved matches
```

Saving the lineage fixes the taxonomic snapshot your figures were made
from. Note the date and the `worrms` version alongside it, because WoRMS
changes.

## 4. Count the diet at every rank

``` r

tree <- dv_tree(prep)
cls  <- dv_rank_table(tree, "Class")
head(cls, 8)
#>           label value_item value_occ    pct_occ    value_w      pct_w
#> 22 Malacostraca        104     22756 56.1349845 19174.5591 41.8114814
#> 16   Polychaeta         25      4692 11.5743253  2245.8716  4.8972819
#> 33    Teleostei         59      4447 10.9699541 20037.4551 43.6930871
#> 26           NA          1      3112  7.6767477  1165.8516  2.5422218
#> 20     Copepoda          5      2354  5.8068972   296.5303  0.6466053
#> 45     Bivalvia         31      1119  2.7603730   708.4588  1.5448445
#> 41   Echinoidea          5       394  0.9719276   397.6694  0.8671462
#> 43  Ophiuroidea          6       366  0.9028566   273.0867  0.5954848
```

`value_occ` is the number of prey records assigned to each class, and
`pct_occ` its share of all records. `value_w` and `pct_w` do the same
for weight. Every record appears once in every ring of the tree: under
the taxon it was identified to at that rank or, if identification
stopped earlier, in an `NA` node below the last rank it reached. The
denominator is therefore the same at every rank, here all 40,538 records
or 45,860 g, and each ring adds up to 100%.

There are several `NA` rows because each sits under a different parent.
The tree says which:

``` r

na_cls <- tree[tree$rank == "Class" & tree$label == "NA", c("parent", "value_occ", "pct_occ")]
head(na_cls[order(-na_cls$value_occ), ], 3)
#>                 parent value_occ   pct_occ
#> 26 Animalia|Arthropoda      3112 7.6767477
#> 50   Animalia|Mollusca        90 0.2220139
#> 54               NA|NA        89 0.2195471
```

The largest, 3,112 records, are arthropods named only above class, as
“Crustacea” or “Arthropoda”. The 89 records with no kingdom at all are
the unidentified eggs and larvae.

The two currencies tell different stories. Malacostraca (shrimps, crabs,
amphipods, mysids and their kin) make up 56.1% of the records but 41.8%
of the weight; bony fish (Teleostei) make up 11.0% of the records and
43.7% of the weight. Records tell you how often a kind of prey turns up;
weight tells you how much it contributes. Report both, or say which one
you chose.

A note on names: `pct_occ` is a share of records. It is not the
frequency of occurrence (%FO) of the diet literature, which is the
proportion of stomachs containing a prey and does not add up across
prey.
[`dv_foodweb()`](https://sosthenea.github.io/DietView/dev/reference/dv_foodweb.md)
gives %FO, next to the shares of records, individuals and weight. Take
cod alone, prepared the same way:

``` r

cod <- dat[dat$predator_common == "Atlantic cod", ]
prep_cod <- dv_prepare(cod, spec, taxonomy = "table", lineage = sgsl_lineage,
                       verbose = FALSE)
cls_cod <- dv_rank_table(dv_tree(prep_cod), "Class")
fo_cod  <- dv_foodweb(prep_cod, rank = "class")
fo_cod  <- fo_cod[order(-fo_cod$pct_fo), ]
head(fo_cod[, c("taxon", "n_stomachs", "n_total", "pct_fo", "pct_records", "pct_weight")], 4)
#>          taxon n_stomachs n_total   pct_fo pct_records pct_weight
#> 2 Malacostraca       2231    2539 87.86924   56.002825  38.038665
#> 1    Teleostei        972    2539 38.28279   25.158898  50.273906
#> 4   Polychaeta        821    2539 32.33557    7.565325   2.638699
#> 3           NA        797    2539 31.39031    7.362288   3.530867
```

Malacostraca are 56.0% of cod’s prey records but turn up in 87.9% of its
2,539 stomachs; fish are 25.2% of the records and are found in 38.3% of
the stomachs. The two measures answer different questions (“what share
of the records?” and “how many fish ate it?”), and the gap between them
grows when a stomach holds several records of the same prey. %FO is
taken over the stomachs holding prey, the usual denominator of the diet
literature; empty stomachs are not diet records.

## 5. How much was identified?

``` r

na_share <- vapply(prep$ranks, function(r) {
  tb <- dv_rank_table(tree, tools::toTitleCase(r))
  round(sum(tb$pct_occ[tb$label == "NA"]), 1)
}, numeric(1))
na_share
#> kingdom  phylum   class   order  family   genus species 
#>     0.2     0.2     8.8    34.5    55.0    78.1    84.5
```

Almost every record is identified to phylum (99.8%). The unidentified
share then climbs: 8.8% at class, where “Crustacea” stops, 55.0% at
family and 84.5% at species. A statement about species would rest on
fewer than one record in five, and digestion does not remove prey at
random, so that fifth is not a random sample. This is why DietView keeps
the unidentified nodes: they show how far a fine-rank statement can be
trusted.

## 6. Draw it

``` r

dv_sunburst(dv_tree(prep_cod), mode = "occurrence",
            title = "Atlantic cod, share of prey records")
```

On the [package
website](https://sosthenea.github.io/DietView/articles/getting-started.html)
the interactive figure is drawn above; it is left out of the installed
vignette to keep the package small. Hover over a wedge to read its
values. The center is the kingdom ring and each ring outward is one rank
finer. White wedges with gray edges are records not identified at that
rank. The reported percentages partition **included prey records**; they
are not sample-level frequency of occurrence (%FO), prey biomass, or
prey-consumption estimates. When comparing strata, build a shared
palette from the pooled data and pass it to every panel (see the
dashboard vignette). For guidance on other sample types and
denominators, see the [reporting
guide](https://sosthenea.github.io/DietView/dev/articles/reporting-by-data-type.html).

## 7. Digestion

``` r

dg <- dv_digestion_diagnostic(prep)
sp <- dg[dg$finest_rank == "Species", c("digestion", "n_records", "p_records")]
sp$p_records <- round(sp$p_records, 1)
sp
#>         digestion n_records p_records
#> 6    1 undigested      1047      29.7
#> 13       2 slight      3152      19.9
#> 20 3 intermediate      1923      13.6
#> 27     4 advanced       119       1.8
#> 33   not recorded        31       7.4
```

For each digestion level, the diagnostic gives the share of records
whose deepest identified rank is species, genus, and so on, or none at
all. The rows above are the species share: 29.7% of the undigested
records, 19.9% at level 2, 13.6% at level 3 and only 1.8% of the records
at the advanced level 4. The digestion vignette reads the whole table,
predator by predator.

## 8. Before you report

- Say what you removed before the analysis (here plants, algae,
  foraminifera and nematodes) and why.
- State the currency of every percentage: records, numbers or weight.
- Report the unidentified share at the rank you discuss (step 5).
- Give the taxonomic source and its date, or archive the lineage table.
- If you aggregated rare prey
  ([`dv_aggregate_rare_prey()`](https://sosthenea.github.io/DietView/dev/reference/dv_aggregate_rare_prey.md)),
  give the threshold.
- Archive the specification and the code with the figures.
- Acknowledge the data source: here the southern Gulf of St. Lawrence
  September survey, Fisheries and Oceans Canada (see
  [`?sgsl_diet`](https://sosthenea.github.io/DietView/dev/reference/sgsl_diet.md)).
- Cite the package and the version you used. `citation("DietView")`
  gives the reference.

## 9. Share it

``` r

dv_export_dashboard(prep, output = file.path(tempdir(), "diet.html"),
              strata = c("period", "size_class"), length_col = "length_cm")
run_dietview(prep)   # interactive exploration, needs 'shiny'
```

The HTML file opens in any browser and needs neither R nor an internet
connection. It is a snapshot: it shows the data as they were when you
built it. The dashboard vignette builds one for the main predators, with
length classes, and the article “Rebuilding the CADI DietView explorer”
turns the same data into a full website.
