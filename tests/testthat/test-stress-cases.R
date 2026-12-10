# Cases found by running DietView on nine open diet datasets (December 2026):
# DFO bluefin tuna and harp seal stomachs, Conception Bay larval fish, Cefas
# DAPSTOM cod, Salish Sea seal hard parts, dottyback 18S/COI, brown shrimp
# 12S/COI and Arctic wolf spiders. The data below are small synthetic copies of
# the shapes that broke or misled.

test_that("prey names are cleaned before a WoRMS or GBIF lookup", {
  q <- DietView:::.dv_query_name
  expect_identical(q("Gadus morhua or G. ogac"), "Gadus")           # harp seal
  expect_true(is.na(q("Gadid or Merluccid")))                        # Salish hard parts
  expect_true(is.na(q("Sebastes/Helicolenus")))
  expect_identical(q("Liparis  sp."), "Liparis")
  expect_identical(q("AMMODYTES SPP"), "Ammodytes")                  # DAPSTOM
  expect_identical(q("PSEUDOCALANUS ELONGATUS (FEMALE)"), "Pseudocalanus elongatus")
  expect_identical(q("MACROPIPUS (LIOCARCINUS) DEPURATOR"), "Macropipus depurator")
  expect_identical(q("COPEPODA-CALANOIDA"), "Calanoida")
  expect_identical(q("OSTEICHTHYS - TELEOSTEI"), "Teleostei")
  expect_identical(q("Cyclopterid spp."), "Cyclopteridae")
  expect_identical(q("Myxinid species"), "Myxinidae")
  expect_identical(q("unident. Pleuronectidae"), "Pleuronectidae")
  expect_identical(q("other Araneae"), "Araneae")                    # spiders
  expect_identical(q("unident. Cottidae ?"), "Cottidae")
  expect_identical(q("Calanus cf. finmarchicus"), "Calanus")
  expect_identical(q("Scomberesox saurus saurus"), "Scomberesox saurus saurus")
  for (nm in c("EMPTY", "DIGESTED REMAINS", "Unidentified prey", "Fish, Unidentified",
               "ROCK/STONES", "GUT EVERTED/REGURGITATED", "", NA))
    expect_true(is.na(q(nm)), info = nm)
})

test_that("only labels naming two taxa are reported as ambiguous", {
  raw <- c("Gadid or Merluccid", "ROCK/STONES", "Unidentified prey", "Gadus morhua")
  expect_warning(amb <- DietView:::.dv_warn_ambiguous(raw, DietView:::.dv_query_name(raw)),
                 "more than one taxon")
  expect_identical(amb, "Gadid or Merluccid")
})

test_that("a fuzzy hit must be the same kind of name", {
  ok <- DietView:::.dv_fuzzy_ok
  expect_true(ok("Gasterosteus aculateus", "Gasterosteus aculeatus"))
  expect_true(ok("Pseudoplueronectes americanus", "Pseudopleuronectes americanus"))
  expect_true(ok("Hexagrammmos", "Hexagrammos"))
  expect_false(ok("Pholididae", "Pholadidea"))    # gunnels vs a bivalve
  expect_false(ok("Lamprey", "Lampea"))           # common name vs a ctenophore
  expect_false(ok("Mud", "Mus"))                  # too short to tell
  expect_false(ok("Gadus morhua", "Gadus"))       # species vs genus
  expect_false(ok("Cyclopteridae", "Cyclopterus")) # family vs genus
})

seal <- function() {
  d <- data.frame(
    seal  = c("s1", "s1", "s2", "s3", "s4", "s4"),
    prey  = c("Boreogadus saida", "Mallotus villosus", "Empty", "Empty",
              "Boreogadus saida", "Empty"),
    area  = c("A", "A", "A", "B", "B", "B"),
    stringsAsFactors = FALSE)
  d$predator <- "Harp seal"
  d$kingdom <- "Animalia"; d$phylum <- "Chordata"; d$class <- "Teleostei"
  d$order <- ifelse(d$prey == "Mallotus villosus", "Osmeriformes", "Gadiformes")
  d$family <- ifelse(d$prey == "Mallotus villosus", "Osmeridae", "Gadidae")
  d$genus <- sub(" .*", "", d$prey); d$species <- d$prey
  d[d$prey == "Empty", c("kingdom","phylum","class","order","family","genus","species")] <- NA
  d
}
sp_seal <- dv_spec(predator = "predator", stomach = "seal", prey_name = "prey",
                   covariates = "area")

test_that("empty stomachs are set aside and counted, not read as a prey", {
  d <- seal()
  expect_warning(p <- dv_prepare(d, sp_seal, taxonomy = "columns", empty = "empty",
                                 verbose = FALSE), "empty row and prey records")
  expect_equal(nrow(p$data), 3L)                         # s1 x2, s4 x1
  expect_setequal(p$empty$seal, c("s2", "s3"))            # s4 has prey: not empty
  s <- dv_summary(p)
  expect_equal(s$n_stomachs, 2L); expect_equal(s$n_empty, 2L)
  expect_equal(s$pct_empty, 50)
  sb <- dv_summary(p, by = "area")
  expect_equal(sb$n_empty[sb$area == "A"], 1L)
  expect_equal(sb$pct_empty[sb$area == "B"], 50)
  expect_output(print(p), "empty")
})

