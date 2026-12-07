# Build gsl_redfish_dna, gsl_redfish_sca and gsl_redfish_lineage (data/*.rda):
# the same 185 beaked redfish stomachs (Sebastes spp.) from the estuary and
# northern Gulf of St. Lawrence, examined twice -- visually (prey mass, g) and
# by COI DNA metabarcoding (sequence reads).
#
# Source (CC0 1.0): Brown-Vuillemin, S., Bernatchez, L., Normandeau, E.,
#   Hernandez, C., Chabot, D., Tremblay, R., Sirois, P., Nozères, C., Robert, D.
#   (2022). Data from: DNA metabarcoding improves the taxonomical resolution of
#   visually determined diet composition of beaked redfish (Sebastes sp.).
#   Dryad, https://doi.org/10.5061/dryad.37pvmcvpr (mirror: Zenodo record
#   7401960, from which the workbook was downloaded on 2026-12-07).
# Paper: Brown-Vuillemin et al. (2025) Environmental DNA 7(1): e70045.
#   https://doi.org/10.1002/edn3.70045
#
# The workbook (data-raw/gsl_redfish/) has two wide sheets, one row per fish:
#   Metabarcoding_SequenceRead: Redfish_size, ID_Redfish, one column per taxon
#     (reads, Barque pipeline; reads matching several species equally well
#     were assigned to the shared higher taxon);
#   SCA_MassPrey_Redfish: one column per prey type (g), ID_Redfish, Size_class.
#
# Nothing is filtered here: host DNA (Sebastes), parasites, fungi and lab or
# environmental contaminants are kept, so the examples can show what
# dv_read_filter() removes and why.

library(DietView)
src <- "data-raw/gsl_redfish/Brown-Vuillemin_DNA_metabarcoding_SCA_Redfish.xlsx"
dna_w <- as.data.frame(readxl::read_excel(src, sheet = "Metabarcoding_SequenceRead"))
sca_w <- as.data.frame(readxl::read_excel(src, sheet = "SCA_MassPrey_Redfish"))
stopifnot(nrow(dna_w) == 185, nrow(sca_w) == 185,
          setequal(dna_w$ID_Redfish, sca_w$ID_Redfish))

size_lab <- c("<20" = "< 20 cm", "20-30" = "20-30 cm", ">30" = ">= 30 cm")
meta <- data.frame(sample_id = sprintf("RF%03d", dna_w$ID_Redfish),
                   predator = "Beaked redfish", predator_latin = "Sebastes spp.",
                   size_class = factor(size_lab[dna_w$Redfish_size], levels = size_lab),
                   stringsAsFactors = FALSE)
stopifnot(!anyNA(meta$size_class))
# both sheets give the size class: they must agree
chk <- size_lab[sca_w$Size_class][match(dna_w$ID_Redfish, sca_w$ID_Redfish)]
stopifnot(identical(unname(chk), as.character(meta$size_class)))

# ---- DNA: one row per taxon in a fish ---------------------------------------
dna_w$sample_id <- sprintf("RF%03d", dna_w$ID_Redfish)
dna <- dv_from_wide(dna_w[, setdiff(names(dna_w), c("ID_Redfish", "Redfish_size"))],
                    taxa_in = "columns", id_cols = "sample_id",
                    sample_col = "sample_id", value_col = "reads",
                    taxon_col = "taxon_reported", meta = meta)
dna$taxon_reported <- trimws(dna$taxon_reported)
# "Amphipoda sp." -> "Amphipoda"; the misspelled dinoflagellate label fixed;
# "Unidentified taxa" stays unidentified (no name)
nm <- sub("\\s+sp\\.$", "", dna$taxon_reported)
nm[nm == "Dinoflagelatta"] <- "Dinoflagellata"
nm[nm == "Unidentified taxa"] <- NA
dna$prey_name <- nm
dna$reads <- as.integer(dna$reads)
dna <- dna[order(dna$sample_id, -dna$reads), c("sample_id", "predator",
           "predator_latin", "size_class", "taxon_reported", "prey_name", "reads")]
rownames(dna) <- NULL

# ---- Visual examination: one row per prey type in a fish ----------------------
sca_w$sample_id <- sprintf("RF%03d", sca_w$ID_Redfish)
sca <- dv_from_wide(sca_w[, setdiff(names(sca_w), c("ID_Redfish", "Size_class"))],
                    taxa_in = "columns", id_cols = "sample_id",
                    sample_col = "sample_id", value_col = "prey_weight_g",
                    taxon_col = "taxon_reported", meta = meta)
