ranks7 <- c("kingdom", "phylum", "class", "order", "family", "genus", "species")

toy_reads <- function() {
  data.frame(
    sample = c("s1", "s1", "s1", "s1", "s2", "s2", "s2", "s3"),
    prey_name = c("Calanus", "Sebastes", "Homo sapiens", NA, "Calanus", "Pandalus", "Themisto", "Sebastes"),
    genus = c("Calanus", "Sebastes", "Homo", NA, "Calanus", "Pandalus", "Themisto", "Sebastes"),
    class = c("Copepoda", "Teleostei", "Mammalia", NA, "Copepoda", "Malacostraca", "Malacostraca", "Teleostei"),
    reads = c(900, 500, 50, 40, 990, 9, 1, 300),
    stringsAsFactors = FALSE)
}

test_that("dv_filter_reads applies its steps in order and logs them", {
  x <- toy_reads()
  out <- dv_filter_reads(x, "sample", "reads", exclude = c("sebastes", "Mammalia"),
                        drop_unresolved = TRUE, min_reads = 2, min_rra = 0.005,
                        verbose = FALSE)
  # Sebastes (2 records) and human excluded; NA unresolved; Themisto (1 read)
  # below min_reads; Pandalus: 9 / 999 = 0.9% kept
  expect_equal(sort(out$prey_name), c("Calanus", "Calanus", "Pandalus"))
  log <- attr(out, "read_filter")
  expect_equal(log$step, c("exclude", "unresolved", "min_sample_reads", "min_taxon_share",
                           "min_reads", "min_rra"))
  expect_equal(log$records_removed, c(3L, 1L, 0L, 0L, 1L, 0L))
  expect_equal(log$reads_removed, c(850, 40, 0, 0, 1, 0))
  expect_equal(log$samples_emptied, c(1L, 0L, 0L, 0L, 0L, 0L))   # s3 held only host DNA
  # dataset-wide threshold: Themisto (1) and Pandalus (9) are < 1% of 1900 reads
  out3 <- dv_filter_reads(x, "sample", "reads", exclude = c("sebastes", "Mammalia"),
                         drop_unresolved = TRUE, min_taxon_share = 0.01, verbose = FALSE)
  expect_equal(sort(unique(out3$prey_name)), "Calanus")
  expect_equal(attr(out3, "read_filter")$records_removed[4], 2L)
  expect_equal(attr(log, "samples_lost"), "s3")
  expect_equal(nrow(attr(log, "removed")), 5L)
  expect_true(all(c("exclude", "unresolved", "min_reads") %in% attr(log, "removed")$filter_step))
})

test_that("dv_filter_reads computes min_rra after exclusion", {
  x <- toy_reads()[1:3, ]          # s1: Calanus 900, Sebastes 500, human 50
  # with host DNA in the denominator Calanus is 62%; after exclusion it is 100%
  out <- dv_filter_reads(x, "sample", "reads", exclude = "Sebastes", min_rra = 0.05,
                        verbose = FALSE)
  # human: 50 / 950 = 5.3% -> kept
  expect_equal(sort(out$prey_name), c("Calanus", "Homo sapiens"))
  out2 <- dv_filter_reads(x, "sample", "reads", min_rra = 0.05, verbose = FALSE)
  # without the exclusion, human is 50 / 1450 = 3.4% -> removed
  expect_false("Homo sapiens" %in% out2$prey_name)
})

test_that("dv_filter_reads checks its arguments and reports", {
  x <- toy_reads()
  expect_error(dv_filter_reads(x, "nope", "reads"), "not in `data`")
  expect_error(dv_filter_reads(x, "sample", "reads", min_rra = 1), "min_rra")
  expect_error(dv_filter_reads(x, "sample", "reads", min_reads = -1), "min_reads")
  expect_error(dv_filter_reads(x, "sample", "reads", match_cols = "zz"), "match_cols")
  msgs <- testthat::capture_messages(dv_filter_reads(x, "sample", "reads", exclude = "Sebastes"))
  expect_match(msgs[1], "kept 6 of 8")
  expect_match(msgs[2], "exclude")
  # nothing asked: only zero-read records would go
  expect_equal(nrow(dv_filter_reads(x, "sample", "reads", verbose = FALSE)), 8L)
})

