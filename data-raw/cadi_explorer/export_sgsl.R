# ==============================================================================
# export_sgsl.R : southern Gulf of St. Lawrence data -> JSON for the CADI explorer
# ------------------------------------------------------------------------------
# Rebuilds the CADI diet explorer (the website DietView grew out of) on the
# survey data shipped with DietView. All diet computations are done by
# DietView: dv_spec, dv_validate, dv_prepare, dv_build_tree,
# dv_rank_table, dv_palette, dv_digestion_diagnostic, dv_summary,
# (photos: species_photos.R, outside the package). This script only filters the raw table, calls
# DietView, and writes the results in the JSON layout the page (app.js) reads.
#
# Input : sgsl_diet, sgsl_lineage (DietView); fr_names.csv (French vernacular
#         names of the Gulf taxa, from the CADI app).
# Output: <out_dir>/manifest.json, foodweb.json, predators/<slug>.json,
#         images/*, reference/r_reference.json (R values for the engine check).
#
# Called by build.R. Environment variables:
#   DV_OUT_DIR   where to write the data (default "data")
#   DV_PHOTOS=0  skip the photo download (photos already in images/ are reused)
# ==============================================================================
suppressPackageStartupMessages({
  library(DietView)
  library(jsonlite)   # only used to write the JSON files
})
source(file.path("data-raw", "cadi_explorer", "species_photos.R"))

out_dir   <- Sys.getenv("DV_OUT_DIR", "data")
fetch_img <- !identical(Sys.getenv("DV_PHOTOS"), "0")
# A non-commercial teaching site: NC licences are accepted. For a commercial
# use, drop the three "nc" codes and rebuild with an empty images folder.
photo_licenses <- c("cc0", "cc-by", "cc-by-sa", "cc-by-nc", "cc-by-nc-sa")
dir.create(file.path(out_dir, "predators"), recursive = TRUE, showWarnings = FALSE)
dir.create(file.path(out_dir, "reference"), recursive = TRUE, showWarnings = FALSE)
.slug <- function(x) tolower(gsub("[^A-Za-z0-9]+", "_", x))
.u8   <- function(x) { if (is.null(x)) return(NULL); x <- as.character(x); Encoding(x) <- "UTF-8"; x }

## ---- 1. Data and cleaning ----------------------------------------------------
# Same cleaning as the DietView vignettes: plants, algae and foraminifera are
# mostly taken in by accident with benthic prey; nematodes are mostly
# parasites. The survey data hold no empty stomach.
raw <- DietView::sgsl_diet
lineage <- DietView::sgsl_lineage
rank_cols <- c("kingdom", "phylum", "class", "order", "family", "genus", "species")
log_step <- function(step, d, why) data.frame(step = step,
  records = nrow(d), stomachs = length(unique(d$stomach_id)),
  predators = length(unique(d$predator_common)), why = why)

phylum <- lineage$phylum[match(raw$prey_aphia_id, lineage$prey_aphia_id)]
s0 <- raw
s1 <- s0[s0$item_type != "plants_algae", ]
s2 <- s1[!phylum[s0$item_type != "plants_algae"] %in% "Nematoda", ]
stopifnot(nrow(s2) == 40538L)
# Five commercial predators, the most sampled ones: the site stays light and the
# example readable. Drop this step to rebuild the explorer on all 40 predators.
commercial <- c("Atlantic cod", "American plaice", "Yellowtail flounder",
                "Winter flounder", "White hake")
s3 <- s2[s2$predator_common %in% commercial, ]
dat <- s3
cleaning <- rbind(
  log_step("1. sgsl_diet as shipped", s0, "one row per prey record"),
  log_step("2. drop item_type == 'plants_algae'", s1, "plants, algae, foraminifera: mostly incidental"),
  log_step("3. drop phylum Nematoda", s2, "mostly parasites, not prey"),
  log_step("4. keep five commercial predators", s3, "cod, plaice, yellowtail, winter flounder, white hake"))
