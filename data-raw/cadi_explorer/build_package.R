# ==============================================================================
# build_package.R : sgsl_diet -> dv_build_html() -> the "package only" explorer
# ------------------------------------------------------------------------------
# The first of the two explorers of the article "Rebuilding the CADI diet
# explorer": the dashboard DietView writes by itself, with no front-end code of
# our own. Same data, same cleaning and same five predators as the CADI-styled
# explorer (build.R), so the two pages can be compared side by side.
# The code is the one shown in vignettes/articles/cadi-explorer.Rmd: keep the
# two in step. Run from the package root, with DietView installed:
#
#   Rscript data-raw/cadi_explorer/build_package.R
#
# Output: pkgdown/assets/cadi-explorer-package/ (copied by pkgdown to the root
# of the site). Predator photos are cached in data-raw/cadi_images_package/
# (not committed).
# ==============================================================================
library(DietView)
source("data-raw/cadi_explorer/species_photos.R")   # photos: outside the package

## 1. Same cleaning as the vignettes, then five commercial predators
d0 <- sgsl_diet
phylum <- sgsl_lineage$phylum[match(d0$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
dat <- d0[d0$item_type != "plants_algae" & !phylum %in% "Nematoda", ]
commercial <- c("Atlantic cod", "American plaice", "Yellowtail flounder",
                "Winter flounder", "White hake")
dat <- dat[dat$predator_common %in% commercial, ]

## 2. Length bins: 10 cm, merged where the CADI app merged them
custom_breaks <- list(
  "Atlantic cod"    = c(0, 10, 20, 30, 40, 50, 60, 70, 100),
  "American plaice" = c(0, 10, 20, 30, 40, 60, 70, 80, 90, 100),
  "Winter flounder" = c(0, 10, 20, 30, 50, 60, 70, 80, 90, 100)
)
dat$size_bin <- NA_character_
for (p in unique(dat$predator_common)) {
  br <- custom_breaks[[p]]
  if (is.null(br)) br <- seq(0, 100, by = 10)
  i <- dat$predator_common == p
  dat$size_bin[i] <- as.character(cut(dat$length_cm[i], br, right = FALSE,
                                       include.lowest = TRUE))
}
dat$year <- as.character(dat$year)

## 3. Specification and preparation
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
                   gaps = "label", verbose = FALSE)

## 4. One call: the whole dashboard
out_dir <- Sys.getenv("DV_PKG_SITE_DIR", "pkgdown/assets/cadi-explorer-package")
img_dir <- Sys.getenv("DV_PKG_IMAGE_DIR", "data-raw/cadi_images_package")
unlink(out_dir, recursive = TRUE)
dir.create(out_dir, recursive = TRUE)
# identification photos and descriptions, fetched outside the package and
# handed to the dashboard as local files with their credits
latin <- tapply(dat$predator_latin, dat$predator_common, function(z) z[1])
info <- lapply(stats::setNames(names(latin), names(latin)), function(p) {
  a <- tryCatch(species_card_assets(p, latin = latin[[p]], image_dir = img_dir,
                                    photo_source = c("inaturalist", "wikipedia"),
                                    licenses = c("cc0", "cc-by", "cc-by-sa",
                                                 "cc-by-nc", "cc-by-nc-sa")),
                error = function(e) NULL)
  if (is.null(a)) return(NULL)
  list(desc = a$desc, photo = a$path,
       credit = paste(c(a$credit, a$desc_credit), collapse = " | "), url = a$url)
})
dv_build_html(
  prep,
  output         = file.path(out_dir, "index.html"),
  title          = "Diet of five commercial fish: southern Gulf of St. Lawrence",
  strata         = c("period", "size_class", "size_bin", "year", "area"),
  cross          = list(c("size_bin", "period")),
  bands          = c("count", "occurrence", "weight"),
  length_col     = "length_cm",
  species_info   = info,
  self_contained = FALSE
)
message(">> Written: ", file.path(out_dir, "index.html"))
