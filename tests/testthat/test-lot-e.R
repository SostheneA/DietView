# Lot E: dv_consumption(). Values checked by hand on a tiny diet.

cons_tiny <- function() {
  # s1: Gadidae 6 g + unidentified 2 g; s2: Calanidae 4 g; s3 empty (below)
  d <- data.frame(st = c("s1", "s1", "s2"), predator = "cod",
                  family = c("Gadidae", NA, "Calanidae"), w = c(6, 2, 4),
                  temp = c(5, 5, 10), mass = c(400, 400, 200), hour = c(0, 0, 12),
                  stringsAsFactors = FALSE)
  d$kingdom <- "Animalia"; d$phylum <- "X"; d$class <- NA; d$order <- NA
  d$genus <- NA; d$species <- NA
  d$prey <- ifelse(is.na(d$family), "Unidentified", d$family)
  d
}
cons_prep <- function(d = cons_tiny(), empty = TRUE, ...) {
  if (empty) {
    e <- d[1, ]; e$st <- "s3"; e$prey <- "empty"; e$w <- NA; e$family <- NA
    e$temp <- 10; e$mass <- 300; e$hour <- 12
    d <- rbind(d, e)
  }
  dv_prepare(d, dv_spec(predator = "predator", stomach = "st", prey_name = "prey",
                        weight = "w", covariates = c("temp", "mass", "hour"), ...),
             taxonomy = "columns", gaps = "keep", verbose = FALSE,
             empty = if (empty) "empty")
}
m <- function(r, metric, prey = NA) {
  if (is.na(prey)) r$estimate[r$metric == metric & is.na(r$prey)]
  else r$estimate[r$metric == metric & r$prey %in% prey]
}

test_that("Eggers ration matches a hand calculation", {
  r <- dv_consumption(cons_prep(), evacuation = 0.1, rank = "family", predator_weight = "mass")
  expect_s3_class(r, "dv_result")
  # contents 8, 4, 0 g
  expect_equal(m(r, "mean_content"), 4)
  expect_equal(m(r, "pct_empty"), 100 / 3)
  expect_equal(m(r, "daily_ration"), 24 * 0.1 * 4)
  expect_equal(m(r, "relative_ration"), 100 * mean(24 * 0.1 * c(8 / 400, 4 / 200, 0)))
  # prey rations: shares of 12 g of content
  expect_equal(m(r, "prey_ration", "Gadidae"), 9.6 * 6 / 12)
  expect_equal(m(r, "prey_ration", "not identified at family"), 9.6 * 2 / 12)
  expect_equal(sum(r$estimate[r$metric == "prey_ration"]), m(r, "daily_ration"))
})

test_that("a rate function is evaluated stomach by stomach", {
  f <- function(s) 0.05 * exp(0.1 * s$temp)
  r <- dv_consumption(cons_prep(), evacuation = f, rank = "family")
  R <- 0.05 * exp(0.1 * c(5, 10, 10))
  expect_equal(m(r, "daily_ration"), mean(24 * R * c(8, 4, 0)))
  expect_equal(m(r, "evacuation_rate"), mean(R))
  expect_error(dv_consumption(cons_prep(), evacuation = function(s) c(1, 2), rank = "family"),
               "one rate per stomach")
  expect_error(dv_consumption(cons_prep(), evacuation = -1), "one rate")
})

test_that("Elliott-Persson matches the formula", {
  # four sampling times, one stomach each
  d <- data.frame(st = paste0("s", 1:4), predator = "cod", family = "Gadidae",
                  w = c(2, 4, 3, 1), temp = 5, mass = 100, hour = c(0, 6, 12, 18),
                  stringsAsFactors = FALSE)
  d$kingdom <- "Animalia"; d$phylum <- "X"; d$class <- NA; d$order <- NA
  d$genus <- NA; d$species <- NA; d$prey <- d$family
  p <- cons_prep(d, empty = FALSE)
  R <- 0.2; S <- c(2, 4, 3, 1); t <- 6
  ct <- function(s0, s1) (s1 - s0 * exp(-R * t)) * R * t / (1 - exp(-R * t))
  hand <- ct(2, 4) + ct(4, 3) + ct(3, 1) + ct(1, 2)
  r <- suppressWarnings(dv_consumption(p, evacuation = R, method = "elliott_persson",
                                       time = "hour", rank = "family"))
  expect_equal(m(r, "daily_ration"), hand)
  r2 <- suppressWarnings(dv_consumption(p, evacuation = R, method = "elliott_persson",
                                        time = "hour", rank = "family", cycle = FALSE))
  expect_equal(m(r2, "daily_ration"), (ct(2, 4) + ct(4, 3) + ct(3, 1)) * 24 / 18)
  expect_error(dv_consumption(p, evacuation = R, method = "elliott_persson"), "time")
})

test_that("missing empties, missing weights and pooled samples are handled", {
  expect_warning(dv_consumption(cons_prep(empty = FALSE), evacuation = 0.1), "No empty")
  d <- cons_tiny(); d$w[3] <- NA
  expect_warning(r <- dv_consumption(cons_prep(d), evacuation = 0.1, rank = "family"),
                 "missing prey weight")
  expect_equal(m(r, "mean_content"), 4)           # s1 (8) and s3 (0)
  d <- cons_tiny(); d$np <- c(2, 2, 1)
  p <- dv_prepare(d, dv_spec(predator = "predator", stomach = "st", prey_name = "prey",
                             weight = "w", n_pooled = "np"),
                  taxonomy = "columns", gaps = "keep", verbose = FALSE)
  r <- suppressWarnings(dv_consumption(p, evacuation = 0.1, rank = "family"))
  # s1 holds 2 stomachs with 4 g each, s2 one stomach with 4 g
  expect_equal(m(r, "mean_content"), 4)
  expect_equal(m(r, "n_individuals"), 3)
})

test_that("consumption needs masses and a rate", {
  d <- cons_tiny()
  p <- dv_prepare(d, dv_spec(predator = "predator", stomach = "st", prey_name = "prey"),
                  taxonomy = "columns", gaps = "keep", verbose = FALSE)
  expect_error(dv_consumption(p, evacuation = 0.1), "weight")
  expect_error(dv_consumption(cons_prep()), "evacuation")
})

test_that("consumption intervals are reproducible", {
  r1 <- dv_consumption(cons_prep(), evacuation = 0.1, ci = TRUE, n_boot = 30, seed = 3)
  r2 <- dv_consumption(cons_prep(), evacuation = 0.1, ci = TRUE, n_boot = 30, seed = 3)
  expect_identical(r1$lo, r2$lo)
  expect_true(all(r1$lo <= r1$estimate + 1e-12, na.rm = TRUE))
})