test_that("empty can be a logical column, and a group of empty stomachs keeps a row", {
  d <- seal()[c(1, 2, 3), ]
  d$area[3] <- "C"
  d$is_empty <- d$prey == "Empty"
  p <- dv_prepare(d, sp_seal, taxonomy = "columns", empty = "is_empty", verbose = FALSE)
  sb <- dv_summary(p, by = "area")
  expect_equal(sb$n_stomachs[sb$area == "C"], 0L)
  expect_equal(sb$pct_empty[sb$area == "C"], 100)
  expect_error(dv_prepare(transform(d, is_empty = "x"), sp_seal, taxonomy = "columns",
                          empty = "is_empty", verbose = FALSE), "logical")
})

test_that("a prey called 'empty' without empty = gives a warning", {
  expect_warning(dv_prepare(seal(), sp_seal, taxonomy = "columns", verbose = FALSE),
                 "empty = ")
})

test_that("read thresholds are refused on shares and percentages", {
  x <- data.frame(s = c("a", "a", "a", "b"), prey_name = c("x", "y", "z", "x"),
                  pct = c(60.5, 0.4, 39.1, 100))
  expect_warning(f <- dv_filter_reads(x, sample = "s", reads = "pct", verbose = FALSE),
                 "shares")
  expect_equal(nrow(f), 4L)                              # 0.4 % kept, not cut as < 1 read
  expect_error(suppressWarnings(dv_filter_reads(x, "s", "pct", min_reads = 1, verbose = FALSE)),
               "min_rra")
  expect_error(suppressWarnings(dv_filter_reads(x, "s", "pct", min_sample_reads = 10,
                                               verbose = FALSE)), "min_rra")
  f2 <- suppressWarnings(dv_filter_reads(x, "s", "pct", min_rra = 0.01, verbose = FALSE))
  expect_equal(nrow(f2), 3L)
})

test_that("dv_wide_to_long reports stacked sample kinds and samples with no record", {
  w <- data.frame(type = c("Sediment", "Stomach", "Stomach"),
                  id = c("o1", "o1", "o2"), family = c("Gadidae", "Gadidae", "Mysidae"),
                  S1 = c(5, 2, 0), S2 = c(0, 0, 0), S3 = c(NA, NA, NA))
  expect_warning(expect_warning(dv_wide_to_long(w, id_cols = c("type", "id", "family")),
                                "repeats"), "no non-zero value")
  st <- w[w$type == "Stomach", ]
  expect_warning(l <- dv_wide_to_long(st, id_cols = c("type", "id", "family")),
                 "no non-zero value")
  expect_identical(attr(l, "empty_samples"), "S2")
  expect_identical(attr(l, "missing_samples"), "S3")
  # collapse_by keeps the columns that hold one value per group
  w2 <- data.frame(id = c("o1", "o2", "o3"), family = c("Gadidae", "Gadidae", "Mysidae"),
                   class = c("Teleostei", "Teleostei", "Malacostraca"),
                   S1 = c(5, 3, 1))
  l2 <- dv_wide_to_long(w2, id_cols = c("id", "family", "class"), collapse_by = "family")
  expect_true(all(c("family", "class", "reads") %in% names(l2)))
  expect_false("id" %in% names(l2))
  expect_equal(l2$reads[l2$family == "Gadidae"], 8)
})

test_that("dv_merge_markers averages per-marker RRA within a sample", {
  x <- data.frame(sample = c("s1", "s1", "s1", "s2", "s2", "s3"),
                  marker = c("18S", "COI", "COI", "18S", "COI", "18S"),
                  family = c("Calanidae", "Calanidae", "Gadidae", "Mysidae", NA, "Mysidae"),
                  reads = c(900, 100, 300, 50, 10, 7), predator = "cod")
  m <- dv_merge_markers(x, "sample", "marker", "family", "reads")
  expect_equal(as.vector(tapply(m$proportion, m$sample, sum)), c(1, 1, 1))
  expect_equal(m$proportion[m$sample == "s1" & m$family == "Calanidae"], 0.625)
  expect_equal(m$markers[m$sample == "s1" & m$family == "Gadidae"], "COI")
  # s3 was sequenced with 18S only: COI is NA there, not 0
  expect_true(is.na(m$rra_COI[m$sample == "s3"]))
  expect_equal(m$proportion[m$sample == "s3"], 1)
  # an unidentified taxon is its own group
  expect_equal(m$proportion[m$sample == "s2" & is.na(m$family)], 0.5)
  expect_true("predator" %in% names(m))
  expect_match(attr(m, "merge_note"), "18S and COI merged at family")
  mx <- dv_merge_markers(x, "sample", "marker", "family", "reads", method = "max")
  expect_equal(mx$proportion[mx$sample == "s1" & mx$family == "Calanidae"], 1 / 1.75)
  expect_warning(dv_merge_markers(x[x$marker == "18S", ], "sample", "marker", "family", "reads"),
                 "Only one marker")
})