paired_preps <- function() {
  lin <- data.frame(prey = c("Calanus", "Pandalus", "Themisto", "Gadus"),
                    kingdom = "Animalia",
                    phylum = c("Arthropoda", "Arthropoda", "Arthropoda", "Chordata"),
                    class = c("Copepoda", "Malacostraca", "Malacostraca", "Teleostei"),
                    order = c("Calanoida", "Decapoda", "Amphipoda", "Gadiformes"),
                    family = c("Calanidae", "Pandalidae", "Hyperiidae", "Gadidae"),
                    genus = c("Calanus", "Pandalus", "Themisto", "Gadus"),
                    species = NA_character_, stringsAsFactors = FALSE)
  vis <- data.frame(id = c("u1", "u1", "u2", "u3", "u4"),
                    pred = "redfish",
                    prey = c("Calanus", "Pandalus", "Calanus", NA, "Gadus"),
                    g = c(1, 3, 2, 1, 5), stringsAsFactors = FALSE)
  dna <- data.frame(id = c("u1", "u2", "u2", "u3", "u5"),
                    pred = "redfish",
                    prey = c("Calanus", "Calanus", "Themisto", "Pandalus", "Gadus"),
                    reads = c(100, 50, 50, 10, 10), stringsAsFactors = FALSE)
  sv <- dv_spec(predator = "pred", stomach = "id", prey_name = "prey", weight = "g")
  sd <- dv_spec(predator = "pred", stomach = "id", prey_name = "prey", weight = "reads",
                weight_type = "rra")
  list(
    vis = suppressWarnings(dv_prepare(vis, sv, taxonomy = "table", lineage = lin, verbose = FALSE)),
    dna = suppressWarnings(dv_prepare(dna, sd, taxonomy = "table", lineage = lin, verbose = FALSE)))
}

test_that("dv_compare_methods pairs units and counts detections", {
  p <- paired_preps()
  expect_message(cmp <- dv_compare_methods(p$vis, p$dna, rank = "genus",
                                           labels = c("Visual", "DNA")),
                 "3 units are shared")
  expect_equal(attr(cmp, "n_units"), 3L)            # u1, u2, u3
  row <- function(t) cmp[cmp$taxon == t, ]
  expect_equal(row("Calanus")$n_both, 2L)          # u1, u2
  expect_equal(row("Calanus")$fo_a, 100 * 2 / 3)
  expect_equal(row("Pandalus")$n_only_a, 1L)       # u1 visual
  expect_equal(row("Pandalus")$n_only_b, 1L)       # u3 DNA
  expect_equal(row("Pandalus")$detected_by, "both")
  expect_equal(row("Themisto")$detected_by, "DNA")
  expect_false("Gadus" %in% cmp$taxon)             # only in unpaired units
  # visual weight over paired units, identified at genus: Calanus 3, Pandalus 3
  expect_equal(row("Calanus")$share_a, 50)
  # DNA mean RRA: u1 Calanus 1; u2 Calanus .5, Themisto .5; u3 Pandalus 1
  expect_equal(row("Calanus")$share_b, 100 * 1.5 / 3)
  expect_equal(attr(cmp, "n_empty_a"), 1L)         # u3 has no genus visually
  # per-unit Jaccard: u1 1/2, u2 1/2, u3 0 (visual has nothing) -> mean 1/3
  expect_equal(attr(cmp, "jaccard_mean"), 1 / 3)
  pa <- c(50, 50, 0) / 100; pb <- c(50, 100 / 3, 100 / 6) / 100
  expect_equal(attr(cmp, "schoener"), 1 - 0.5 * sum(abs(pa - pb)))
})

test_that("dv_compare_methods unpaired, records currency and plot", {
  p <- paired_preps()
  cmp <- dv_compare_methods(p$vis, p$dna, rank = "Genus", paired = FALSE,
                            currency = "records")
  expect_null(cmp$n_both)
  expect_equal(attr(cmp, "n_units"), c(4L, 4L))
  expect_true("Gadus" %in% cmp$taxon)
  expect_equal(sum(cmp$share_a), 100)
  fig <- suppressMessages(dv_compare_methods(p$vis, p$dna, rank = "genus", plot = TRUE))
  expect_s3_class(fig, "plotly")
  expect_error(dv_compare_methods(p$vis, p$dna, labels = c("x", "x")), "two different")
  expect_error(dv_compare_methods(p$vis, list()), "dietview_prep")
  q <- p$dna; q$data$id <- paste0("z", q$data$id)
  expect_error(dv_compare_methods(p$vis, q), "No sampling unit")
})