print(cleaning)

## ---- 2. Covariates ------------------------------------------------------------
# Length bins, predator by predator: 10 cm by default, merged where the CADI
# app merged them.
default_breaks <- seq(0, 100, by = 10)
custom_breaks <- list(
  "Atlantic cod"    = c(0, 10, 20, 30, 40, 50, 60, 70, 100),
  "American plaice" = c(0, 10, 20, 30, 40, 60, 70, 80, 90, 100),
  "Winter flounder" = c(0, 10, 20, 30, 50, 60, 70, 80, 90, 100)
)
dat$size_bin <- NA_character_
for (p in unique(dat$predator_common)) {
  br <- custom_breaks[[p]]
  if (is.null(br)) br <- default_breaks
  i <- dat$predator_common == p
  dat$size_bin[i] <- as.character(cut(dat$length_cm[i], br, right = FALSE,
                                       include.lowest = TRUE))
}
dat$digestion <- dat$digestion_label
dat$year <- as.character(dat$year)
covs <- c("period", "area", "size_class", "size_bin", "year")

## ---- 3. Specification, validation, taxonomy -----------------------------------
spec <- dv_spec(
  predator = "predator_common", predator_latin = "predator_latin",
  stomach = "stomach_id", prey_id = "prey_aphia_id", prey_name = "prey_name",
  weight = "prey_weight_g", count = "prey_count", digestion = "digestion",
  covariates = covs)
val  <- dv_validate(dat, spec, quiet = TRUE)
prep <- dv_prepare(dat, spec, taxonomy = "table", lineage = lineage[c("prey_aphia_id", rank_cols)],
                   gaps = "label", verbose = FALSE)
print(prep)
d     <- prep$data
ranks <- prep$ranks
rank_labels <- tools::toTitleCase(ranks)
gap_labels  <- sort(unique(grep("\\(no [a-z_]+\\)$", unlist(d[ranks]), value = TRUE)))

## ---- 4. Colours: one flat colour per taxon, as in the CADI app -------------
# dv_palette(): the d3 category-20 colours, one per taxon label, at every rank
# (no shading by lineage); unidentified white, lineage gaps light grey. Built on
# every label of the explorer, so a taxon keeps its colour on every predator
# page and in the food web.
pooled <- dv_build_tree(d, ranks, weight_col = spec$weight)
pal    <- dv_palette(pooled$label)                # label -> colour

## ---- 5. French names (display only) -------------------------------------------
# fr_names.csv: Canadian French vernacular names by scientific name, from the
# CADI app. Predators get their French name; prey taxa keep their scientific
# name unless the file has one.
fr <- utils::read.csv(Sys.getenv("DV_FR_NAMES", "fr_names.csv"),
                      stringsAsFactors = FALSE, encoding = "UTF-8")
# Clean-up of the vernacular names: keep the first name when several are given,
# drop the French article in parentheses, drop the generic names some genera
# inherited from their kingdom or phylum ("animaux", "arthropodes"), and fix a
# few order names that a vernacular would misread (Decapoda are not all crabs).
fr$fr <- trimws(sub(",.*$", "", fr$fr))
fr$fr <- trimws(sub("\\s*\\((Le|La|L')\\)\\s*$", "", fr$fr))
generic <- fr$fr %in% c("animaux", "arthropodes") & !fr$latin %in% c("Animalia", "Arthropoda")
fr <- fr[!generic, ]
fix <- c(Decapoda = "décapodes", Clupeiformes = "clupéiformes", Gadiformes = "gadiformes",
         Osmeriformes = "osmériformes", Cephalopoda = "céphalopodes")
