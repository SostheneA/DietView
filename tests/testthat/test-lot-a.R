# Lot A: the result contract, the bootstrap engine, non-food exclusion and
# pooled stomachs.

diet_a <- function() {
  d <- data.frame(
    st   = c("a", "a", "b", "c", "c", "d", "e", "e", "f"),
    prey = c("Gadus morhua", "Stones", "Gadus morhua", "Calanus finmarchicus",
             "Hirudinella", "Stones", "Calanus finmarchicus", "Gadus morhua", "Bait"),
    w    = c(10, 5, 20, 1, 0.1, 3, 2, 15, 8),
    area = c("N", "N", "N", "S", "S", "S", "N", "N", "S"),
    pool = c(1, 1, 2, 1, 1, 3, 1, 1, 1),
    stringsAsFactors = FALSE)
  d$predator <- "cod"
  d$kingdom <- "Animalia"
  d$phylum <- c("Chordata", NA, "Chordata", "Arthropoda", "Platyhelminthes", NA,
                "Arthropoda", "Chordata", NA)
  d$class <- c("Teleostei", NA, "Teleostei", "Copepoda", "Trematoda", NA,
               "Copepoda", "Teleostei", NA)
  d$order <- NA; d$family <- NA; d$genus <- NA; d$species <- NA
  d$kingdom[is.na(d$phylum)] <- NA
  d
}

test_that("exclude removes non-food by name or by taxon, and counts what it removed", {
  d <- diet_a()
  sp <- dv_spec(predator = "predator", stomach = "st", prey_name = "prey", weight = "w",
                covariates = "area")
  p <- dv_prepare(d, sp, taxonomy = "columns", exclude = c("stones", "Bait", "Trematoda"),
                  verbose = FALSE)
  expect_false(any(tolower(p$data$prey) %in% c("stones", "bait", "hirudinella")))
  expect_equal(sum(p$excluded$n_records), 4L)
  expect_setequal(p$excluded$matched, c("stones", "bait", "trematoda"))
  # d held only stones, f only bait: both counted as empty, with the reason
  expect_setequal(p$empty$st, c("d", "f"))
  expect_true(all(p$empty$reason == "only excluded items"))
  s <- dv_summary(p)
  expect_equal(s$n_stomachs, 4L); expect_equal(s$n_empty, 2L)
  expect_output(print(p), "not food")
  expect_warning(dv_prepare(d, sp, taxonomy = "columns", exclude = c("stones", "plastic"),
                            verbose = FALSE), "matched nothing for: 'plastic'")
  expect_error(dv_prepare(d, sp, taxonomy = "columns", exclude = 3, verbose = FALSE),
               "character")
})

test_that("exclude and empty work together", {
  d <- diet_a(); d$prey[d$st == "b"] <- "Empty"
  d[d$st == "b", c("kingdom", "phylum", "class")] <- NA
  sp <- dv_spec(predator = "predator", stomach = "st", prey_name = "prey", covariates = "area")
  p <- dv_prepare(d, sp, taxonomy = "columns", empty = "Empty", exclude = "stones",
                  verbose = FALSE)
  expect_equal(p$empty$reason[p$empty$st == "b"], "empty")
  expect_equal(p$empty$reason[p$empty$st == "d"], "only excluded items")
})

test_that("exclusion comes before RRA", {
  x <- data.frame(s = c("a", "a", "a"), prey = c("Gadus morhua", "Homo sapiens", "Calanus"),
                  reads = c(30, 900, 70), predator = "cod")
  x$kingdom <- "Animalia"; x$phylum <- c("Chordata", "Chordata", "Arthropoda")
  x$class <- NA; x$order <- NA; x$family <- NA; x$genus <- NA; x$species <- NA
  sp <- dv_spec(predator = "predator", stomach = "s", prey_name = "prey", weight = "reads",
                weight_type = "rra")
  p <- dv_prepare(x, sp, taxonomy = "columns", exclude = "Homo sapiens", verbose = FALSE)
  expect_equal(sum(p$data[[p$spec$weight]]), 1)
  expect_equal(p$data[[p$spec$weight]][p$data$prey == "Gadus morhua"], 0.3)
})