test_that("the shipped redfish data run end to end", {
  lin <- gsl_redfish_lineage[c("prey_name", ranks7)]
  sv <- dv_spec(predator = "predator", stomach = "sample_id", prey_name = "prey_name",
                weight = "prey_weight_g", covariates = "size_class")
  vis <- suppressWarnings(dv_prepare(gsl_redfish_sca, sv, taxonomy = "table",
                                     lineage = lin, verbose = FALSE))
  d <- merge(gsl_redfish_dna, gsl_redfish_lineage, by = "prey_name", all.x = TRUE)
  d <- dv_filter_reads(d, "sample_id", "reads",
                      exclude = c("Sebastes", "Fungi", "Insecta", "Mammalia",
                                  "Amoebozoa", "Nematoda"),
                      drop_unresolved = TRUE, min_rra = 0.01, verbose = FALSE)
  expect_false(any(d$genus %in% "Sebastes" | d$class %in% "Mammalia"))
  sd <- dv_spec(predator = "predator", stomach = "sample_id", prey_name = "prey_name",
                weight = "reads", weight_type = "rra", covariates = "size_class")
  dna <- dv_prepare(d, sd, taxonomy = "columns", verbose = FALSE)
  cmp <- suppressMessages(dv_compare_methods(vis, dna, rank = "order",
                                             labels = c("Visual", "DNA")))
  expect_gt(nrow(cmp), 5)
  expect_true(all(c("both", "DNA") %in% cmp$detected_by))
  expect_gte(attr(cmp, "schoener"), 0); expect_lte(attr(cmp, "schoener"), 1)
  expect_equal(length(unique(gsl_redfish_dna$sample_id)), 185L)
  expect_true(setequal(gsl_redfish_dna$sample_id, gsl_redfish_sca$sample_id))
  expect_equal(gsl_redfish_lineage$class[gsl_redfish_lineage$prey_name == "Rossia"],
               "Cephalopoda")
})

test_that("a homonym across kingdoms keeps the animal record", {
  skip_if_not_installed("worrms")
  cls <- function(ranks, names) data.frame(rank = ranks, scientificname = names)
  local_worms(
    classification = function(id, ...) {
      if (id == 138481) cls(c("Kingdom", "Phylum", "Class", "Order", "Family", "Genus"),
                            c("Animalia", "Mollusca", "Cephalopoda", "Sepiida",
                              "Sepiolidae", "Rossia"))
      else cls(c("Kingdom", "Phylum", "Class", "Genus"),
               c("Chromista", "Heterokontophyta", "Bacillariophyceae", "Rossia"))
    },
    names = function(name, ...) list(data.frame(
      AphiaID = c(602300L, 138481L), scientificname = "Rossia",
      status = "accepted", valid_AphiaID = c(602300L, 138481L),
      valid_name = "Rossia", kingdom = c("Chromista", "Animalia"))),
    taxamatch = function(name, ...) stop("(204) No Content"))
  out <- dv_taxonomy_worms(data.frame(prey_id = NA, prey_name = "Rossia"),
                           cache_dir = NULL, verbose = FALSE)
  expect_equal(out$class, "Cephalopoda")
  expect_true(out$homonym)
})


test_that("dv_filter_reads subtracts negative controls and drops shallow samples", {
  x <- data.frame(sample = c("s1", "s1", "s2", "s2", "s3", "b1", "b1", "b2"),
                  prey_name = c("Calanus", "Homo sapiens", "Calanus", "Homo sapiens",
                                "Pandalus", "Homo sapiens", "Calanus", "Homo sapiens"),
                  reads = c(500L, 40L, 300L, 10L, 30L, 25L, 5L, 12L))
  out <- dv_filter_reads(x, "sample", "reads", blanks = c("b1", "b2"),
                        min_sample_reads = 100, verbose = FALSE)
  # human: max in blanks 25 -> s1 40-25 = 15 kept, s2 10-25 <= 0 removed;
  # Calanus: max 5 -> 495, 295; s3 (30 reads) too shallow
  expect_equal(out$reads[out$sample == "s1"], c(495L, 15L))
  expect_equal(out$reads[out$sample == "s2"], 295L)
  expect_false(any(out$sample %in% c("s3", "b1", "b2")))
  expect_true(is.integer(out$reads))
  log <- attr(out, "read_filter")
  expect_equal(log$step[1:2], c("controls", "blanks"))
  expect_equal(log$records_removed[log$step == "controls"], 3L)
  expect_equal(log$records_removed[log$step == "blanks"], 1L)
  expect_equal(log$reads_removed[log$step == "blanks"], 25 + 10 + 5 + 5)
  expect_equal(log$samples_emptied[log$step == "min_sample_reads"], 1L)
  expect_equal(unname(attr(log, "blank_max")[c("Calanus", "Homo sapiens")]), c(5, 25))
  expect_equal(attr(log, "samples_lost"), "s3")
  expect_error(dv_filter_reads(x, "sample", "reads", blanks = "zz"), "None of `blanks`")
  expect_error(dv_filter_reads(x, "sample", "reads", blanks = "b1", taxon = "zz"), "taxon")
  expect_error(dv_filter_reads(x, "sample", "reads", min_sample_reads = -1), "min_sample_reads")
})

