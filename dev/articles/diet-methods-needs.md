# Which diet question, which DietView tool: the documented needs

## Why this page

Predator diets are no longer measured from stomach contents alone. In
the Gulf of St. Lawrence and elsewhere, the same diet now comes from
several kinds of material:

- visual examination of stomachs;
- DNA barcodes of the items that cannot be recognized;
- DNA metabarcoding of whole stomachs or scats;
- hard parts in scats;
- tissue tracers, such as stable isotopes and fatty acids.

A review counted 101 publications combining DNA metabarcoding and fish
diet between 2011 and 2025, and noted that the lack of standard methods
slows the use of metabarcoding in routine monitoring (Liang et
al. 2026).

This page starts from the needs that published studies describe. For
each one, it names the DietView tool that answers it, the worked example
to follow, and what DietView does **not** do.

DNA does not make the taxonomy problem disappear. In the redfish case
study, about 40 % of the DNA records, and half of the DNA signal, stop
at the genus or above: reads matching several species equally well are
assigned to the genus they share, species missing from the reference
library cannot be named, and short markers do not separate every pair of
close species. What DNA adds is a different set of problems: reads that
are not prey, thresholds that change the conclusions, and names that
must be brought to the same taxonomy as the visual identifications
before the two can be compared. DietView is built for that step. Generic
tools for sequence data (phyloseq, metacoder, metabaR) handle the
communities of reads; they do not compute diet metrics, compare diet
methods on the same stomachs, or harmonize prey names with a review log.

## The needs and the tools