test_that("pooled samples are validated and reported", {
  d <- diet_a()
  sp <- dv_spec(predator = "predator", stomach = "st", prey_name = "prey", n_pooled = "pool")
  p <- dv_prepare(d, sp, taxonomy = "columns", verbose = FALSE)
  s <- dv_summary(p)
  expect_equal(s$n_stomachs, 6L)
  expect_equal(s$n_individuals, 1L + 2L + 1L + 3L + 1L + 1L)
  expect_output(print(p), "pool several stomachs")
  bad <- d; bad$pool[2] <- 2               # changes within stomach a
  expect_warning(pb <- dv_prepare(bad, sp, taxonomy = "columns", verbose = FALSE),
                 "largest value")
  expect_equal(dv_summary(pb)$n_individuals, 2L + 2L + 1L + 3L + 1L + 1L)
  bad <- d; bad$pool[1:2] <- 1.5
  expect_error(dv_prepare(bad, sp, taxonomy = "columns", verbose = FALSE), "whole numbers")
  expect_error(dv_prepare(d, dv_spec(predator = "predator", stomach = "st", prey_name = "prey",
                                     n_pooled = "nope"), taxonomy = "columns", verbose = FALSE),
               "not in `data`")
})

test_that("a dv_result keeps its provenance when printed and subset", {
  r <- DietView:::.dv_result(data.frame(predator = c("a", "b"), metric = "m",
                                        estimate = c(1, 2)),
                             method = "Test metric", reference = "Doe 2020",
                             rank = "family", currency = "weight", seed = 1)
  expect_s3_class(r, "dv_result"); expect_s3_class(r, "data.frame")
  expect_output(print(r), "Test metric")
  expect_output(print(r), "rank: family")
  r2 <- r[r$estimate > 1, ]
  expect_s3_class(r2, "dv_result")
  expect_identical(dv_provenance(r2)$reference, "Doe 2020")
  expect_equal(nrow(r2), 1L)
  expect_identical(class(r[["estimate"]]), "numeric")
})

test_that("the bootstrap engine resamples units within groups", {
  d <- data.frame(st = rep(paste0("s", 1:40), each = 2), g = rep(c("A", "B"), each = 40),
                  x = c(rep(1, 40), rep(c(0, 0, 2, 2), 10)))
  stat <- function(d) {
    m <- tapply(d$x, d$g, mean)
    data.frame(g = names(m), metric = "mean", estimate = as.numeric(m))
  }
  b <- DietView:::.dv_boot(d, stat, stomach = "st", groups = "g", n_boot = 200, seed = 42)
  expect_equal(b$estimate, c(1, 1))
  # group A is constant: no spread; group B varies
  expect_equal(b$lo[b$g == "A"], 1); expect_equal(b$hi[b$g == "A"], 1)
  expect_lt(b$lo[b$g == "B"], 1); expect_gt(b$hi[b$g == "B"], 1)
  expect_equal(b$n_boot_ok, c(200, 200))
  # same seed, same interval; the user's random stream is left as it was
  set.seed(7); before <- runif(1); set.seed(7)
  b2 <- DietView:::.dv_boot(d, stat, stomach = "st", groups = "g", n_boot = 200, seed = 42)
  expect_identical(runif(1), before)
  expect_identical(b, b2)
})

test_that("a stomach drawn twice counts twice", {
  d <- data.frame(st = c("s1", "s2"), g = "A", x = c(1, 0))
  stat <- function(d) data.frame(g = "A", metric = "n", estimate = length(unique(d$st)))
  b <- DietView:::.dv_boot(d, stat, stomach = "st", groups = "g", n_boot = 50, seed = 1)
  expect_equal(b$lo, 2); expect_equal(b$hi, 2)       # always 2 distinct draws
})

test_that("the cluster bootstrap resamples whole sets", {
  d <- data.frame(st = paste0("s", 1:6), set = rep(c("k1", "k2", "k3"), each = 2),
                  g = "A", x = c(1, 1, 0, 0, 5, 5))
  stat <- function(d) data.frame(g = "A", metric = "sets",
                                 estimate = length(unique(d$set)))
  b <- DietView:::.dv_boot(d, stat, stomach = "st", groups = "g", n_boot = 50, seed = 3,
                           boot_unit = "set")
  expect_equal(b$hi, 3)
  bad <- d; bad$g[2] <- "B"
  expect_error(DietView:::.dv_boot(bad, stat, stomach = "st", groups = "g", n_boot = 20,
                                   boot_unit = "set"), "more than one group")
  expect_error(DietView:::.dv_boot(d, stat, stomach = "st", n_boot = 5), "n_boot")
})
