# ==============================================================================
# data-raw/cadi_explorer.R -- build the CADI diet explorer of the pkgdown site
# ------------------------------------------------------------------------------
# Rebuilds the southern Gulf of St. Lawrence diet explorer (the CADI explorer)
# with DietView functions only, from the data shipped with the package. The
# code is the one shown in vignettes/articles/cadi-explorer.Rmd: keep the two in
# step. The output goes to pkgdown/assets/cadi-explorer/, which pkgdown copies
# to the root of the site (https://sosthenea.github.io/DietView/cadi-explorer/).
#
#   Rscript data-raw/cadi_explorer.R          # from the package root
#
# Needs an internet connection for the predator photos (iNaturalist); they are
# cached in data-raw/cadi_images/ (not committed, see .gitignore).
# ==============================================================================
library(DietView)

d0 <- sgsl_diet
phylum <- sgsl_lineage$phylum[match(d0$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
dat <- d0[d0$item_type != "plants_algae" & !phylum %in% "Nematoda", ]

default_breaks <- seq(0, 100, by = 10)
custom_breaks <- list(
  "Atlantic cod"              = c(0, 10, 20, 30, 40, 50, 60, 70, 100),
  "Alewife"                   = c(0, 20, 30, 40, 50, 60, 70, 80, 90, 100),
  "American plaice"           = c(0, 10, 20, 30, 40, 60, 70, 80, 90, 100),
  "Atlantic mackerel"         = c(0, 20, 30, 40, 50, 60, 70, 80, 90, 100),
  "Atlantic spiny lumpsucker" = c(0, 12),
  "Dusky snailfish"           = c(0, 10, 20, 40, 50, 60, 70, 80, 90, 100),
  "Greenland cod"             = c(0, 20, 30, 40, 60, 70, 80, 90, 100),
  "Greenland halibut"         = c(0, 10, 20, 30, 40, 50, 70, 80, 90, 100),
  "Laval's eelpout"           = c(0, 20, 30, 40, 50, 70, 80, 90, 100),
  "Marlin-spike grenadier"    = c(0, 10, 20, 40, 50, 60, 70, 80, 90, 100),
  "Sea raven"                 = c(0, 10, 20, 30, 60, 70, 80, 90, 100),
  "Shorthorn sculpin"         = c(0, 20, 30, 40, 50, 60, 70, 80, 90, 100),
  "Snakeblenny"               = c(0, 20, 30, 50, 60, 70, 80, 90, 100),
  "Vahl's eelpout"            = c(0, 10, 20, 30, 50, 60, 70, 80, 90, 100),
  "Winter flounder"           = c(0, 10, 20, 30, 50, 60, 70, 80, 90, 100)
)
dat$size_bin <- NA_character_
for (p in unique(dat$predator_common)) {
  br <- custom_breaks[[p]]
  if (is.null(br)) br <- default_breaks
  i <- dat$predator_common == p
  dat$size_bin[i] <- as.character(dv_size_bins(dat$length_cm[i], br))
}

spec <- dv_spec(
  predator       = "predator_common",
  predator_latin = "predator_latin",
  stomach        = "stomach_id",
  prey_id        = "prey_aphia_id",
  prey_name      = "prey_name",
  weight         = "prey_weight_g",
  count          = "prey_count",
  digestion      = "digestion_label",
  covariates     = c("period", "size_class", "size_bin", "year", "area")
)
prep <- dv_prepare(dat, spec, taxonomy = "table", lineage = sgsl_lineage,
                   verbose = FALSE)

out_dir <- Sys.getenv("CADI_EXPLORER_DIR", "pkgdown/assets/cadi-explorer")
img_dir <- Sys.getenv("CADI_IMAGE_DIR", "data-raw/cadi_images")
dv_build_html(
  prep,
  output       = file.path(out_dir, "index.html"),
  title        = "Taxonomic Prey Trees Explorer: southern Gulf of St. Lawrence",
  strata       = c("period", "size_class", "size_bin", "year"),
  cross        = list(c("size_bin", "period")),
  bands        = c("count", "occurrence", "weight"),
  length_col   = "length_cm",
  photo_source = c("inaturalist", "wikipedia"),
  image_dir    = img_dir,
  self_contained = FALSE
)