| Documented need | Example in the literature | DietView | Worked example |
|----|----|----|----|
| Describe a diet from stomach contents, unidentified material included | Southern Gulf bottom-trawl survey; ICES Stomach Content Database | [`dv_prepare()`](https://sosthenea.github.io/DietView/dev/reference/dv_prepare.md), [`dv_tree()`](https://sosthenea.github.io/DietView/dev/reference/dv_tree.md), [`dv_sunburst()`](https://sosthenea.github.io/DietView/dev/reference/dv_sunburst.md), [`dv_export_dashboard()`](https://sosthenea.github.io/DietView/dev/reference/dv_export_dashboard.md) | [CADI explorer](https://sosthenea.github.io/DietView/dev/articles/cadi-explorer.md), [ICES](https://sosthenea.github.io/DietView/dev/articles/case-study-ices.md) |
| Add DNA barcodes for items that could not be recognized, in the same stomach table | Atlantic bluefin tuna, southern Gulf, 2018-2023: barcoded items merged into the stomach records (Turcotte et al. 2023; DFO open data) | No new function: the barcode refines the prey name; an `id_method` column records how each item was identified, and `dv_resolution(by = "id_method")` reports it | [Below](#barcodes-inside-a-stomach-table) |
| Turn a metabarcoding table (ASV/OTU, wide) into a diet | Salish Sea harbour seals (Thomas et al. 2022) | [`dv_wide_to_long()`](https://sosthenea.github.io/DietView/dev/reference/dv_wide_to_long.md), [`dv_parse_lineage()`](https://sosthenea.github.io/DietView/dev/reference/dv_parse_lineage.md), `dv_spec(weight_type = "rra")` | [Salish Sea seals](https://sosthenea.github.io/DietView/dev/articles/case-study-dna-seals.md), [ASV pipeline](https://sosthenea.github.io/DietView/dev/articles/case-study-asv-pipeline.md) |
| Remove host DNA, parasites and contaminants, and choose a read threshold that is reported | Deagle et al. (2019); Littleford-Colquhoun et al. (2022) | [`dv_filter_reads()`](https://sosthenea.github.io/DietView/dev/reference/dv_filter_reads.md), with a per-step log | [Redfish](https://sosthenea.github.io/DietView/dev/articles/case-study-redfish-methods.md) |
| Compare two methods on the same stomachs or scats | Beaked redfish, estuary and northern Gulf: visual examination vs COI metabarcoding (Brown-Vuillemin et al. 2025); grey seal scats: hard parts vs DNA (McCosker et al. 2024); bluefin tuna: visual inventory vs COI and 18S (Günther et al. 2021) | [`dv_compare_methods()`](https://sosthenea.github.io/DietView/dev/reference/dv_compare_methods.md) | [Redfish](https://sosthenea.github.io/DietView/dev/articles/case-study-redfish-methods.md) |
| Report frequency of occurrence and relative read abundance side by side | Deagle et al. (2019) | [`dv_foodweb()`](https://sosthenea.github.io/DietView/dev/reference/dv_foodweb.md) (`pct_fo` and `pct_weight` = mean RRA), [`dv_compare_methods()`](https://sosthenea.github.io/DietView/dev/reference/dv_compare_methods.md) | [Salish Sea seals](https://sosthenea.github.io/DietView/dev/articles/case-study-dna-seals.md) |
| See where identification stops (species, genus, coarser) for each method or marker | Redfish: about half the DNA signal stops at the genus (Brown-Vuillemin et al. 2025) | `dv_resolution(by = )` | [Redfish](https://sosthenea.github.io/DietView/dev/articles/case-study-redfish-methods.md) |
| Resolve names across kingdoms, flag homonyms and fuzzy matches | Every study mixing marine prey with contaminant or terrestrial reads | [`dv_taxonomy_worms()`](https://sosthenea.github.io/DietView/dev/reference/dv_taxonomy_worms.md), [`dv_taxonomy_gbif()`](https://sosthenea.github.io/DietView/dev/reference/dv_taxonomy_gbif.md), [`dv_taxonomy_report()`](https://sosthenea.github.io/DietView/dev/reference/dv_taxonomy_report.md) | [WoRMS](https://sosthenea.github.io/DietView/dev/articles/taxonomy-worms.md) |
| Combine several DNA markers and say how | Salish Sea harbour seals, 16S and COI (Thomas et al. 2022) | Your combination, brought in with `dv_spec(weight_type = "proportion", merge_note = )`; [`dv_compare_methods()`](https://sosthenea.github.io/DietView/dev/reference/dv_compare_methods.md) to compare combinations | [Below](#several-dna-markers-on-the-same-samples) |
| Diets of other units: scats, pellets, regurgitates | Hard-part analyses of seal scats | `dv_spec(unit_label = "scat")` | [Prey remains](https://sosthenea.github.io/DietView/dev/articles/case-study-morphological-remains.md) |

## Barcodes inside a stomach table

When only the unrecognizable items are barcoded, the result is still a
stomach-content table. The bluefin tuna data of the southern Gulf work
this way: the items identified by DNA are merged into the stomach
records and used in every analysis. DietView needs nothing new for this.
Keep one column that says how each item was identified, and report it:

``` r

library(DietView)
x <- data.frame(
  stomach = c("t1", "t1", "t2", "t2", "t3"),
  predator = "Atlantic bluefin tuna",
  prey = c("Scomber scombrus", "Clupea harengus", "Scomber scombrus",
           "Illex illecebrosus", "Ammodytes"),
  id_method = c("visual", "DNA barcode", "visual", "visual", "DNA barcode"),
  weight_g = c(850, 120, 640, 90, 15))
lin <- data.frame(
  prey = c("Scomber scombrus", "Clupea harengus", "Illex illecebrosus", "Ammodytes"),
  kingdom = "Animalia", phylum = c("Chordata", "Chordata", "Mollusca", "Chordata"),
  class = c("Teleostei", "Teleostei", "Cephalopoda", "Teleostei"),
  order = c("Scombriformes", "Clupeiformes", "Oegopsida", "Uranoscopiformes"),
  family = c("Scombridae", "Clupeidae", "Ommastrephidae", "Ammodytidae"),
  genus = c("Scomber", "Clupea", "Illex", "Ammodytes"),
  species = c("Scomber scombrus", "Clupea harengus", "Illex illecebrosus", NA))
spec <- dv_spec(predator = "predator", stomach = "stomach", prey_name = "prey",
                weight = "weight_g", covariates = "id_method")
prep <- dv_prepare(x, spec, taxonomy = "table", lineage = lin, verbose = FALSE)
dv_resolution(prep, by = "id_method")
#>     id_method finest_rank n_records weight p_records  p_weight
#> 1 DNA barcode       Genus         1     15        50  11.11111
#> 2 DNA barcode     Species         1    120        50  88.88889
#> 3      visual     Species         3   1580       100 100.00000
```

A reader then sees how much of the material, and of its weight, rests on
DNA identifications.

## Several DNA markers on the same samples

Many studies amplify two markers on each extract, because no single one
detects every prey well. How their reads are combined into one diet
depends on the markers, the prey and the laboratory, and there is no
consensus. DietView therefore does not choose a combination for you. You
make the combination you can defend, bring it in as a proportion, and
say how it was made. DietView then shows it, compares it, and keeps the
note in every output.

The Salish Sea harbour seal data show why. Each scat was analysed with
16S, a marker for fish in general, and 683 scats also with COI, used
here to tell salmon species apart. The authors combined both markers in
`diet_fraction`. Below, two simple combinations are made from the reads
and compared with theirs, on the same scats.

``` r

d <- salish_seal_dna
d <- d[d$sample_id %in% d$sample_id[!is.na(d$reads_COI)], ]   # scats with both markers
d$reads_16S[is.na(d$reads_16S)] <- 0
d$reads_COI[is.na(d$reads_COI)] <- 0
rra <- function(r, s) { t <- ave(r, s, FUN = sum); ifelse(t > 0, r / t, 0) }
d$rra_16S  <- rra(d$reads_16S, d$sample_id)                   # 16S alone
d$rra_COI  <- rra(d$reads_COI, d$sample_id)
d$mean_2   <- (d$rra_16S + d$rra_COI) / 2                      # mean of the markers
d$marker_source <- ifelse(d$reads_16S > 0 & d$reads_COI > 0, "16S+COI",
                          ifelse(d$reads_16S > 0, "16S", "COI"))

as_diet <- function(col, note) {
  spec <- dv_spec(predator = "predator", stomach = "sample_id",
                  prey_name = "prey_label", weight = col,
                  weight_type = "proportion", merge_note = note,
                  unit_label = "scat", covariates = "marker_source")
  dv_prepare(d[d[[col]] > 0, ], spec, taxonomy = "table",
             lineage = salish_seal_lineage, verbose = FALSE)
}
authors <- as_diet("diet_fraction", "16S and COI combined by Thomas et al. (2022)")
only16  <- as_diet("rra_16S", "16S reads only")
mean2   <- as_diet("mean_2", "mean of the 16S and COI relative read abundances")
authors
#> <dietview_prep>
#>   records   : 2479 
#>   scats     : 683 
#>   predators : 1 
#>   ranks     : kingdom > phylum > class > order > family > genus > species 
#>   covariates: marker_source 
#>   weight    : Diet proportion (as supplied) 
#>   note      : 16S and COI combined by Thomas et al. (2022) 
#>   source    : table
```

The prepared object, and the dashboard built from it, now say how its
proportions were made.

``` r

keep <- c("taxon", "fo_a", "fo_b", "share_a", "share_b")
round_df <- function(x) { n <- vapply(x, is.numeric, TRUE); x[n] <- lapply(x[n], round, 1); x }
a <- dv_compare_methods(only16, authors, rank = "species",
                        labels = c("16S only", "Authors"))
round_df(head(a[, keep], 6))
#>                      taxon fo_a fo_b share_a share_b
#> 1          Clupea pallasii 52.1 52.1    18.0    17.2
#> 2 Oncorhynchus tshawytscha 40.1 53.7    16.5    17.4
#> 3        Oncorhynchus keta 36.4 46.7    26.0    25.8
#> 4     Oncorhynchus kisutch 17.9 27.0     6.9     7.1
#> 5       Oncorhynchus nerka 19.2 25.0     8.5     8.4
#> 6      Gadus chalcogrammus 16.2 16.2     3.5     3.4
b <- dv_compare_methods(mean2, authors, rank = "species",
                        labels = c("Mean of markers", "Authors"))
round_df(head(b[, keep], 6))
#>                      taxon fo_a fo_b share_a share_b
#> 1 Oncorhynchus tshawytscha 53.6 53.6    23.8    17.4
#> 2          Clupea pallasii 52.0 52.0     8.9    17.2
#> 3        Oncorhynchus keta 46.6 46.6    29.5    25.7
#> 4     Oncorhynchus kisutch 26.9 26.9     9.7     7.1
#> 5       Oncorhynchus nerka 25.2 25.2    11.3     8.7
#> 6   Oncorhynchus gorbuscha 20.1 20.1     3.8     2.2
```

16S alone misses salmon in many scats: Chinook salmon (*Oncorhynchus
tshawytscha*) and pink salmon (*O. gorbuscha*) occur in far fewer scats
than with both markers. The plain mean of the two markers finds the same
prey as the authors, but it halves the share of every prey that only 16S
can see, Pacific herring (*Clupea pallasii*) among them. COI here was
aimed at salmon, so averaging it with 16S as if both looked at the whole
diet is wrong. A sensible combination follows what each marker was
designed to detect, and only the study team can decide that.

`marker_source` records which marker detected each record, and
[`dv_resolution()`](https://sosthenea.github.io/DietView/dev/reference/dv_resolution.md)
reports what rests on each:

``` r

dv_resolution(authors, by = "marker_source")
#>   marker_source finest_rank n_records   weight    p_records    p_weight
#> 1           16S       Order         1   0.8244   0.08291874   0.3174366
#> 2           16S      Family        29   6.5310   2.40464345   2.5147725
#> 3           16S       Genus        11   1.4237   0.91210614   0.5481981
#> 4           16S     Species      1165 250.9263  96.60033167  96.6195928
#> 5       16S+COI     Species       843 402.8680 100.00000000 100.0000000
#> 6           COI     Species       430  20.4272 100.00000000 100.0000000
```

## What DietView does not do

- **Combining markers for you.** See above: the combination is the
  study’s choice, and DietView records it rather than making it.
- **Sequence processing.** DietView starts from a taxon table.
  Demultiplexing, denoising, chimera removal and taxonomic assignment
  belong to dedicated pipelines (Barque, DADA2, QIIME 2, OBITools).
- **Correction factors for reads.** Relative read abundance is reported
  as measured. DietView does not convert reads to biomass, because the
  correction factors are specific to each prey, marker and laboratory.
- **Tissue tracers.** Stable isotopes and fatty acids describe a diet
  integrated over weeks or months, through mixing models. Examples are
  the ontogenetic shift of bluefin tuna diets inferred from muscle
  isotopes in Atlantic Canada (Burbank et al. 2024), and fatty acids
  used alongside stomach contents for redfish. These are not prey
  records, and DietView does not fit the mixing models. The proportions
  a model estimates can be read with `weight_type = "estimated"`
  (shares, diversity, overlap, weighted network metrics, nothing built
  on prey presence) and compared with a DietView table at a shared rank.
- **Consumption.** Shares of the diet are not rations. Estimating the
  biomass consumed needs predator abundance and bioenergetics.

## References

Brown-Vuillemin, S., Bernatchez, L., Normandeau, E., Hernandez, C.,
Chabot, D., Tremblay, R., Sirois, P., Nozères, C., & Robert, D. (2025).
DNA metabarcoding improves the taxonomic resolution of visually
determined diet composition of beaked redfish (*Sebastes* sp.).
*Environmental DNA*, 7, e70045. <https://doi.org/10.1002/edn3.70045>

Burbank, J., Kelly, B., Hanke, A., Benoît, H. P., & Power, M. (2024).
Ontogenetic shifts in isotope-inferred trophic ecology of Atlantic
bluefin tuna *Thunnus thynnus* in Atlantic Canada. *Marine Ecology
Progress Series*, 744, 147-160. <https://doi.org/10.3354/meps14669>

Deagle, B. E., et al. (2019). Counting with DNA in metabarcoding
studies: how should we convert sequence reads to dietary data?
*Molecular Ecology*, 28, 391-406. <https://doi.org/10.1111/mec.14734>

Günther, B., Fromentin, J.-M., Metral, L., & Arnaud-Haond, S. (2021).
Metabarcoding confirms the opportunistic foraging behaviour of Atlantic
bluefin tuna and reveals the importance of gelatinous prey. *PeerJ*, 9,
e11757. <https://doi.org/10.7717/peerj.11757>

Liang, L., Li, J., Fang, S., Jiang, C., Bi, S., & Zhou, L. (2026). From
sequences to food webs: DNA metabarcoding reshapes fish trophic ecology.
*Animals*, 16, 443. <https://doi.org/10.3390/ani16030443>

Littleford-Colquhoun, B. L., et al. (2022). The precautionary principle
and dietary DNA metabarcoding: commonly used abundance thresholds change
ecological interpretation. *Molecular Ecology*, 31, 1615-1626.
<https://doi.org/10.1111/mec.16352>

McCosker, C. M., Olson, Z. H., & Ono, K. A. (2024). A comparative
methodological approach to studying the diet of a recovering marine
predator, the grey seal (*Halichoerus grypus*). *Canadian Journal of
Zoology*, 102, 182-194. <https://doi.org/10.1139/cjz-2023-0104>

Thomas, A. C., et al. (2022). Data on the diets of Salish Sea harbour
seals from DNA metabarcoding. *Scientific Data*, 9, 68.
<https://doi.org/10.1038/s41597-022-01152-5>

Turcotte, F., Hanke, A., & McDermid, J. L. (2023). Atlantic bluefin tuna
diet variability in the southern Gulf of St. Lawrence, Canada. *Marine
Environmental Research*, 187, 105949.
<https://doi.org/10.1016/j.marenvres.2023.105949>