test_that("dv_compare_methods bootstrap intervals bracket the estimates and are reproducible", {
  p <- paired_preps()
  # with 6 units, a few resamples hold no weight for one method: they are left
  # out of the intervals (warning), and n_boot_valid says how many remain
  quiet <- function(x) suppressWarnings(suppressMessages(x))
  c1 <- quiet(dv_compare_methods(p$vis, p$dna, rank = "genus", ci = TRUE,
                                 n_boot = 200, seed = 42))
  c2 <- quiet(dv_compare_methods(p$vis, p$dna, rank = "genus", ci = TRUE,
                                 n_boot = 200, seed = 42))
  expect_identical(c1, c2)
  for (v in c("fo_a", "fo_b", "share_a", "share_b", "fo_diff", "share_diff")) {
    expect_true(all(c1[[paste0(v, "_lo")]] <= c1[[v]] + 1e-9))
    expect_true(all(c1[[paste0(v, "_hi")]] >= c1[[v]] - 1e-9))
  }
  expect_equal(c1$fo_diff, c1$fo_b - c1$fo_a)
  sm <- attr(c1, "summary")
  expect_true(all(c("schoener_lo", "schoener_hi", "jaccard_lo", "jaccard_hi",
                    "n_boot_valid") %in% names(sm)))
  expect_lte(sm$n_boot_valid, 200)
  expect_lte(sm$schoener_lo, sm$schoener); expect_gte(sm$schoener_hi, sm$schoener)
  # the session's random state is left as it was
  set.seed(1); r1 <- runif(1)
  set.seed(1); invisible(quiet(dv_compare_methods(p$vis, p$dna, rank = "genus",
                                                  ci = TRUE, n_boot = 60, seed = 9)))
  r2 <- runif(1)
  expect_equal(r1, r2)
  expect_error(dv_compare_methods(p$vis, p$dna, ci = TRUE, n_boot = 10), "n_boot")
  expect_error(dv_compare_methods(p$vis, p$dna, ci = TRUE, conf = 1), "conf")
  fig <- quiet(dv_compare_methods(p$vis, p$dna, rank = "genus", ci = TRUE,
                                  n_boot = 60, plot = TRUE))
  expect_s3_class(fig, "plotly")
})

test_that("dv_compare_methods compares within strata", {
  p <- paired_preps()
  p$vis$data$zone <- ifelse(p$vis$data$id %in% c("u1", "u2"), "north", "south")
  cmp <- suppressMessages(dv_compare_methods(p$vis, p$dna, rank = "genus", by = "zone"))
  expect_equal(names(cmp)[1], "zone")
  sm <- attr(cmp, "summary")
  expect_equal(sm$zone, c("north", "south"))
  expect_equal(sm$n_units, c(2L, 1L))                   # u1, u2 | u3
  north <- cmp[cmp$zone == "north", ]
  expect_equal(north$fo_a[north$taxon == "Calanus"], 100)
  expect_error(dv_compare_methods(p$vis, p$dna, by = "nope"), "not in `a`")
  expect_error(dv_compare_methods(p$vis, p$dna, by = "zone", plot = TRUE), "one stratum")
})