fr$fr[fr$latin %in% names(fix)] <- fix[fr$latin[fr$latin %in% names(fix)]]
fr_lookup <- stats::setNames(.u8(fr$fr), fr$latin)
pred_latin <- tapply(d$predator_latin, d$predator_common, `[`, 1)
fr_pred <- fr_lookup[pred_latin]; names(fr_pred) <- names(pred_latin)
taxa <- unique(unlist(d[ranks])); taxa <- taxa[!is.na(taxa)]
fr_map <- fr_lookup[intersect(names(fr_lookup), taxa)]
fr_map <- fr_map[fr_map != names(fr_map)]
fr_pred_name <- function(p) { v <- fr_pred[[p]]; if (is.null(v) || is.na(v)) NULL else v }

## ---- 6. Per-predator records + manifest entries ------------------------------
norm   <- function(v) { v <- as.character(v); v[is.na(v) | v == ""] <- "NA"; v }
preds  <- names(sort(table(d$predator_common), decreasing = TRUE))   # most sampled first
fields <- c("stomach", ranks, "weight", "count", "digestion", covs)

within_rank <- function(dd) {
  # DietView trees: records/weight currency and number currency.
  tr <- dv_build_tree(dd, ranks, weight_col = spec$weight)
  tn <- dv_build_tree(dd, ranks, count_col = spec$count)
  out <- list()
  for (k in seq_along(ranks)) {
    a <- dv_rank_table(tr, ranks[k]); b <- dv_rank_table(tn, ranks[k])
    # dv_rank_table returns one row per tree node; the same label can sit under
    # several parents (above all "NA"), so sum by label. Within-rank shares use
    # one denominator per rank, so the sum is exact.
    A <- stats::aggregate(cbind(value_item, value_occ, value_w, pct_occ, pct_w) ~ label,
                          data = transform(a, pct_w = ifelse(is.na(pct_w), 0, pct_w)), FUN = sum)
    B <- stats::aggregate(cbind(value_occ, pct_occ) ~ label,
                          data = transform(b, pct_occ = ifelse(is.na(pct_occ), 0, pct_occ)), FUN = sum)
    names(B) <- c("label", "num", "pnum")
    M <- merge(A, B, by = "label", all.x = TRUE)
    has_w <- sum(M$value_w) > 0; has_n <- sum(M$num, na.rm = TRUE) > 0
    out[[rank_labels[k]]] <- M[order(-M$pct_occ), ]
    attr(out[[rank_labels[k]]], "has") <- c(w = has_w, n = has_n)
  }
  out
}
web_rows <- function(wr) lapply(wr, function(M) {
  h <- attr(M, "has"); M <- M[M$label != "NA", , drop = FALSE]     # NA left out of the web
  lapply(seq_len(nrow(M)), function(i) list(
    t = .u8(M$label[i]), item = M$value_item[i], occ = M$value_occ[i],
    w = round(M$value_w[i], 3), num = M$num[i],
    pOcc = round(M$pct_occ[i], 3),
    pW   = if (h[["w"]]) round(M$pct_w[i], 3) else NULL,
    pNum = if (h[["n"]]) round(M$pnum[i], 3) else NULL))
})

