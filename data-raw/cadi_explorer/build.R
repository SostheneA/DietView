# ==============================================================================
# build.R : sgsl_diet -> DietView -> the CADI explorer of the pkgdown site
# ------------------------------------------------------------------------------
# Rebuilds the southern Gulf of St. Lawrence diet explorer in
# pkgdown/assets/cadi-explorer/, which pkgdown copies to the root of the site
# (https://sosthenea.github.io/DietView/cadi-explorer/). Run from the package
# root, with DietView installed:
#
#   Rscript data-raw/cadi_explorer/build.R               # with predator photos
#   Rscript data-raw/cadi_explorer/build.R --no-photos   # reuse cached photos only
#
# The page (index.html) is written by write_page.R; app.js, dietview.js and
# app.css are the CADI front end; export_sgsl.R computes every number with
# DietView. Photos are cached in data-raw/cadi_images/ (not committed).
# Preview:  python3 -m http.server -d pkgdown/assets/cadi-explorer 8000
# ==============================================================================
src_dir  <- Sys.getenv("DV_SRC_DIR", "data-raw/cadi_explorer")
site_dir <- Sys.getenv("DV_SITE_DIR", "pkgdown/assets/cadi-explorer")
img_dir  <- Sys.getenv("DV_IMAGE_DIR", "data-raw/cadi_images")
if (!file.exists(file.path(src_dir, "export_sgsl.R")))
  stop("Run this script from the root of the DietView sources.")
if ("--no-photos" %in% commandArgs(TRUE)) Sys.setenv(DV_PHOTOS = "0")
if (!grepl("utf-?8", Sys.getlocale("LC_CTYPE"), ignore.case = TRUE))
  for (loc in c("C.UTF-8", "en_US.UTF-8")) if (nzchar(suppressWarnings(Sys.setlocale("LC_CTYPE", loc)))) break

## 1. Export: DietView computations -> JSON (in a work folder)
work <- file.path(tempdir(), "cadi-explorer-data")
unlink(work, recursive = TRUE)
dir.create(file.path(work, "predators"), recursive = TRUE)
dir.create(img_dir, recursive = TRUE, showWarnings = FALSE)
# photos are cached outside the site folder, the export reads/writes them there
Sys.setenv(DV_OUT_DIR = work, DV_FR_NAMES = file.path(src_dir, "fr_names.csv"))
dir.create(file.path(work, "images"), showWarnings = FALSE)
invisible(file.copy(list.files(img_dir, full.names = TRUE), file.path(work, "images"), overwrite = TRUE))
message(">> 1/2  Exporting sgsl_diet with DietView ...")
source(file.path(src_dir, "export_sgsl.R"), local = new.env())
invisible(file.copy(list.files(file.path(work, "images"), full.names = TRUE), img_dir, overwrite = TRUE))
# R reference values for the engine check (not part of the site, not committed)
ref_out <- Sys.getenv("DV_REF_OUT", file.path(src_dir, "r_reference.json"))
invisible(file.copy(file.path(work, "reference", "r_reference.json"), ref_out, overwrite = TRUE))

## 2. Assemble the site
message(">> 2/2  Assembling ", site_dir, " ...")
unlink(site_dir, recursive = TRUE)
for (d in c("data/predators", "data/images", "libs"))
  dir.create(file.path(site_dir, d), recursive = TRUE, showWarnings = FALSE)
invisible(file.copy(file.path(src_dir, c("app.css", "app.js", "dietview.js", "learn.js")), site_dir))
invisible(file.copy(file.path(src_dir, "libs", "plotly.min.js"), file.path(site_dir, "libs")))
source(file.path(src_dir, "write_page.R"), local = TRUE)
write_page(file.path(site_dir, "index.html"))
invisible(file.copy(file.path(work, c("manifest.json", "foodweb.json")), file.path(site_dir, "data")))
invisible(file.copy(list.files(file.path(work, "predators"), full.names = TRUE),
                    file.path(site_dir, "data", "predators")))
# the photos of the predators on the site only (the cache may hold more, and
# the .json sidecars are build caches)
man <- jsonlite::read_json(file.path(work, "manifest.json"))
photos <- as.character(unlist(lapply(man$predators, `[[`, "photo")))
# without any photo (first build with --no-photos and an empty cache) there is
# nothing to copy; basename(NULL) would stop the build
if (length(photos))
  invisible(file.copy(file.path(work, "images", basename(photos)),
                      file.path(site_dir, "data", "images")))
ok <- all(file.exists(file.path(site_dir, c("index.html", "data/manifest.json", "data/foodweb.json"))))
message(if (ok) ">> SUCCESS." else ">> WARNING: some outputs are missing.")
message("   Check the browser engine against R:")
message("     node ", src_dir, "/check_engine.mjs ", site_dir, " ", ref_out)
message("   Preview: python3 -m http.server -d ", site_dir, " 8000")
