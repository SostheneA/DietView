# Comparing diets across periods, sizes and regions

Comparing diets across periods, predator sizes or regions requires more
than placing figures side by side. The sampling units and the number of
records in each group also matter. In DietView, grouping variables are
declared as covariates in
[`dv_spec()`](https://sosthenea.github.io/DietView/reference/dv_spec.md).
This article shows how to derive periods and length classes, inspect
group sizes, draw comparable panels and combine two covariates when the
data permit.

It uses the stomach contents of the September bottom-trawl survey of the
southern Gulf of St. Lawrence (Fisheries and Oceans Canada; see
[`?sgsl_diet`](https://sosthenea.github.io/DietView/reference/sgsl_diet.md)),
restricted to the four predators with the most stomachs. The survey
sampled stomachs in two periods fifteen years apart, 2004-2006 and
2018-2019, which makes it a natural case for comparisons in time. The
strata are still uneven, and part of the article is about seeing that
before drawing conclusions.

``` r

library(DietView)

# drop plants, algae and foraminifera (incidental) and nematodes (mostly parasites)
phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]

four <- c("Atlantic cod", "American plaice", "Yellowtail flounder", "Thorny skate")
dat  <- dat[dat$predator_common %in% four, ]
table(dat$predator_common)
#> 
#>     American plaice        Atlantic cod        Thorny skate Yellowtail flounder 
#>                2681               11328                2608                2476
```

## 1. Build covariates from years and lengths

`year` and `area` are columns of the data, and so is `period`. To show
how such columns are made, the period and a length class are rebuilt
here from the year and from the predator’s length.

### Periods

[`dv_add_period()`](https://sosthenea.github.io/DietView/reference/dv_add_period.md)
cuts years into periods. Look at the years first:

``` r

table(dat$predator_common, dat$year)
#>                      
#>                       2004 2005 2006 2018 2019
#>   American plaice      956    0  804  592  329
#>   Atlantic cod        1062 1442 7430  994  400
#>   Thorny skate         295 1357  448  326  182
#>   Yellowtail flounder  722  163  990  397  204
```

All four predators were sampled in both periods, but not evenly: cod
were sampled heavily in 2006. To cut the years into the two survey
periods, give breaks that make the choice explicit. A year equal to an
inner break belongs to the earlier period, and the first period includes
its lower break:

``` r

dat$period <- dv_add_period(dat$year, breaks = c(2003.5, 2006, 2019),
                            labels = c("2004-2006", "2018-2019"))
table(dat$year, dat$period, useNA = "ifany")
#>       
#>        2004-2006 2018-2019
#>   2004      3035         0
#>   2005      2962         0
#>   2006      9672         0
#>   2018         0      2309
#>   2019         0      1115
```

Every year now has a period. A year outside the breaks would get `NA`:
it would stay in the data and in every other comparison, and only be
left out of the period panels.

### Length classes

[`dv_size_bins()`](https://sosthenea.github.io/DietView/reference/dv_size_bins.md)
cuts lengths into bins. Predators differ in size, so give each its own
breaks:

``` r

sapply(split(dat$length_cm, dat$predator_common), range, na.rm = TRUE)
#>      American plaice Atlantic cod Thorny skate Yellowtail flounder
#> [1,]               3            4          8.7                  12
#> [2,]              50           98         56.0                  34
```

``` r

breaks <- list(
  "Atlantic cod"        = c(0, 20, 35, 50, 100),
  "American plaice"     = c(0, 20, 30, 55),
  "Yellowtail flounder" = c(0, 20, 25, 35),
  "Thorny skate"        = c(0, 25, 40, 60)
)
dat$size_bin <- NA_character_
for (p in names(breaks)) {
  i <- dat$predator_common == p
  dat$size_bin[i] <- as.character(dv_size_bins(dat$length_cm[i], breaks[[p]]))
}
table(dat$predator_common, dat$size_bin, useNA = "ifany")
#>                      
#>                       [0, 20) [0, 25) [20, 25) [20, 30) [20, 35) [25, 35]
#>   American plaice         540       0        0     1519        0        0
#>   Atlantic cod            312       0        0        0     2824        0
#>   Thorny skate              0    1242        0        0        0        0
#>   Yellowtail flounder     524       0     1158        0        0      794
#>                      
#>                       [25, 40) [30, 55] [35, 50) [40, 60] [50, 100] <NA>
#>   American plaice            0      618        0        0         0    4
#>   Atlantic cod               0        0     6084        0      2056   52
#>   Thorny skate             915        0        0      430         0   21
#>   Yellowtail flounder        0        0        0        0         0    0
```

The breaks are a choice you make on biology and state in your methods.
Here the cod breaks bracket the lengths at which cod turn from
crustaceans to fish; the other breaks split juveniles from the larger
adults. Each bin includes its lower edge (`right = FALSE`), so a 20 cm
cod is in `[20, 35)`. Every break vector covers the whole range shown
above, so the only `NA` are the 77 records of fish whose length was not
recorded. Check the table for `NA` before you go on.

### Declare them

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
  covariates     = c("period", "year", "area", "size_bin")
)
prep <- dv_prepare(dat, spec, taxonomy = "table", lineage = sgsl_lineage,
                   verbose = FALSE)
```

## 2. Count what each level holds

A level is worth reading only if it holds enough stomachs. Count
stomachs, not records: records within a stomach are not independent.

``` r

n_stom <- function(d, v) {
  tapply(d$stomach_id, list(d$predator_common, d[[v]]),
         function(z) length(unique(z)))
}
d <- prep$data
n_stom(d, "period")
#>                     2004-2006 2018-2019
#> American plaice           951       438
#> Atlantic cod             2096       443
#> Thorny skate              579       136
#> Yellowtail flounder       529       194
n_stom(d, "area")
#>                     Baie des Chaleurs Central Magdalen Shallows Northumberland
#> American plaice                    73      64              1184             68
#> Atlantic cod                       99     153              2237             50
#> Thorny skate                       NA     298               416              1
#> Yellowtail flounder                 4      12               637             70
```

`dv_summary(prep, by = "area")` gives the same counts with the number of
records and prey taxa. Every predator has stomachs in both periods, but
four times fewer in 2018-2019. The areas are far from balanced: most
stomachs come from the Magdalen Shallows, and an empty cell (`NA`) is a
combination that was never sampled. A comparison across a covariate is
possible only for the predators that occur in more than one of its
levels.

## 3. One palette for every panel

Build the colors once, from the tree of all records, so that a taxon has
the same color in every panel.
[`dv_palette()`](https://sosthenea.github.io/DietView/reference/dv_palette.md)
gives each taxon one flat color:

``` r

tree_all <- dv_tree(prep)
pal <- dv_palette(tree_all$label)
length(pal)
#> [1] 418
```

The palette is keyed by taxon name, so it works for any tree built from
a subset of these records. With several hundred taxa its 20 colors are
reused, so check the hover label before reading a color as a taxon;
[`dv_palette_tree()`](https://sosthenea.github.io/DietView/reference/dv_palette_tree.md)
is the alternative that gives one hue per phylum and lighter tints below
it.

## 4. Cod in 2004-2006 and in 2018-2019

``` r

cod <- d[d$predator_common == "Atlantic cod", ]

t1 <- dv_build_tree(cod[cod$period %in% "2004-2006", ], prep$ranks,
                    weight_col = spec$weight)
t2 <- dv_build_tree(cod[cod$period %in% "2018-2019", ], prep$ranks,
                    weight_col = spec$weight)
```

``` r

dv_sunburst(t1, mode = "weight", colors = pal, title = "Atlantic cod, 2004-2006",
            subtitle = "share of prey weight")
```

``` r

dv_sunburst(t2, mode = "weight", colors = pal, title = "Atlantic cod, 2018-2019",
            subtitle = "share of prey weight")
```

How to read two panels side by side: both start at the same angle and
list taxa in the same order, so you read them in the same direction. A
taxon does not always sit at the same angle, though. If it is absent
from one period, every wedge after it moves round to close the gap. Use
color, not position, to find a taxon in both panels, and the hover
labels to read its share.

To compare numbers rather than pictures, put the two rank tables side by
side. Each column is a share of that period’s records (or weight),
unidentified records included, so each column adds up to 100:

``` r

side_by_side <- function(ta, tb, names, rank = "Class", n = 5) {
  a <- dv_rank_table(ta, rank)
  b <- dv_rank_table(tb, rank)
  a <- a[a$label != "NA", c("label", "pct_occ", "pct_w")]
  b <- b[b$label != "NA", c("label", "pct_occ", "pct_w")]
  m <- merge(a, b, by = "label", all = TRUE, suffixes = paste0("_", names))
  m[is.na(m)] <- 0
  m[, -1] <- round(m[, -1], 1)
  m[order(-m[[3]]), ][1:n, ]
}
side_by_side(t1, t2, c("p1", "p2"))
#>           label pct_occ_p1 pct_w_p1 pct_occ_p2 pct_w_p2
#> 18    Teleostei       26.6     49.3       15.2     59.0
#> 11 Malacostraca       54.4     38.3       67.2     35.8
#> 3      Bivalvia        1.8      2.7        0.3      0.1
#> 14   Polychaeta        7.4      2.7        8.5      2.5
#> 4   Cephalopoda        0.2      1.9        0.2      0.0
side_by_side(t1, t2, c("p1", "p2"), rank = "Species")
#>                  label pct_occ_p1 pct_w_p1 pct_occ_p2 pct_w_p2
#> 14     Clupea harengus        1.1     22.2        0.1      2.8
#> 5        Argis dentata        3.5      7.8        1.5      4.0
#> 11 Chionoecetes opilio        2.1      3.7       10.8      7.7
#> 47   Pandalus montagui        2.8      2.9        1.6      2.0
#> 21   Eualus macilentus        3.9      2.8        0.1      0.6
```

By weight, fish rise from 49.3% of the cod diet in 2004-2006 to 59% in
2018-2019, and crustaceans (Malacostraca) fall from 38.3% to 35.8%.
Below the class ring the change is larger: Atlantic herring, the
heaviest single prey of the first period (22.2% of the weight), falls to
2.8%. Before calling any of this a change in time, look at what else
differs between the two periods:

``` r

n_stom(cod, "period")
#>              2004-2006 2018-2019
#> Atlantic cod      2096       443
tapply(cod$stomach_id, list(cod$area, cod$period), function(z) length(unique(z)))
#>                   2004-2006 2018-2019
#> Baie des Chaleurs        88        11
#> Central                  93        60
#> Magdalen Shallows      1894       343
#> Northumberland           21        29
tapply(cod$stomach_id, list(cod$size_bin, cod$period), function(z) length(unique(z)))
#>           2004-2006 2018-2019
#> [0, 20)          91       104
#> [20, 35)        527       204
#> [35, 50)       1107        98
#> [50, 100]       357        35
```

Both periods were sampled mostly on the Magdalen Shallows, but the cod
themselves changed: fish under 20 cm make up 4% of the cod stomachs of
2004-2006 and 24% of those of 2018-2019. Small cod eat few fish, so the
pooled period panels compare not only two periods but two size
structures. The next section separates them.

## 5. Cod by length class and by area

Length varies within every area and period, so it can be read on its own
and then within each period. A small helper puts the stomach count next
to the share of fish (Teleostei) in each level:

``` r

fish_by <- function(x, v) {
  trees <- lapply(split(x, x[[v]]), function(s)
    dv_build_tree(s, prep$ranks, weight_col = spec$weight))
  out <- t(sapply(trees, function(t) {
    r <- dv_rank_table(t, "Class")
    c(fish_records_pct = round(sum(r$pct_occ[r$label == "Teleostei"]), 1),
      fish_weight_pct  = round(sum(r$pct_w[r$label == "Teleostei"]), 1))
  }))
  cbind(stomachs = n_stom(x, v)[1, rownames(out)], out)
}
by_size <- lapply(split(cod, cod$size_bin), function(x)
  dv_build_tree(x, prep$ranks, weight_col = spec$weight))

fish_share <- fish_by(cod, "size_bin")
fish_share
#>           stomachs fish_records_pct fish_weight_pct
#> [0, 20)        195              2.2            11.5
#> [20, 35)       731             18.9            29.5
#> [35, 50)      1205             25.0            35.3
#> [50, 100]      392             38.1            67.1
```

The share of fish in the cod diet rises steadily with cod length, from
11.5% of the prey weight below 20 cm to 67.1% at 50 cm and over. The two
ends of the size range, with the same palette:

``` r

dv_sunburst(by_size[["[0, 20)"]], mode = "weight", colors = pal,
            title = "Atlantic cod, under 20 cm", subtitle = "share of prey weight")
```

``` r

dv_sunburst(by_size[["[50, 100]"]], mode = "weight", colors = pal,
            title = "Atlantic cod, 50 cm and over", subtitle = "share of prey weight")
```

Now the period comparison within each length class:

``` r

within <- lapply(split(cod, cod$period), fish_by, v = "size_bin")
within
#> $`2004-2006`
#>           stomachs fish_records_pct fish_weight_pct
#> [0, 20)         91              1.3            11.7
#> [20, 35)       527             19.5            24.6
#> [35, 50)      1107             26.0            34.6
#> [50, 100]      357             38.5            65.7
#> 
#> $`2018-2019`
#>           stomachs fish_records_pct fish_weight_pct
#> [0, 20)        104              3.2            10.8
#> [20, 35)       204             16.6            46.6
#> [35, 50)        98             13.2            42.7
#> [50, 100]       35             31.9            80.5
```

Within length classes the rise of fish is clearer than in the pooled
panels. Cod of 20 to 35 cm took 24.6% of their prey weight as fish in
2004-2006 and 46.6% in 2018-2019; cod of 35 to 50 cm 34.6% and 42.7%.
The pooled difference was damped because 2018-2019 has many more small
cod, which eat few fish. Note how small some cells of 2018-2019 are: 35
stomachs of cod of 50 cm and over.

By area:

``` r

fish_by(cod, "area")
#>                   stomachs fish_records_pct fish_weight_pct
#> Baie des Chaleurs       99             20.5            36.3
#> Central                153             11.8            49.5
#> Magdalen Shallows     2237             26.2            50.9
#> Northumberland          50              6.6             8.3
```

Fish make up 50.9% of the cod prey weight on the Magdalen Shallows and
49.5% in the central Gulf, but only 8.3% in the Northumberland Strait,
from 50 stomachs. The strait is shallow and warm, and the cod caught
there are mostly small, so area, like period, is entangled with predator
size. A table of stomachs by area and length class (`n_stom()` on a
crossed variable, or the crossed panels below) is the first thing to
look at before interpreting any of these differences.

## 6. Crossing two covariates

Often the question is one covariate within another, as in section 5:
does the diet of large cod differ between periods in the same way as
that of small ones? First count what each combination holds:

``` r

cells <- tapply(cod$stomach_id, list(cod$size_bin, cod$period),
                function(z) length(unique(z)))
cells
#>           2004-2006 2018-2019
#> [0, 20)          91       104
#> [20, 35)        527       204
#> [35, 50)       1107        98
#> [50, 100]       357        35
```

Crossing divides the sample quickly. The largest cod of 2018-2019 come
from only 35 stomachs. Decide in advance how many stomachs a cell needs
before you interpret it, and report that number with the figure. With a
minimum of 50 stomachs, for example, the cells to read are:

``` r

which(cells >= 50, arr.ind = TRUE)
#>           row col
#> [0, 20)     1   1
#> [20, 35)    2   1
#> [35, 50)    3   1
#> [50, 100]   4   1
#> [0, 20)     1   2
#> [20, 35)    2   2
#> [35, 50)    3   2
```

Draw a cell only when it passes:

``` r

sub <- cod[cod$size_bin == "[20, 35)" & cod$period %in% "2018-2019", ]
tc  <- dv_build_tree(sub, prep$ranks, weight_col = spec$weight)
dv_sunburst(tc, mode = "occurrence", colors = pal,
            title = "Atlantic cod, 20-35 cm, 2018-2019",
            subtitle = paste(length(unique(sub$stomach_id)), "stomachs; share of prey records"))
```

The Shiny app does the same interactively: choose a covariate under
**Facet by covariate** and a second one under **Cross with**, and it
draws one panel per combination (`run_dietview(prep)`).

## 7. A missing level is not an unidentified prey

Two kinds of `NA` appear in this article, and they mean different
things.

A covariate `NA` is a record that belongs to no level of the covariate:
here the 52 cod records from fish whose length was not recorded, which
have no length class. They are not in any length panel. The dashboard
leaves such records out of that covariate’s row of panels, and the Shiny
app shows them in a separate “NA” panel, so you can see what was set
aside.

A taxonomic `NA` is a prey record not identified to a rank: a white
wedge inside every panel, kept so that each ring still adds up to 100%.
It has nothing to do with the covariates:

``` r

c(size_bin_na_records_cod = sum(is.na(cod$size_bin)),
  class_na_records_cod    = sum(is.na(cod$class)))
#> size_bin_na_records_cod    class_na_records_cod 
#>                      52                     834
```

Report the first as a sample size (“52 cod records had no predator
length and were not assigned a length class”) and the second as an
identification share (“7.4% of the cod prey records were not identified
to class”).

## 8. All strata in one file

[`dv_build_html()`](https://sosthenea.github.io/DietView/reference/dv_build_html.md)
writes every comparison into one HTML file: `strata` gives each
covariate its own row of sunbursts, and `cross` adds crossed rows.
`cross = list(c(inner, outer))` reads “inner within outer”: one row per
level of `outer`, one sunburst per level of `inner` in that row.

``` r

dv_build_html(prep, output = file.path(tempdir(), "sgsl_by_strata.html"),
              strata = c("period", "area", "size_bin"),
              cross  = list(c("size_bin", "period"),    # length classes within periods
                            c("size_bin", "area")),     # length classes within areas
              length_col = "length_cm")
```

The dashboard draws every cell that holds records, whatever its size,
and shows the number of stomachs in each. The small-cell rule is yours
to apply when you read it. By default the build stays offline; see the
species-cards article for predator photos from iNaturalist, with their
authors and licenses.