img_dir <- file.path(out_dir, "images")
dg_all  <- dv_digestion_diagnostic(prep, by = "predator_common")
man_preds <- list(); fw_preds <- list(); ref <- list()
for (p in preds) {
  dp <- d[d$predator_common == p, , drop = FALSE]
  slug <- .slug(p); latin <- dp$predator_latin[1]
  rows <- lapply(seq_len(nrow(dp)), function(i) c(
    list(as.character(dp$stomach_id[i])), as.list(norm(unlist(dp[i, ranks]))),
    list(ifelse(is.na(dp$prey_weight_g[i]), 0, dp$prey_weight_g[i]),
         ifelse(is.na(dp$prey_count[i]), 0, dp$prey_count[i]),
         dp$digestion[i]),
    as.list(norm(unlist(dp[i, covs])))))
  write_json(list(slug = slug, name = p, fields = fields, rows = rows),
             file.path(out_dir, "predators", paste0(slug, ".json")),
             auto_unbox = TRUE, digits = NA)

  # Home card: stomachs and length range overall and per period.
  st  <- dp[!duplicated(dp$stomach_id), ]
  rng <- function(v) { v <- v[is.finite(v)]; if (length(v)) list(min = min(v), max = max(v)) }
  reg <- lapply(sort(unique(st$period)), function(r) list(period = r,
           n = sum(st$period == r), length = rng(st$length_cm[st$period == r])))

  # Identification card: photo + text from iNaturalist (species_photos.R).
  photo <- NULL; desc <- NULL; credit <- NULL
  cached <- list.files(img_dir, pattern = paste0("^", .slug(latin), "\\.(jpe?g|png)$"), full.names = TRUE)
  meta <- if (length(cached) && file.exists(sub("\\.[a-z]+$", ".json", cached[1])))
    fromJSON(sub("\\.[a-z]+$", ".json", cached[1])) else NULL
  if (!is.null(meta) && length(meta$credit_all) && nzchar(meta$credit_all)) {
    # a cached photo is reused only with its credit line
    photo <- cached[1]; desc <- meta$desc; credit <- meta$credit_all
  } else if (fetch_img) {
    a <- tryCatch(species_card_assets(p, latin = latin, image_dir = img_dir,
                                         photo_source = c("inaturalist", "wikipedia"),
                                         licenses = photo_licenses), error = function(e) NULL)
    if (!is.null(a) && !is.null(a$path) && file.exists(a$path)) {
      photo <- a$path; desc <- a$desc
      credit <- paste(c(a$credit, a$desc_credit), collapse = " | ")
      write_json(list(desc = desc, credit_all = credit, url = a$url),
                 sub("\\.[a-z]+$", ".json", a$path), auto_unbox = TRUE, null = "null")
    }
  }
  man_preds[[p]] <- list(slug = slug, name = p, name_fr = .u8(fr_pred_name(p)), latin = latin,
    n_stomachs = nrow(st), n_records = nrow(dp), length = rng(st$length_cm),
    period_stats = reg, has_weight = TRUE, has_count = TRUE, has_digestion = TRUE,
    covariates = lapply(stats::setNames(covs, covs), function(cv) sort(unique(norm(dp[[cv]])))),
    desc = if (!is.null(desc)) .u8(desc), photo = if (!is.null(photo)) sub(paste0("^", out_dir, "/"), "data/", photo),
    credit = if (!is.null(credit)) .u8(credit))

  wr <- within_rank(dp)
  by_cov <- list()
  for (cv in covs) {
    lv <- sort(unique(norm(dp[[cv]]))); lv <- lv[lv != "NA"]
    by_cov[[cv]] <- stats::setNames(lapply(lv, function(l)
      web_rows(within_rank(dp[norm(dp[[cv]]) == l, , drop = FALSE]))), lv)
  }
  fw_preds[[p]] <- list(slug = slug, name = p, name_fr = .u8(fr_pred_name(p)),
                        ranks = web_rows(wr), byCov = by_cov)

  # R reference values (full tables, NA included) for the engine parity test.
  ref[[slug]] <- list(rank_tables = lapply(wr, function(M) M[, c("label", "value_item",
                        "value_occ", "pct_occ", "value_w", "pct_w", "num", "pnum")]),
                      digestion = dg_all[dg_all$predator_common == p,
                                         setdiff(names(dg_all), "predator_common")])
  message(sprintf("  %-24s %5d records  %4d stomachs  photo: %s", p, nrow(dp), nrow(st),
                  if (is.null(photo)) "no" else "yes"))
}