test_that("dv_compare_methods labels homonyms the same way in both methods", {
  lin <- function(cls) data.frame(prey = "Rossia", kingdom = "Animalia",
                                  phylum = "Mollusca", class = cls, order = NA,
                                  family = NA, genus = "Rossia", species = NA)
  va <- data.frame(id = c("u1", "u2"), pred = "x", prey = c("Rossia", "Rossia"), g = 1)
  # in `b`, a second genus "Rossia" sits under another class (a homonym)
  vb <- data.frame(id = c("u1", "u2"), pred = "x", prey = c("Rossia", "Rossia2"), g = 1)
  lb <- rbind(lin("Cephalopoda"), transform(lin("Other"), prey = "Rossia2"))
  sp <- dv_spec(predator = "pred", stomach = "id", prey_name = "prey", weight = "g")
  a <- dv_prepare(va, sp, taxonomy = "table", lineage = lin("Cephalopoda"), verbose = FALSE)
  b <- dv_prepare(vb, sp, taxonomy = "table", lineage = lb, verbose = FALSE)
  cmp <- dv_compare_methods(a, b, rank = "genus")
  ceph <- cmp[grepl("Cephalopoda", cmp$taxon), ]
  expect_equal(nrow(ceph), 1L)                          # one label for the squid
  expect_equal(ceph$detected_by, "both")
  expect_equal(nrow(cmp), 2L)
})

test_that("weight_type = 'proportion' keeps supplied proportions and the note", {
  x <- data.frame(s = c("a", "a", "b"), pred = "seal",
                  prey = c("Calanus", "Pandalus", "Calanus"), p = c(0.6, 0.2, 0.9))
  lin <- data.frame(prey = c("Calanus", "Pandalus"), kingdom = "Animalia",
                    phylum = "Arthropoda", class = c("Copepoda", "Malacostraca"),
                    order = NA, family = NA, genus = c("Calanus", "Pandalus"), species = NA)
  sp <- dv_spec(predator = "pred", stomach = "s", prey_name = "prey", weight = "p",
                weight_type = "proportion", merge_note = "16S and COI, mean of markers")
  prep <- dv_prepare(x, sp, taxonomy = "table", lineage = lin, verbose = FALSE)
  expect_equal(prep$data$p, x$p)                        # not rescaled
  expect_equal(prep$spec$weight, "p")
  rt <- dv_rank_table(dv_tree(prep), "Genus")
  expect_equal(rt$pct_w[rt$label == "Calanus"], 100 * 1.5 / 1.7, tolerance = 1e-6)
  expect_output(print(prep), "16S and COI, mean of markers")
  expect_output(print(prep), "as supplied")
  out <- withr::local_tempfile(fileext = ".html")
  dv_export_dashboard(prep, out, self_contained = FALSE)
  expect_true(any(grepl("mean of markers", readLines(out, warn = FALSE))))
  bad <- x; bad$p[1] <- 1.4
  expect_error(dv_prepare(bad, sp, taxonomy = "table", lineage = lin, verbose = FALSE),
               "outside \\[0, 1\\]")
  rounded <- x; rounded$p[2] <- 0.4004     # 1.0004: rounding, no warning
  expect_silent(dv_prepare(rounded, sp, taxonomy = "table", lineage = lin, verbose = FALSE))
  over <- x; over$p[2] <- 0.6
  expect_warning(dv_prepare(over, sp, taxonomy = "table", lineage = lin, verbose = FALSE),
                 "summing to more than 1")
  expect_error(dv_spec(predator = "pred", stomach = "s", prey_name = "prey",
                       weight_type = "proportion"), "the proportions")
  expect_error(dv_spec(predator = "pred", stomach = "s", prey_name = "prey",
                       merge_note = c("a", "b")), "merge_note")
})

test_that("WoRMS subgenus is dropped from species labels only", {
  expect_equal(DietView:::.dv_drop_subgenus(c("Boreomysis (Boreomysis) arctica",
                                               "Tomopteris (Johnstonella)", "Gadus morhua")),
               c("Boreomysis arctica", "Tomopteris (Johnstonella)", "Gadus morhua"))
})

test_that("a failed WoRMS name batch falls back to one-name requests", {
  skip_if_not_installed("worrms")
  cls <- function(ranks, names) data.frame(rank = ranks, scientificname = names)
  local_worms(
    classification = function(id, ...) cls(c("Kingdom", "Class", "Genus"),
                                            c("Animalia", "Copepoda", "Calanus")),
    names = function(name, ...) data.frame(AphiaID = 104152L, scientificname = "Calanus",
                                           status = "accepted", valid_AphiaID = 104152L,
                                           valid_name = "Calanus"),
    taxamatch = function(name, ...) stop("(204) No Content"))
  # the batch service is down (HTTP 500); the one-name service answers
  testthat::local_mocked_bindings(
    wm_records_names = function(name, ...) stop("Internal Server Error (HTTP 500)"),
    .package = "worrms")
  out <- dv_taxonomy_worms(data.frame(prey_id = NA, prey_name = c("Calanus", "Calanus x")),
                           cache_dir = NULL, verbose = FALSE)
  expect_equal(out$match_type, c("exact", "exact"))
  expect_equal(out$class, c("Copepoda", "Copepoda"))
})

