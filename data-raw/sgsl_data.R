# ==============================================================================
# data-raw/sgsl_data.R -- build sgsl_diet and sgsl_lineage
# ------------------------------------------------------------------------------
# Source: stomach contents of the September bottom-trawl survey of the southern
# Gulf of St. Lawrence (DFO, Gulf Region), 2004-2006 and 2018-2019, as compiled
# for the CADI diet explorer (`dat_classed` in database.rda). The source file is
# not shipped; pass its path in SGSL_SOURCE.
#
#   SGSL_SOURCE=/path/to/database.rda Rscript data-raw/sgsl_data.R
#
# What is done:
# * geometry and the internal helper columns (prey_category_*/tax_level_*,
#   list columns, counts per prey) are dropped;
# * the prey weight is `somatic_wt_g` (wet weight of the prey item, g). The
#   source column `pred_weight_est` is the predator weight estimated from its
#   length and is kept as `weight_est_g`, a predator variable;
# * digestion levels get readable labels;
# * the WoRMS lineage (main ranks only) is moved to its own table,
#   sgsl_lineage, keyed by AphiaID, as for the ICES data.
# ==============================================================================
src <- Sys.getenv("SGSL_SOURCE", "database.rda")
e <- new.env()
nm <- load(src, envir = e)
d <- e[[nm[1]]]
if (inherits(d, "sf")) d <- sf::st_drop_geometry(d)
attr(d, "groups") <- NULL
d <- as.data.frame(d)
d$geometry <- NULL
class(d) <- "data.frame"

stopifnot(all(d$Status == "Retained"), !any(d$is_empty))

item_type <- c(identified_prey_species = "prey", egg_larvae = "eggs_larvae",
               plantae_chromista = "plants_algae")[d$prey_category]
dig_lab <- c("1 undigested", "2 slight", "3 intermediate", "4 advanced")

sgsl_diet <- data.frame(
  stomach_id       = d$stomach_id,
  prey_aphia_id    = as.integer(d$aphia_id),
  prey_name        = ifelse(is.na(d$aphia_id), d$prey_species_common_name,
                            d$verified_name),
  prey_common_name = d$prey_species_common_name,
  item_type        = unname(item_type),
  life_stage       = d$life_stage,
  digestion_stage  = as.integer(d$digestion_level_id),
  digestion_label  = ifelse(is.na(d$digestion_level_id), "not recorded",
                            dig_lab[d$digestion_level_id]),
  # a prey present in a stomach is at least one individual: 0 in the source
  # (fragments, digested remains not counted) becomes 1, a lower bound
  prey_count       = pmax(as.integer(d$number_of_prey), 1L),
  prey_weight_g    = d$somatic_wt_g,
  set_id           = paste(d$cruise_number, d$set, sep = "-"),
  year             = as.integer(d$year),
  month            = as.integer(d$month),
  period           = as.character(d$period),
  stratum          = as.integer(d$stratum),
  lat              = round(d$latitude, 4),
  lon              = round(d$longitude, 4),
  depth_m          = d$depth,
  bottom_temp_c    = d$bottom_temp,
  area             = d$Area,
  predator_latin   = d$predator_species_latin_name,
  predator_common  = d$predator_species_common_name,
  length_cm        = d$somatic_length_cm,
  weight_est_g     = round(d$pred_weight_est, 2),
  size_class       = d$size_class,
  stringsAsFactors = FALSE
)
o <- order(sgsl_diet$year, sgsl_diet$set_id, sgsl_diet$predator_common,
           sgsl_diet$stomach_id, sgsl_diet$prey_name)
sgsl_diet <- sgsl_diet[o, ]
rownames(sgsl_diet) <- NULL

ranks <- c("kingdom", "phylum", "class", "order", "family", "genus", "species")
lin <- unique(d[!is.na(d$aphia_id), c("aphia_id", "verified_name", "tax_level", ranks)])
stopifnot(!anyDuplicated(lin$aphia_id))
sgsl_lineage <- data.frame(prey_aphia_id   = as.integer(lin$aphia_id),
                           scientific_name = lin$verified_name,
                           worms_rank      = as.character(lin$tax_level),
                           lin[ranks], stringsAsFactors = FALSE)
sgsl_lineage <- sgsl_lineage[order(sgsl_lineage$prey_aphia_id), ]
rownames(sgsl_lineage) <- NULL

save(sgsl_diet, file = "data/sgsl_diet.rda", compress = "xz")
save(sgsl_lineage, file = "data/sgsl_lineage.rda", compress = "xz")