## ---- 7. Manifest, food web, reference ------------------------------------------
summ <- dv_summary(prep)
manifest <- list(
  title = "Taxonomic Prey Trees Explorer: southern Gulf of St. Lawrence",
  title_fr = "Explorateur des arbres taxonomiques de proies : sud du golfe du Saint-Laurent",
  intro_en = paste("The diet of five commercial fish of the southern Gulf of St. Lawrence",
    "(Atlantic cod, American plaice, yellowtail flounder, winter flounder and white hake),",
    "from the stomachs collected during the September bottom-trawl survey of Fisheries",
    "and Oceans Canada in 2004-2006 and 2018-2019. Every number on screen is computed",
    "by the DietView R package, and every view gives the R code that reproduces it."),
  intro_fr = paste("Le régime alimentaire de cinq poissons commerciaux du sud du golfe du",
    "Saint-Laurent (morue franche, plie canadienne, limande à queue jaune, plie rouge",
    "et merluche blanche), d'après les estomacs prélevés lors du relevé au chalut de fond de",
    "septembre de Pêches et Océans Canada en 2004-2006 et 2018-2019. Chaque chiffre",
    "affiché est calculé par le package R DietView, et chaque vue donne le code R qui",
    "la reproduit."),
  learn_url = "../articles/cadi-explorer.html",
  prep_note = "# `prep`: built as in the DietView article \"Rebuilding the CADI diet explorer\".",
  strings = list(en = list(statPeriods = "Periods"), fr = list(statPeriods = "Périodes")),
  source = paste("September bottom-trawl survey of the southern Gulf of St. Lawrence,",
    "Fisheries and Oceans Canada (sgsl_diet, shipped with DietView; Open Government",
    "Licence - Canada). Prey taxonomy: sgsl_lineage (WoRMS). Weight = prey wet weight.",
    "Plants, algae, foraminifera and nematodes removed; five commercial predators."),
  source_fr = paste("Relevé au chalut de fond de septembre du sud du golfe du Saint-Laurent,",
    "Pêches et Océans Canada (sgsl_diet, fourni avec DietView; Licence du gouvernement",
    "ouvert - Canada). Taxonomie des proies : sgsl_lineage (WoRMS). Poids = poids humide",
    "des proies. Plantes, algues, foraminifères et nématodes retirés; cinq prédateurs commerciaux."),
  ranks = ranks, rank_labels = rank_labels, covariates = covs,
  taxonomy_mode = "table", taxonomy_source = "sgsl_lineage (WoRMS)",
  has_digestion = TRUE, has_count = TRUE,
  n_predators = length(preds), total_stomachs = length(unique(d$stomach_id)),
  total_records = nrow(d), period_levels = sort(unique(d$period)),
  fr_labels = as.list(fr_map), palette = as.list(pal), gap_color = "#D9D9D9",
  gap_labels = gap_labels, n_gap_records = sum(apply(d[ranks], 1, function(r) any(grepl("\\(no ", r)))),
  n_unidentified = sum(is.na(d$kingdom)),
  n_no_weight = sum(is.na(d$prey_weight_g)), n_no_count = sum(is.na(d$prey_count)),
  n_single_record_stomachs = sum(table(d$stomach_id) == 1),
  cleaning = cleaning, size_breaks = c(list(default = default_breaks), custom_breaks),
  dietview_version = as.character(packageVersion("DietView")),
  built = format(Sys.Date()),
  summary = summ,
  predators = unname(man_preds))
write_json(manifest, file.path(out_dir, "manifest.json"), auto_unbox = TRUE,
           null = "null", digits = NA, dataframe = "rows")
cov_levels <- lapply(stats::setNames(covs, covs), function(cv) { v <- sort(unique(norm(d[[cv]]))); v[v != "NA"] })
write_json(list(ranks = rank_labels, covLevels = cov_levels, predators = unname(fw_preds)),
           file.path(out_dir, "foodweb.json"), auto_unbox = TRUE, digits = NA, null = "null")
write_json(ref, file.path(out_dir, "reference", "r_reference.json"),
           auto_unbox = TRUE, digits = NA, dataframe = "rows", na = "null")
message(sprintf(">> Exported %d predators, %d records, %d stomachs to %s/",
                length(preds), nrow(d), length(unique(d$stomach_id)), out_dir))