test_that("a blank is subtracted once per sample and taxon, not once per ASV", {
  x <- data.frame(sample = c("s1", "s1", "blank1"), prey_name = "Taxon A",
                  asv = c("ASV1", "ASV2", "ASV1"), reads = c(80, 60, 20))
  out <- dv_filter_reads(x, "sample", "reads", blanks = "blank1", verbose = FALSE)
  expect_equal(sum(out$reads), 120)
  expect_equal(out$reads, c(80, 60) * 120 / 140)
})

test_that("negative or infinite reads stop the cleaning", {
  x <- data.frame(sample = c("s1", "s2"), prey_name = "A", reads = c(10, -1))
  expect_error(dv_filter_reads(x, "sample", "reads", verbose = FALSE), "negative or infinite")
  x$reads <- c(10, 2.5)
  expect_warning(dv_filter_reads(x, "sample", "reads", verbose = FALSE), "not whole numbers")
})

test_that("bootstrap resamples without a quantity are NA, not a diet of zeros", {
  lin <- data.frame(prey = c("Calanus", "Pandalus"), kingdom = "Animalia",
                    phylum = "Arthropoda", class = c("Copepoda", "Malacostraca"),
                    order = c("Calanoida", "Decapoda"), family = c("Calanidae", "Pandalidae"),
                    genus = c("Calanus", "Pandalus"), species = NA)
  # method A has a weight in one unit only, so many resamples hold no weight
  a <- data.frame(pred = "redfish", unit = paste0("u", 1:6), prey = "Calanus",
                  w = c(1, NA, NA, NA, NA, NA))
  b <- data.frame(pred = "redfish", unit = paste0("u", 1:6),
                  prey = rep(c("Calanus", "Pandalus"), 3), w = 1)
  sp <- dv_spec(predator = "pred", stomach = "unit", prey_name = "prey", weight = "w")
  pa <- suppressMessages(dv_prepare(a, sp, taxonomy = "table", lineage = lin, verbose = FALSE))
  pb <- suppressMessages(dv_prepare(b, sp, taxonomy = "table", lineage = lin, verbose = FALSE))
  expect_warning(cmp <- dv_compare_methods(pa, pb, rank = "order", ci = TRUE,
                                           n_boot = 200, seed = 1),
                 "left out of the intervals")
  s <- attr(cmp, "summary")
  expect_lt(s$n_boot_valid, 200)
  expect_gt(s$n_boot_valid, 0)
  expect_true(s$schoener_lo >= 0 && s$schoener_hi <= 1)
})

test_that("a taxon's count in a blank is its total over the blank's rows", {
  x <- data.frame(sample = c("s1", "blank1", "blank1", "blank2"),
                  prey_name = "Taxon A", asv = c("ASV1", "ASV1", "ASV2", "ASV1"),
                  reads = c(100, 20, 15, 10))
  out <- dv_filter_reads(x, "sample", "reads", blanks = c("blank1", "blank2"),
                        verbose = FALSE)
  expect_equal(unname(attr(attr(out, "read_filter"), "blank_max")[["Taxon A"]]), 35)
  expect_equal(out$reads, 65)
})

test_that("a record without a sample id stops the read cleaning", {
  x <- data.frame(sample = c("s1", NA, ""), prey_name = "A", reads = c(10, 5, 3))
  expect_error(dv_filter_reads(x, "sample", "reads", verbose = FALSE),
               "missing or blank")
})

test_that("each bootstrap estimator reports its own number of valid resamples", {
  p <- paired_preps()
  cmp <- suppressWarnings(suppressMessages(
    dv_compare_methods(p$vis, p$dna, rank = "genus", ci = TRUE, n_boot = 100, seed = 3)))
  s <- attr(cmp, "summary")
  cols <- paste0("n_boot_valid_", c("share_a", "share_b", "schoener", "jaccard"))
  expect_true(all(cols %in% names(s)))
  expect_equal(s$n_boot_valid, min(unlist(s[cols])))
  expect_true(all(unlist(s[cols]) <= 100))
})
