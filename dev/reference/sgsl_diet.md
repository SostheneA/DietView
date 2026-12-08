# Stomach contents of fishes of the southern Gulf of St. Lawrence (DFO, 2004-2019)

Prey records from the stomachs of fish caught during the September
bottom-trawl survey of the southern Gulf of St. Lawrence (NAFO division
4T) by Fisheries and Oceans Canada (DFO): 42,126 prey records from
15,854 stomachs of 40 fish species, sampled in two periods, 2004-2006
and 2018-2019. One row per prey record, in the format DietView expects,
with the stomach and set variables repeated on each row. Use it with the
frozen lineage
[sgsl_lineage](https://sosthenea.github.io/DietView/dev/reference/sgsl_lineage.md)
(`taxonomy = "table"`).

## Usage

``` r
sgsl_diet
```

## Format

A data frame with 42,126 rows and 25 columns:

- stomach_id:

  Stomach (one predator individual) identifier.

- prey_aphia_id:

  WoRMS AphiaID of the prey; `NA` for unidentified seaweed, eggs and
  larvae.

- prey_name:

  Prey name as validated in WoRMS or, without AphiaID, the laboratory
  description (e.g. `"Eggs - unidentified"`).

- prey_common_name:

  Prey name in the laboratory's prey code list.

- item_type:

  `"prey"`, `"eggs_larvae"` or `"plants_algae"`.

- life_stage:

  Prey life stage when recorded (`"egg"`, `"larvae"`, `"megalopae"`),
  otherwise `NA`.

- digestion_stage:

  Digestion level, 1 (undigested) to 4 (advanced); `NA` when not
  recorded.

- digestion_label:

  Readable digestion level: `"1 undigested"`, `"2 slight"`,
  `"3 intermediate"`, `"4 advanced"` or `"not recorded"`.

- prey_count:

  Number of prey individuals in the record, at least 1: 2,469 records
  whose prey were not counted (fragments, digested remains; 0 in the
  source) count as one individual, a lower bound.

- prey_weight_g:

  Prey wet weight (g).

- set_id:

  Trawl set: survey trip and set number.

- year, month:

  Date of the set.

- period:

  `"2004-2006"` or `"2018-2019"`.

- stratum:

  Survey stratum.

- lat, lon, depth_m, bottom_temp_c:

  Position (decimal degrees), depth (m) and bottom temperature
  (degrees C) of the set; temperature is `NA` where it was not recorded.

- area:

  Area of the southern Gulf: `"Magdalen Shallows"`, `"Central"`,
  `"Northumberland"` or `"Baie des Chaleurs"`.

- predator_latin, predator_common:

  Predator scientific and English name.

- length_cm:

  Predator length (cm).

- weight_est_g:

  Predator weight (g) estimated from its length.

- size_class:

  `"juvenile"` or `"adult"` (split at the predator's length at
  maturity), `"one_class"` for predators not split, `NA` when the length
  was not recorded.

## Source

Fisheries and Oceans Canada, Gulf Region. Stomach contents of fish from
the September bottom-trawl survey of the southern Gulf of St. Lawrence,
2004-2006 and 2018-2019. Published on the Government of Canada Open
Government Portal (<https://open.canada.ca>) under the Open Government
Licence - Canada
(<https://open.canada.ca/en/open-government-licence-canada>). The
columns were selected and renamed for DietView (`data-raw/sgsl_data.R`
in the package sources); no record was changed.

## Details

The data are those of the CADI diet explorer, the website DietView grew
out of; the article "Rebuilding the CADI diet explorer with DietView"
rebuilds it with the package. Things to know before an analysis:

- only stomachs holding at least one prey were kept, so frequency of
  occurrence is over non-empty stomachs;

- 700 records are plants, algae and foraminifera
  (`item_type == "plants_algae"`), mostly taken in by accident with
  benthic prey, and 888 are Nematoda, mostly parasites; the articles
  drop both;

- 715 records have no AphiaID: unidentified seaweed and algae, and
  unidentified eggs and larvae;

- prey are identified to very uneven depth, from species to phylum
  ("Crustacea", "Polychaeta"), and the depth falls with the digestion
  level.

Prey weights are wet weights in grams. `weight_est_g` is the weight of
the predator estimated from its length; it is a predator variable, not a
prey weight.

## See also

[sgsl_lineage](https://sosthenea.github.io/DietView/dev/reference/sgsl_lineage.md)
for the taxonomy.

## Examples

``` r
head(sgsl_diet[, c("stomach_id", "predator_common", "prey_name", "prey_weight_g")])
#>   stomach_id  predator_common             prey_name prey_weight_g
#> 1    JR41241          Alewife              Bivalvia         0.001
#> 2    JR41242          Alewife              Copepoda         0.001
#> 3    JR41242          Alewife Crangon septemspinosa         0.713
#> 4    JR41242          Alewife             Crustacea         0.157
#> 5    JR41228 Atlantic herring              Copepoda         0.001
#> 6    JR41228 Atlantic herring             Crustacea         0.056
table(sgsl_diet$item_type)
#> 
#>  eggs_larvae plants_algae         prey 
#>          396          700        41030 

spec <- dv_spec(predator = "predator_common", predator_latin = "predator_latin",
                stomach = "stomach_id", prey_id = "prey_aphia_id",
                prey_name = "prey_name", weight = "prey_weight_g",
                count = "prey_count", digestion = "digestion_label",
                covariates = c("period", "size_class", "area"))
cod <- sgsl_diet[sgsl_diet$predator_common == "Atlantic cod" &
                   sgsl_diet$item_type != "plants_algae", ]
prep <- dv_prepare(cod, spec, taxonomy = "table", lineage = sgsl_lineage,
                   verbose = FALSE)
dv_rank_table(dv_tree(prep), "Class")
#>                  label value_item value_occ      pct_occ    value_w
#> 17        Malacostraca         71      6344 55.454545455  7711.8019
#> 23           Teleostei         29      2850 24.912587413 10192.3241
#> 14          Polychaeta         11       857  7.491258741   534.9589
#> 20                  NA          1       743  6.494755245   579.2537
#> 32            Bivalvia          9       178  1.555944056   496.1409
#> 38                  NA          1       112  0.979020979    12.0349
#> 30         Ophiuroidea          1        73  0.638111888   104.6437
#> 16            Copepoda          4        70  0.611888112     2.7553
#> 34          Gastropoda          5        43  0.375874126    64.3327
#> 37                  NA          1        38  0.332167832    56.5435
#> 40                  NA          1        22  0.192307692    45.8078
#> 25            Hydrozoa          1        20  0.174825175     0.9175
#> 33         Cephalopoda          2        18  0.157342657   351.3671
#> 29       Holothuroidea          2        16  0.139860140    67.0566
#> 26                  NA          1        14  0.122377622    31.6200
#> 28          Echinoidea          4        11  0.096153846     4.9174
#> 24                  NA          1         6  0.052447552     0.6952
#> 39                  NA          1         6  0.052447552     0.0163
#> 27          Asteroidea          2         4  0.034965035     0.1034
#> 18           Ostracoda          1         3  0.026223776     0.0094
#> 13 Annelida (no class)          2         2  0.017482517     0.4418
#> 15                  NA          1         2  0.017482517     0.5505
#> 31                  NA          1         2  0.017482517     1.3094
#> 35      Polyplacophora          1         2  0.017482517     0.7997
#> 19         Pycnogonida          1         1  0.008741259     0.1717
#> 21                  NA          1         1  0.008741259     0.0370
#> 22      Elasmobranchii          1         1  0.008741259    21.6736
#> 36          Scaphopoda          1         1  0.008741259     3.3379
#>           pct_w
#> 17 3.801610e+01
#> 23 5.024408e+01
#> 14 2.637133e+00
#> 20 2.855489e+00
#> 32 2.445776e+00
#> 38 5.932724e-02
#> 30 5.158514e-01
#> 16 1.358253e-02
#> 34 3.171345e-01
#> 37 2.787368e-01
#> 40 2.258141e-01
#> 25 4.522908e-03
#> 33 1.732099e+00
#> 29 3.305622e-01
#> 26 1.558740e-01
#> 28 2.424081e-02
#> 24 3.427058e-03
#> 39 8.035248e-05
#> 27 5.097206e-04
#> 18 4.633824e-05
#> 13 2.177897e-03
#> 15 2.713745e-03
#> 31 6.454818e-03
#> 35 3.942201e-03
#> 19 8.464123e-04
#> 21 1.823952e-04
#> 22 1.068422e-01
#> 36 1.645451e-02
```