# the sheet's column names lost their spaces; the original French labels for
# unidentified fish and unidentifiable prey become unidentified records
sca_names <- c(
  Amphipoda = "Amphipoda", Boreomysissp = "Boreomysis", Calanoida = "Calanoida",
  Calanushyperboreus = "Calanus hyperboreus", Calanussp = "Calanus",
  Copepoda = "Copepoda", Crustacea = "Crustacea",
  DendrobranchiataCaridea = "Decapoda",          # Dendrobranchiata or Caridea
  Euphausiidae = "Euphausiidae", Gammaridea = "Amphipoda",  # suborder no longer used
  Meganyctiphanesnorvegica = "Meganyctiphanes norvegica",
  Melanostigmaatlanticum = "Melanostigma atlanticum", Metridiasp = "Metridia",
  Mysidae = "Mysidae", Pandalusborealis = "Pandalus borealis",
  Pandalussp = "Pandalus", Paraeuchaetanorvegica = "Paraeuchaeta norvegica",
  Pasiphaeamultidentata = "Pasiphaea multidentata",
  Poissonnonidentifie = "Teleostei",            # "unidentified fish"
  Proiesnonidentifiables = NA,                  # "unidentifiable prey"
  Pseudommasp = "Pseudomma", Rossiasp = "Rossia",
  Themistoabyssorum = "Themisto abyssorum", Themistocompressa = "Themisto compressa",
  Themistolibellula = "Themisto libellula", Themistosp = "Themisto",
  Thysanoessasp = "Thysanoessa")
stopifnot(all(sca$taxon_reported %in% names(sca_names)))
sca$prey_name <- unname(sca_names[sca$taxon_reported])
sca$prey_weight_g <- signif(sca$prey_weight_g, 6)
sca <- sca[order(sca$sample_id, -sca$prey_weight_g), c("sample_id", "predator",
           "predator_latin", "size_class", "taxon_reported", "prey_name",
           "prey_weight_g")]
rownames(sca) <- NULL

# ---- lineage: every name of both methods, resolved once against WoRMS --------
# marine_only = FALSE so that the contaminants (cattle, human, insects, fungi)
# are placed too: they are visible, and removable by name or by rank.
ranks <- c("kingdom", "phylum", "class", "order", "family", "genus", "species")
names_all <- sort(unique(stats::na.omit(c(dna$prey_name, sca$prey_name))))
keys <- data.frame(prey_id = NA_integer_, prey_name = names_all, stringsAsFactors = FALSE)
# "Rossia" is both a bobtail squid (Animalia) and a diatom (Chromista) in WoRMS:
# the AphiaID of the squid is given, as the visual analysis reports a cephalopod
keys$prey_id[keys$prey_name == "Rossia"] <- 138481L
# WoRMS writes it "Boreomysis (Boreomysis) arctica": the AphiaID is given
keys$prey_id[keys$prey_name == "Boreomysis arctica"] <- 119962L
lin <- dv_taxonomy_worms(keys, ranks = ranks, cache_dir = NULL, fuzzy = TRUE,
                         marine_only = FALSE)
gsl_redfish_lineage <- data.frame(prey_name = names_all, stringsAsFactors = FALSE)
for (r in ranks) gsl_redfish_lineage[[r]] <- lin[[r]]
gsl_redfish_lineage$aphia_id <- suppressWarnings(as.integer(lin$aphia_used))
gsl_redfish_lineage$match_type <- lin$match_type
# the seven names that are not in WoRMS (terrestrial insects and fungi); any
# other unresolved name means a lookup failed: stop rather than freeze it
not_in_worms <- c("Aedes vexans", "Choristoneura", "Choristoneura fumiferana",
                  "Fusarium proliferatum", "Gryllus veletis", "Pyrausta augustalis",
                  "Rhynchosporium orthosporum")
bad <- setdiff(gsl_redfish_lineage$prey_name[is.na(gsl_redfish_lineage$aphia_id)],
               not_in_worms)
if (length(bad)) stop("WoRMS lookups failed for ", length(bad), " names; run again.")
print(lin[lin$homonym %in% TRUE, c("prey_name", "aphia_used", "kingdom", "class")])
stopifnot(gsl_redfish_lineage$class[gsl_redfish_lineage$prey_name == "Rossia"] == "Cephalopoda")

gsl_redfish_dna <- dna
gsl_redfish_sca <- sca
usethis::use_data(gsl_redfish_dna, gsl_redfish_sca, gsl_redfish_lineage,
                  overwrite = TRUE, compress = "xz")
