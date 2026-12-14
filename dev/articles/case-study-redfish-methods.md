# Case study 06: two methods on the same stomachs, beaked redfish of the northern Gulf of St. Lawrence

Case study 06 · Paired observations

Visual and COI examination of redfish stomachs

[← All scientific case
studies](https://sosthenea.github.io/DietView/dev/articles/stomach-content-case-studies.md)

[All case
studies](https://sosthenea.github.io/DietView/dev/articles/stomach-content-case-studies.md)

## Question, source and sampling unit

Visual examination of stomach contents and DNA metabarcoding see
different things. Visual examination weighs what is still recognizable,
and DNA detects what has been digested beyond recognition. Neither one
is the true diet. When both methods are applied to the **same
stomachs**, the useful questions are paired ones:

- which prey does each method detect;
- in how many stomachs does each method detect it;
- does a prey’s share of the diet depend on the method;
- how much do these answers depend on the choices made when cleaning the
  reads?

This article answers these questions with DietView, using the public
data of Brown-Vuillemin et al. (2025). The study examined 185 beaked
redfish (*Sebastes mentella* and *S. fasciatus*) from the estuary and
northern Gulf of St. Lawrence twice: visually at the Maurice-Lamontagne
Institute, with prey weighed in grams, and by COI DNA metabarcoding.
Three objects ship with the package, released under CC0 (see
[`?gsl_redfish_sca`](https://sosthenea.github.io/DietView/dev/reference/gsl_redfish_sca.md)):

- `gsl_redfish_sca`: the visual examination;
- `gsl_redfish_dna`: the sequence reads;
- `gsl_redfish_lineage`: one WoRMS lineage, frozen, for the names of
  both methods.

This is a secondary analysis of the published taxon tables. It is
**not** a rerun of the sequence pipeline and does not reproduce the
authors’ figures.

**Unit:** one `sample_id` (stomach), shared by both tables.
**Quantities:** prey mass (g) for the visual method; reads, then
relative read abundance (RRA) per stomach, for DNA. **Covariate:**
`size_class`.

``` r

library(DietView)
ranks <- c("kingdom", "phylum", "class", "order", "family", "genus", "species")
lin <- gsl_redfish_lineage[c("prey_name", ranks)]
c(stomachs = length(unique(gsl_redfish_sca$sample_id)),
  visual_records = nrow(gsl_redfish_sca), dna_records = nrow(gsl_redfish_dna),
  paired = length(intersect(gsl_redfish_sca$sample_id, gsl_redfish_dna$sample_id)))
#>       stomachs visual_records    dna_records         paired 
#>            185            287           2695            185
table(gsl_redfish_sca$size_class[!duplicated(gsl_redfish_sca$sample_id)])
#> 
#>  < 20 cm 20-30 cm >= 30 cm 
#>       95       53       37
```

## The visual examination

The visual records are prepared as any stomach-content table. Fourteen
records of unidentifiable prey have no name. They are kept as
unidentified material (that is the warning), so every ring of the
sunburst still accounts for all the prey mass found.

``` r

spec_v <- dv_spec(predator = "predator", predator_latin = "predator_latin",
                  stomach = "sample_id", prey_name = "prey_name",
                  weight = "prey_weight_g", covariates = "size_class")
vis <- dv_prepare(gsl_redfish_sca, spec_v, taxonomy = "table", lineage = lin,
                  verbose = FALSE)
#> Warning: 14 record(s) have no usable prey key and cannot be placed in any
#> taxon.
dv_resolution(vis)
#>   finest_rank n_records     weight p_records  p_weight
#> 1      Phylum        40  4.7505876 13.937282 10.242435
#> 2       Class         7  0.8084913  2.439024  1.743136
#> 3       Order        36  2.8311037 12.543554  6.103960
#> 4      Family         9  0.8857981  3.135889  1.909812
#> 5       Genus       126 12.6090549 43.902439 27.185568
#> 6     Species        55 21.9154286 19.163763 47.250438
#> 7  Unresolved        14  2.5809652  4.878049  5.564652
```

About half the prey mass is identified to species. The rest stops at
genus, order or phylum, which is typical of digested crustaceans.

## What is in the reads

A metabarcoding table is not a diet yet. Before any summary, we look at
what the reads were assigned to, by kingdom:

``` r

d0 <- merge(gsl_redfish_dna, gsl_redfish_lineage, by = "prey_name", all.x = TRUE)
k <- ifelse(is.na(d0$kingdom), "(not placed)", d0$kingdom)
round(100 * tapply(d0$reads, k, sum) / sum(d0$reads), 2)
#> (not placed)     Animalia    Chromista        Fungi      Plantae     Protozoa 
#>         0.09        91.84         4.18         3.89         0.00         0.00
```

Some of these reads cannot be prey of a redfish, and some can be but
should not be counted as such:

| Group | Why it is removed |
|----|----|
| *Sebastes* | the predator’s own DNA (host). Its reads cannot be told from cannibalism, so it is removed and the choice is stated |
| Nematoda (*Anisakis*) | a parasite, not a prey |
| Fungi, Insecta, Collembola, Psocodea, Mammalia, Amoebozoa, Rotifera | laboratory, freshwater or terrestrial contaminants |
| Chromista, Plantae (dinoflagellates, diatoms, algae) | almost certainly the prey of the prey (secondary predation) or the water; excluded here, and that is a choice to report |
| reads with no assignment | unresolved |

Some stomachs also yielded very few reads: a few dozen to a few hundred,
against about 100,000 for a typical stomach. With so few reads, one or
two stray sequences can change their proportions completely.

``` r

depth <- tapply(d0$reads, d0$sample_id, sum)
summary(depth)
#>    Min. 1st Qu.  Median    Mean 3rd Qu.    Max. 
#>      57   52875  116806  104013  154998  230240
```

[`dv_filter_reads()`](https://sosthenea.github.io/DietView/dev/reference/dv_filter_reads.md)
applies these removals, then a minimum depth per stomach and a
per-stomach abundance threshold. It runs them in a fixed order and logs
what each step removed:

``` r

not_prey <- c("Sebastes", "Nematoda", "Fungi", "Insecta", "Collembola",
              "Psocodea", "Mammalia", "Amoebozoa", "Rotifera", "Chromista",
              "Plantae")
d <- dv_filter_reads(d0, sample = "sample_id", reads = "reads",
                    exclude = not_prey, drop_unresolved = TRUE,
                    min_sample_reads = 1000, min_rra = 0.01)
attr(d, "read_filter")
#>               step records_removed reads_removed samples_emptied
#> 1          exclude             589       1609823               0
#> 2       unresolved              87          7358               0
#> 3 min_sample_reads              86          2122              12
#> 4  min_taxon_share               0             0               0
#> 5        min_reads               0             0               0
#> 6          min_rra            1419        112381               0
```

Exclusion runs first, so the depth and the 1 % threshold are measured on
each stomach’s prey reads, not on a total inflated by host DNA. The
published reads already had the negative controls of the study
subtracted (Brown-Vuillemin et al. 2025), so `blanks` is not needed
here. With raw pipeline output, give the identifiers of the extraction
and PCR blanks to `blanks =`, and the largest count of each taxon in a
blank is subtracted from every stomach. The reads that are kept become
relative read abundance per stomach in
[`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md):

``` r

spec_d <- dv_spec(predator = "predator", predator_latin = "predator_latin",
                  stomach = "sample_id", prey_name = "prey_name",
                  weight = "reads", weight_type = "rra",
                  covariates = "size_class")
dna <- dv_prepare(d, spec_d, taxonomy = "columns", verbose = FALSE)
dv_resolution(dna)
#>   finest_rank n_records     weight p_records  p_weight
#> 1      Phylum        17  5.6915479  3.307393  3.289912
#> 2       Order        22  4.5054865  4.280156  2.604327
#> 3       Genus       161 78.6924790 31.322957 45.486982
#> 4     Species       302 83.2969402 58.754864 48.148520
#> 5  Unresolved        12  0.8135464  2.334630  0.470258
```

Most DNA records reach species (59 %, against 19 % of the visual
records), and DNA names many more species. In shares of the diet, each
method reaches species for about half of its material: visual
examination identifies the large prey well, and DNA identifies the small
ones.

## The threshold is a result, not a detail

The occurrence of a prey depends on the read threshold that defines a
detection (Deagle et al. 2019), and the commonly used thresholds change
the ecological interpretation (Littleford-Colquhoun et al. 2022).
DietView makes the threshold cheap to vary, so it can be reported as a
sensitivity rather than hidden:

``` r

sweep <- do.call(rbind, lapply(c(0, 0.001, 0.01, 0.05), function(th) {
  di <- dv_filter_reads(d0, "sample_id", "reads", exclude = not_prey,
                       drop_unresolved = TRUE, min_sample_reads = 1000,
                       min_rra = th, verbose = FALSE)
  pi <- dv_prepare(di, spec_d, taxonomy = "columns", verbose = FALSE)
  cmp <- dv_compare_methods(vis, pi, rank = "order", labels = c("Visual", "DNA"))
  data.frame(min_rra = th,
             dna_records = nrow(di),
             dna_species = length(unique(stats::na.omit(di$species))),
             fo_calanoida = round(cmp$fo_b[cmp$taxon == "Calanoida"], 1),
             fo_amphipoda = round(cmp$fo_b[cmp$taxon == "Amphipoda"], 1),
             schoener = round(attr(cmp, "schoener"), 2),
             jaccard = round(attr(cmp, "jaccard_mean"), 2))
}))
sweep
#>   min_rra dna_records dna_species fo_calanoida fo_amphipoda schoener jaccard
#> 1   0.000        1933          83         96.5         63.0     0.57    0.21
#> 2   0.001         809          58         67.6         26.0     0.57    0.51
#> 3   0.010         514          40         59.0         16.2     0.57    0.62
#> 4   0.050         370          24         55.5         11.0     0.57    0.66
```

Without a threshold, DNA “detects” Calanoida in nearly every stomach and
Amphipoda in most of them, often from a handful of reads. At 1 % those
frequencies come much closer to the visual ones, and the number of
species detected halves. The Schoener overlap of the diet shares hardly
moves, because low-abundance records carry almost no RRA. The
per-stomach agreement of the prey lists (Jaccard) does move a lot:
occurrence-based conclusions are the fragile ones. The rest of this
article uses 1 %.

## Paired comparison at order

The stomachs dropped for low depth are left out of the visual side too:
only the stomachs present in both datasets are compared. The bootstrap
resamples the stomachs, keeping each stomach’s two methods together, and
gives 95 % intervals for each frequency, each share and each difference
(DNA minus visual).

``` r

cmp <- dv_compare_methods(vis, dna, rank = "order", labels = c("Visual", "DNA"),
                          ci = TRUE, n_boot = 999, seed = 2025)
round_df <- function(x) { n <- vapply(x, is.numeric, TRUE); x[n] <- lapply(x[n], round, 1); x }
round_df(head(cmp[, c("taxon", "fo_a", "fo_b", "fo_diff_lo", "fo_diff_hi",
                      "n_both", "n_only_a", "n_only_b")], 12))
#>                    taxon fo_a fo_b fo_diff_lo fo_diff_hi n_both n_only_a
#> 1              Calanoida 48.6 59.0        5.2       15.6     82        2
#> 2               Decapoda 22.0 38.7       10.4       23.1     36        2
#> 3                 Mysida 13.3 28.3        9.2       20.8     21        2
#> 4              Amphipoda 18.5 16.2       -8.1        3.5     16       16
#> 5            Perciformes  2.3 14.5        6.9       17.3      4        0
#> 6           Euphausiacea  5.8  6.9        0.0        2.9     10        0
#> 7  Polychaeta (no order)  0.0  4.0        1.2        7.0      0        0
#> 8            Halocyprida  0.0  3.5        1.2        6.4      0        0
#> 9             Gadiformes  0.0  2.3        0.6        4.6      0        0
#> 10             Pteropoda  0.0  2.3        0.6        4.6      0        0
#> 11             Sepiolida  0.6  1.7        0.0        2.9      1        0
#> 12         Aphragmophora  0.0  1.7        0.0        3.5      0        0
#>    n_only_b
#> 1        20
#> 2        31
#> 3        28
#> 4        12
#> 5        21
#> 6         2
#> 7         7
#> 8         6
#> 9         4
#> 10        4
#> 11        2
#> 12        3
round_df(head(cmp[, c("taxon", "share_a", "share_b", "share_diff_lo",
                      "share_diff_hi", "detected_by")], 12))
#>                    taxon share_a share_b share_diff_lo share_diff_hi
#> 1              Calanoida    21.4    44.3          14.8          29.5
#> 2               Decapoda    55.0    22.7         -43.0         -20.4
#> 3                 Mysida     3.0    14.8           7.5          16.2
#> 4              Amphipoda     9.5     5.0         -10.8           0.7
#> 5            Perciformes     0.8     4.6           1.8           6.1
#> 6           Euphausiacea    10.0     3.5         -15.4          -0.2
#> 7  Polychaeta (no order)     0.0     1.3           0.1           2.9
#> 8            Halocyprida     0.0     0.6           0.0           1.4
#> 9             Gadiformes     0.0     0.4           0.0           1.1
#> 10             Pteropoda     0.0     0.4           0.0           1.0
#> 11             Sepiolida     0.3     0.7           0.0           1.1
#> 12         Aphragmophora     0.0     0.5           0.0           1.5
#>    detected_by
#> 1         both
#> 2         both
#> 3         both
#> 4         both
#> 5         both
#> 6         both
#> 7          DNA
#> 8          DNA
#> 9          DNA
#> 10         DNA
#> 11        both
#> 12         DNA
attr(cmp, "summary")
#>   n_units n_units_a n_units_b n_empty_a n_empty_b  schoener jaccard_mean
#> 1     173       173       173        27         0 0.5670456    0.6206166
#>   schoener_lo schoener_hi jaccard_lo jaccard_hi n_boot n_boot_valid_share_a
#> 1   0.5039832   0.6532043  0.5668401  0.6811464    999                  999
#>   n_boot_valid_share_b n_boot_valid_schoener n_boot_valid_jaccard n_boot_valid
#> 1                  999                   999                  999          999
#>   conf
#> 1 0.95
```

## Independent paired detection benchmark

The prepared data are used as inputs to an independent base R
calculation of the paired order detections. The denominator is the
intersection of sample IDs, including units without an identified order
in either method.

``` r

ids <- intersect(unique(vis$data$sample_id),unique(dna$data$sample_id))
presence <- function(d, ids, taxa) {
  d <- unique(d[d$sample_id %in% ids & !is.na(d$order),c("sample_id","order")])
  m <- table(factor(d$sample_id,levels=ids),factor(d$order,levels=taxa))
  m>0
}
# Compare unqualified order labels only; ambiguous paths need a reviewed crosswalk.
taxa <- cmp$taxon[!grepl("[",cmp$taxon,fixed=TRUE)]
A <- presence(vis$data,ids,taxa)
B <- presence(dna$data,ids,taxa)
ii <- match(taxa,cmp$taxon)
errors <- c(FO_visual=max(abs(100*colMeans(A)-cmp$fo_a[ii])),
            FO_DNA=max(abs(100*colMeans(B)-cmp$fo_b[ii])),
            shared=max(abs(colSums(A&B)-cmp$n_both[ii])))
stopifnot(length(ids)==attr(cmp,"n_units"),all(errors<1e-8))
errors
#>    FO_visual       FO_DNA       shared 
#> 3.552714e-15 7.105427e-15 0.000000e+00
```

This tests the paired arithmetic, not biological detection accuracy.

A difference whose interval excludes 0 is one these 173 stomachs
support. The intervals are not adjusted for the number of orders
compared, so read them as a guide, not as a series of tests.

Read the table row by row:

- **Calanoida, Decapoda, Mysida**: both methods find them. DNA finds
  them in more stomachs (`n_only_b`), which may include digested
  material; detection differences alone do not establish why.
- **Amphipoda**: visual examination finds them alone in many stomachs
  (`n_only_a`). Most of that amphipod DNA is there but falls under the 1
  % threshold (without a threshold, `n_only_a` drops to a few stomachs).
  Detection is not a one-way gain, and the threshold decides part of it.
- **Decapoda**: half the visual prey mass, but a fifth of the DNA
  signal. Mass and RRA are different currencies. A large shrimp weighs a
  lot and does not necessarily yield more DNA than copepods.
- **Orders found by DNA alone** (polychaetes, ostracods, pteropods,
  chaetognaths, small fishes): mostly soft or small prey that leave
  nothing recognizable.

27 stomachs have no visual prey identified to order: their contents
stopped at Crustacea, Copepoda or “unidentified”. They count in the
denominators of both frequencies but cannot hold a detection at this
rank.

``` r

dv_compare_methods(vis, dna, rank = "order", labels = c("Visual", "DNA"),
                   plot = TRUE, metric = "fo")
```

``` r

dv_compare_methods(vis, dna, rank = "order", labels = c("Visual", "DNA"),
                   plot = TRUE, metric = "share")
```

## Is the size-related shift method dependent?

The study asked whether both methods see redfish move from copepods to
shrimp as they grow. `by =` repeats the paired comparison within each
size class:

``` r

bs <- dv_compare_methods(vis, dna, rank = "order", labels = c("Visual", "DNA"),
                         by = "size_class")
key <- bs[bs$taxon %in% c("Calanoida", "Decapoda"),
          c("size_class", "taxon", "fo_a", "fo_b", "share_a", "share_b")]
round_df(key[order(key$taxon, key$size_class), ])
#>    size_class     taxon fo_a fo_b share_a share_b
#> 1     < 20 cm Calanoida 63.1 75.0    41.4    57.1
#> 37   >= 30 cm Calanoida 24.3 21.6     0.7    16.7
#> 18   20-30 cm Calanoida 42.3 59.6     9.8    44.1
#> 3     < 20 cm  Decapoda  6.0 31.0    23.4    12.6
#> 35   >= 30 cm  Decapoda 56.8 56.8    85.3    47.1
#> 19   20-30 cm  Decapoda 23.1 38.5    76.0    21.1
round_df(attr(bs, "summary")[, c("size_class", "n_units", "schoener", "jaccard_mean")])
#>   size_class n_units schoener jaccard_mean
#> 1    < 20 cm      84      0.7          0.6
#> 2   20-30 cm      52      0.4          0.6
#> 3   >= 30 cm      37      0.6          0.8
```

Both methods see the shift in the shares. The copepod (Calanoida) share
falls and the shrimp (Decapoda) share rises from small to large redfish,
by mass and by RRA alike.

For occurrence, the read threshold decides. With the 1 % threshold used
here, DNA finds copepods in about a fifth of the large redfish, as
visual examination does. Without a per-stomach threshold
(`min_rra = 0`), DNA finds copepods in almost every redfish of every
size, and the shift disappears. The authors applied a 0.1 % threshold to
the pooled reads, not to each stomach, and concluded that DNA occurrence
cannot show the size-related shift. Here, the per-stomach threshold
recovers it. Copepod reads in a large redfish are mostly traces, perhaps
from copepods eaten by its shrimp and krill prey, and a threshold set
per stomach removes them.

## Compare at a rank both methods reach

At species, the comparison mixes two effects: what each method detects
and how far it identifies. The visual method names *Pasiphaea
multidentata* in about one stomach in ten. Most DNA reads of that shrimp
were assigned only to the genus *Pasiphaea*, because they matched
several species equally well. At species, DNA seems to miss it:

``` r

sp <- dv_compare_methods(vis, dna, rank = "species", labels = c("Visual", "DNA"))
table(sp$detected_by)
#> 
#>   both    DNA Visual 
#>      7     33      2
sp[sp$taxon == "Pasiphaea multidentata", c("taxon", "fo_a", "fo_b", "detected_by")]
#>                    taxon     fo_a      fo_b detected_by
#> 5 Pasiphaea multidentata 11.56069 0.5780347        both
gn <- dv_compare_methods(vis, dna, rank = "genus", labels = c("Visual", "DNA"))
gn[gn$taxon == "Pasiphaea", c("taxon", "fo_a", "fo_b", "n_both", "detected_by")]
#>       taxon     fo_a     fo_b n_both detected_by
#> 2 Pasiphaea 11.56069 30.63584     19        both
```

At genus, DNA finds *Pasiphaea* in almost three times as many stomachs
as visual examination does. Make detection claims at the finest rank
that **both** methods resolve, and keep species-level claims for the
gain in resolution.

## The two diets side by side

``` r

dv_sunburst(dv_tree(vis), mode = "weight", title = "Visual examination",
            subtitle = "share of prey mass, all 185 stomachs")
```

``` r

dv_sunburst(dv_tree(dna), mode = "weight", title = "COI DNA metabarcoding",
            subtitle = "mean relative read abundance, reads >= 1% of each stomach")
```

The same comparison can be made within each size class by subsetting
both prepared objects
(`vis$data <- vis$data[vis$data$size_class == "< 20 cm", ]`, and the
same for `dna`) before calling
[`dv_compare_methods()`](https://sosthenea.github.io/DietView/dev/reference/dv_compare_methods.md).

## How this compares with the published analysis

This article does not reproduce the authors’ figures, for three reasons.

1.  **Different measures.** The visual importance in the paper is the
    percentage fullness index (%FI), prey mass standardized by the
    length of each fish. The public data do not include fish lengths, so
    %W is used here. The paper’s %RRA pools the reads of all stomachs
    (`weight_type = "reads"` in DietView). The mean of per-stomach
    proportions used here (`"rra"`) gives each stomach the same weight.

2.  **Different filters.** The paper kept the taxa holding at least 0.1
    % of all reads, pooled over stomachs. It then removed unassigned and
    “Arthropoda” reads, the parasite *Anisakis simplex*, the chaetognath
    *Eukrohnia hamata* and *Sebastes*.
    [`dv_filter_reads()`](https://sosthenea.github.io/DietView/dev/reference/dv_filter_reads.md)
    does the same with `min_taxon_share`:

    ``` r

    paper <- dv_filter_reads(d0, "sample_id", "reads",
      exclude = c("Sebastes", "Anisakis simplex", "Eukrohnia hamata", "Arthropoda"),
      match_cols = c("genus", "prey_name"), drop_unresolved = TRUE,
      min_taxon_share = 0.001, verbose = FALSE)
    pooled <- tapply(d0$reads, d0$prey_name, sum) / sum(d0$reads)
    c(taxa_at_0.1_percent = sum(pooled >= 0.001), taxa_kept = length(unique(paper$prey_name)))
    #> taxa_at_0.1_percent           taxa_kept 
    #>                  29                  27
    fo <- function(sp) round(100 * length(unique(paper$sample_id[paper$prey_name == sp])) / 185, 1)
    sapply(c("Melanostigma atlanticum", "Boreomysis arctica", "Pandalus borealis",
             "Calanus hyperboreus"), fo)
    #> Melanostigma atlanticum      Boreomysis arctica       Pandalus borealis 
    #>                    21.6                    35.7                    17.3 
    #>     Calanus hyperboreus 
    #>                    89.2
    ```

    As in the paper, 29 taxa pass the 0.1 % threshold. The frequency of
    occurrence of *Melanostigma atlanticum* matches the published value
    exactly (21.6 %). *Boreomysis arctica* and *Pandalus borealis* come
    within about one point of it, and *Calanus hyperboreus* within a
    few.

3.  **A different version of the table.** The deposited table
    (December 2022) does not hold the same taxa as the paper’s Table 1.
    It keeps dinoflagellate and fungal reads, assigns most *Pasiphaea*
    and *Calanus* reads only to the genus, and has no *Themisto
    compressa*. The paper’s final assignment used a reference library
    downloaded in September 2023. The public table therefore most likely
    comes from an earlier run of the pipeline. Anyone who needs the
    published numbers exactly should ask the authors for the final
    table.

None of this changes the article’s point, which is about method: how to
clean the reads, pair the stomachs and report the uncertainty.

## What to report

- The two methods, the paired units (`n_units`) and the units without
  prey at the compared rank in each method.
- Every exclusion of
  [`dv_filter_reads()`](https://sosthenea.github.io/DietView/dev/reference/dv_filter_reads.md)
  and why (host, parasites, contaminants, secondary prey), with the log
  of reads and records removed.
- The minimum depth per sample and the read threshold, with a
  sensitivity to the threshold, as above.
- Bootstrap intervals for the frequencies, shares and their differences.
- The rank of the comparison, chosen so both methods resolve it.
- That mass and RRA are different currencies. A difference in share is
  not an error of either method.

## References

Brown-Vuillemin, S., Bernatchez, L., Normandeau, E., Hernandez, C.,
Chabot, D., Tremblay, R., Sirois, P., Nozères, C., & Robert, D. (2025).
DNA metabarcoding improves the taxonomic resolution of visually
determined diet composition of beaked redfish (*Sebastes* sp.).
*Environmental DNA*, 7, e70045. <https://doi.org/10.1002/edn3.70045>.
Data: <https://doi.org/10.5061/dryad.37pvmcvpr> (CC0).

Deagle, B. E., Thomas, A. C., McInnes, J. C., Clarke, L. J., Vesterinen,
E. J., Clare, E. L., Kartzinel, T. R., & Eveson, J. P. (2019). Counting
with DNA in metabarcoding studies: how should we convert sequence reads
to dietary data? *Molecular Ecology*, 28, 391-406.
<https://doi.org/10.1111/mec.14734>

Littleford-Colquhoun, B. L., Freeman, P. T., Sackett, V. I., Tulloss, C.
V., McGarvey, L. M., Geremia, C., & Kartzinel, T. R. (2022). The
precautionary principle and dietary DNA metabarcoding: commonly used
abundance thresholds change ecological interpretation. *Molecular
Ecology*, 31, 1615-1626. <https://doi.org/10.1111/mec.16352>
