# Lot D: dv_network_metrics(), dv_prey_size(), dv_selectivity(), prey stage.
# Values checked by hand on a tiny diet.

net_tiny <- function() {
  # cod:   s1 Gadidae (10 g) + Calanidae (2 g); s2 Gadidae (8 g)
  # skate: s3 Calanidae (5 g) + Pandalidae (5 g)
  # dab:   s4 Pandalidae (3 g)
  d <- data.frame(
    st = c("s1", "s1", "s2", "s3", "s3", "s4"),
    predator = c("cod", "cod", "cod", "skate", "skate", "dab"),
    family = c("Gadidae", "Calanidae", "Gadidae", "Calanidae", "Pandalidae", "Pandalidae"),
    w = c(10, 2, 8, 5, 5, 3),
    plen = c(1, 0.5, 2, 0.4, 3, 2.5),
    pred_len = c(40, 40, 60, 50, 50, 20),
    stage = c("adult", "adult", "juvenile", NA, "adult", "adult"),
    stringsAsFactors = FALSE)
  d$kingdom <- "Animalia"; d$phylum <- "X"; d$class <- NA; d$order <- NA
  d$genus <- NA; d$species <- NA; d$prey <- d$family
  d
}
net_prep <- function(...) {
  dv_prepare(net_tiny(), dv_spec(predator = "predator", stomach = "st", prey_name = "prey",
                                 weight = "w", ...),
             taxonomy = "columns", gaps = "keep", verbose = FALSE)
}
est <- function(r, m) r$estimate[r$metric == m]

test_that("network metrics match a hand calculation", {
  r <- dv_network_metrics(net_prep(), rank = "family", weighting = "pooled")
  expect_s3_class(r, "dv_result")
  # 3 predators, 3 prey, links: cod-Gad, cod-Cal, skate-Cal, skate-Pan, dab-Pan
  expect_equal(est(r, "n_predators"), 3)
  expect_equal(est(r, "n_prey"), 3)
  expect_equal(est(r, "n_links"), 5)
  expect_equal(est(r, "connectance"), 5 / 9)
  expect_equal(est(r, "link_density"), 5 / 6)
  expect_equal(est(r, "generality"), 5 / 3)
  expect_equal(est(r, "vulnerability"), 5 / 3)
  # weighted generality: cod 20 g (18, 2), skate 10 g (5, 5), dab 3 g (3)
  eff <- function(v) { p <- v / sum(v); exp(-sum(p * log(p))) }
  gw <- (20 * eff(c(18, 2)) + 10 * eff(c(5, 5)) + 3 * 1) / 33
  expect_equal(est(r, "generality_w"), gw)
  # weighted vulnerability: Gad 18 (cod only), Cal 7 (2, 5), Pan 8 (5, 3)
  vw <- (18 * 1 + 7 * eff(c(2, 5)) + 8 * eff(c(5, 3))) / 33
  expect_equal(est(r, "vulnerability_w"), vw)
  nd <- attr(r, "nodes")
  expect_equal(nd$degree[nd$node == "cod"], 2L)
  expect_equal(nd$degree[nd$node == "Pandalidae"], 2L)
  expect_setequal(unique(nd$role), c("predator", "prey"))
})

test_that("diet weighting does not depend on the number of stomachs per predator", {
  eff <- function(v) { p <- v / sum(v); exp(-sum(p * log(p))) }
  r <- dv_network_metrics(net_prep(), rank = "family")       # weighting = "diet"
  # every predator weighs 1: cod (18, 2), skate (5, 5), dab (3)
  expect_equal(est(r, "generality_w"), mean(c(eff(c(18, 2)), eff(c(5, 5)), 1)))
  # prey weights = summed diet shares: Gad 0.9; Cal 0.1 + 0.5; Pan 0.5 + 1
  vw <- (0.9 * 1 + 0.6 * eff(c(0.1, 0.5)) + 1.5 * eff(c(0.5, 1))) / 3
  expect_equal(est(r, "vulnerability_w"), vw)
  # ten times more cod stomachs, same diet: unchanged with "diet", not with "pooled"
  d <- net_tiny(); cod <- d[d$predator == "cod", ]
  more <- do.call(rbind, lapply(1:10, function(i) transform(cod, st = paste0(st, "_", i))))
  p2 <- dv_prepare(rbind(d[d$predator != "cod", ], more),
                   dv_spec(predator = "predator", stomach = "st", prey_name = "prey", weight = "w"),
                   taxonomy = "columns", gaps = "keep", verbose = FALSE)
  r2 <- dv_network_metrics(p2, rank = "family")
  expect_equal(est(r2, "vulnerability_w"), est(r, "vulnerability_w"))
  rp <- dv_network_metrics(net_prep(), rank = "family", weighting = "pooled")
  rp2 <- dv_network_metrics(p2, rank = "family", weighting = "pooled")
  expect_false(isTRUE(all.equal(est(rp2, "vulnerability_w"), est(rp, "vulnerability_w"))))
})

test_that("min_fo drops weak links and by splits the networks", {
  # cod: Calanidae in 1 of 2 stomachs (50 %), Gadidae in 2 of 2
  r <- dv_network_metrics(net_prep(), rank = "family", min_fo = 60)
  expect_equal(est(r, "n_links"), 4)
  d <- net_tiny(); d$grp <- ifelse(d$predator == "cod", "A", "B")
  p <- dv_prepare(d, dv_spec(predator = "predator", stomach = "st", prey_name = "prey",
                             weight = "w", covariates = "grp"),
                  taxonomy = "columns", gaps = "keep", verbose = FALSE)
  r2 <- dv_network_metrics(p, rank = "family", by = "grp")
  expect_equal(r2$estimate[r2$grp == "A" & r2$metric == "n_links"], 2)
  expect_equal(r2$estimate[r2$grp == "B" & r2$metric == "n_links"], 3)
  expect_equal(r2$n_stomachs[r2$grp == "A"][1], 2L)
})

test_that("network intervals are given for the weighted metrics only", {
  r <- dv_network_metrics(net_prep(), rank = "family", ci = TRUE, n_boot = 30, seed = 1)
  expect_true(all(is.na(r$lo[r$metric == "n_links"])))
  expect_false(anyNA(r$lo[r$metric == "generality_w"]))
  r2 <- dv_network_metrics(net_prep(), rank = "family", ci = TRUE, n_boot = 30, seed = 1)
  expect_identical(r$lo, r2$lo)
})

test_that("prey size against predator size matches a hand calculation", {
  p <- net_prep(prey_size = "plen", covariates = "pred_len")
  r <- dv_prey_size(p, predator_size = "pred_len", min_measured = 1)
  cod <- r[r$predator == "cod", ]
  y <- c(1, 0.5, 2); x <- c(40, 40, 60)
  expect_equal(est(cod, "n_measured"), 3)
  expect_equal(est(cod, "prey_mean"), mean(y))
  expect_equal(est(cod, "prey_min"), 0.5)
  expect_equal(est(cod, "prey_max"), 2)
  expect_equal(est(cod, "prey_q50"), 1)
  expect_equal(est(cod, "prey_q25"), unname(stats::quantile(y, 0.25)))
  expect_equal(est(cod, "ratio_q50"), stats::median(y / x))
  expect_equal(est(cod, "spearman"), stats::cor(x, y, method = "spearman"))
  # descriptive only: no fitted slope
  expect_false(any(grepl("slope", r$metric)))
  expect_equal(nrow(attr(r, "points")), 6L)
  # min_measured drops the small groups
  expect_error(dv_prey_size(p, predator_size = "pred_len"), "min_measured")
  pl <- dv_prey_size(p, predator_size = "pred_len", min_measured = 1, plot = TRUE)
  expect_s3_class(attr(pl, "plot"), "plotly")
})

test_that("prey_size and prey_stage are checked in the spec", {
  expect_error(dv_spec(predator = "a", stomach = "b", prey_name = "c", prey_size = c("x", "y")),
               "one column")
  d <- net_tiny(); d$plen[1] <- -1
  expect_error(dv_prepare(d, dv_spec(predator = "predator", stomach = "st", prey_name = "prey",
                                     prey_size = "plen"),
                          taxonomy = "columns", gaps = "keep", verbose = FALSE), "<= 0")
  expect_error(dv_prepare(net_tiny(), dv_spec(predator = "predator", stomach = "st",
                                              prey_name = "prey", prey_stage = "nope"),
                          taxonomy = "columns", gaps = "keep", verbose = FALSE), "not in")
  expect_error(dv_prey_size(net_prep(), predator_size = "pred_len"), "prey_size")
})

test_that("composition splits prey by stage without changing the denominators", {
  p <- net_prep(prey_stage = "stage")
  r <- dv_composition(p, rank = "family", by_stage = TRUE)
  cod <- r[r$predator == "cod" & r$metric == "pct_fo", ]
  expect_setequal(cod$prey, c("Gadidae (adult)", "Gadidae (juvenile)", "Calanidae (adult)"))
  expect_equal(cod$estimate[cod$prey == "Gadidae (juvenile)"], 50)
  sk <- r[r$predator == "skate" & r$metric == "pct_weight", ]
  expect_equal(sk$estimate[sk$prey == "Calanidae (stage unknown)"], 50)
  expect_error(dv_composition(net_prep(), by_stage = TRUE), "prey_stage")
})

test_that("selectivity indices match a hand calculation", {
  # cod diet by weight: Gadidae 18, Calanidae 2 -> r = 0.9, 0.1
  av <- data.frame(family = c("Gadidae", "Calanidae", "Pandalidae"), available = c(2, 6, 2))
  r <- dv_selectivity(net_prep(), av, rank = "family")
  cod <- r[r$predator == "cod", ]
  g <- cod[cod$prey == "Gadidae", ]
  rr <- 0.9; pp <- 0.2
  expect_equal(g$estimate[g$metric == "ivlev"], (rr - pp) / (rr + pp))
  expect_equal(g$estimate[g$metric == "jacobs"], (rr - pp) / (rr + pp - 2 * rr * pp))
  expect_equal(g$estimate[g$metric == "strauss"], rr - pp)
  fr <- c(Gadidae = 0.9 / 0.2, Calanidae = 0.1 / 0.6, Pandalidae = 0)
  expect_equal(g$estimate[g$metric == "chesson"], unname(fr["Gadidae"] / sum(fr)))
  # a prey absent from the diet gets r = 0 and Ivlev -1
  pa <- cod[cod$prey == "Pandalidae" & cod$metric == "ivlev", ]
  expect_equal(pa$r, 0); expect_equal(pa$estimate, -1)
  expect_equal(unique(cod$diet_matched), 100)
})

test_that("selectivity reports the diet left out of the availability table", {
  av <- data.frame(family = c("Gadidae", "Pandalidae"), available = c(1, 1))
  expect_warning(r <- dv_selectivity(net_prep(), av, rank = "family"), "less than 80%")
  expect_equal(unique(r$diet_matched[r$predator == "cod"]), 90)
  expect_equal(unique(r$diet_matched[r$predator == "skate"]), 50)
  expect_error(dv_selectivity(net_prep(), data.frame(x = 1), rank = "family"), "available")
  expect_error(dv_selectivity(net_prep(), av, rank = "family", currency = "fo"), "%FO")
})

test_that("diversity gives richness no bootstrap interval", {
  r <- dv_diversity(net_prep(), rank = "family", ci = TRUE, n_boot = 20, seed = 1)
  expect_true(all(is.na(r$lo[r$metric == "richness"])))
  expect_false(all(is.na(r$lo[r$metric == "shannon"])))
})

test_that("network metrics agree with bipartite", {
  skip_if_not_installed("bipartite")
  phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
  d <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]
  p <- dv_prepare(d, dv_spec(predator = "predator_common", stomach = "stomach_id",
                             prey_id = "prey_aphia_id", prey_name = "prey_name",
                             weight = "prey_weight_g"),
                  taxonomy = "table", lineage = sgsl_lineage, verbose = FALSE)
  r <- dv_network_metrics(p, rank = "family", weighting = "pooled")
  lab <- .dv_taxon_label(p$data, p$ranks, "family")
  ok <- !is.na(lab)
  web <- tapply(p$data$prey_weight_g[ok], list(lab[ok], p$data$predator_common[ok]), sum)
  web[is.na(web)] <- 0
  nl <- bipartite::networklevel(web, index = c("connectance", "links per species", "generality"))
  e <- function(m) r$estimate[r$metric == m]
  expect_equal(e("connectance"), unname(nl["connectance"]), tolerance = 1e-8)
  expect_equal(e("link_density"), unname(nl["links per species"]), tolerance = 1e-8)
  expect_equal(e("generality_w"), unname(nl["generality.HL"]), tolerance = 1e-8)
  expect_equal(e("vulnerability_w"), unname(nl["vulnerability.LL"]), tolerance = 1e-8)
})

test_that("a prey with links but no weight does not make weighted vulnerability NA", {
  d <- net_tiny(); d <- rbind(d, d[6, ]); d$st[7] <- "s5"; d$family[7] <- "Mysidae"
  d$prey[7] <- "Mysidae"; d$w[7] <- NA
  p <- dv_prepare(d, dv_spec(predator = "predator", stomach = "st", prey_name = "prey", weight = "w"),
                  taxonomy = "columns", gaps = "keep", verbose = FALSE)
  r <- dv_network_metrics(p, rank = "family")
  expect_false(is.na(r$estimate[r$metric == "vulnerability_w"]))
  expect_equal(r$estimate[r$metric == "n_prey"], 4)
})

test_that("selectivity is NA, not -1, when the diet holds none of the available prey", {
  # skate ate Calanidae and Pandalidae only; the table holds Gadidae and Mysidae
  av <- data.frame(family = c("Gadidae", "Mysidae"), available = c(1, 1))
  expect_warning(r <- dv_selectivity(net_prep(), av, rank = "family"), "ate none")
  sk <- r[r$predator == "skate", ]
  expect_true(all(is.na(sk$estimate)))
  expect_equal(unique(sk$diet_matched), 0)
  # cod ate Gadidae: defined
  expect_false(anyNA(r$estimate[r$predator == "cod" & r$metric == "ivlev"]))
  # nothing matches anywhere: an error
  av0 <- data.frame(family = "Mysidae", available = 1)
  expect_error(suppressWarnings(dv_selectivity(net_prep(), av0, rank = "family")), "No prey")
})

test_that("selectivity separates zero, unknown and infinite availability", {
  av <- data.frame(family = c("Gadidae", "Calanidae", "Pandalidae"), available = c(2, 0, NA))
  expect_message(w <- capture_warnings(r <- dv_selectivity(net_prep(), av, rank = "family")),
                 "unknown")
  expect_true(any(grepl("recorded as unavailable", w)))
  cod <- r[r$predator == "cod", ]
  expect_false("Pandalidae" %in% cod$prey)                       # unknown: left out
  expect_equal(cod$p[cod$prey == "Calanidae" & cod$metric == "ivlev"], 0)
  expect_equal(cod$estimate[cod$prey == "Calanidae" & cod$metric == "ivlev"], 1)
  expect_true(all(is.na(cod$estimate[cod$metric == "chesson"])))  # eaten but "absent"
  expect_error(dv_selectivity(net_prep(), data.frame(family = "Gadidae", available = Inf),
                              rank = "family"), "infinite")
  # a group with no availability row is reported
  d <- net_tiny(); d$area <- ifelse(d$predator == "cod", "N", "S")
  p <- dv_prepare(d, dv_spec(predator = "predator", stomach = "st", prey_name = "prey",
                             weight = "w", covariates = "area"),
                  taxonomy = "columns", gaps = "keep", verbose = FALSE)
  avn <- data.frame(area = "N", family = c("Gadidae", "Calanidae"), available = c(1, 1))
  expect_warning(dv_selectivity(p, avn, rank = "family", by = "area"), "no row in `availability`")
})

test_that("prey size reports the coverage of measurements and drops infinite sizes", {
  d <- net_tiny(); d$plen[2] <- NA; d$plen[3] <- Inf
  p <- dv_prepare(d, dv_spec(predator = "predator", stomach = "st", prey_name = "prey",
                             weight = "w", prey_size = "plen", covariates = "pred_len"),
                  taxonomy = "columns", gaps = "keep", verbose = FALSE)
  expect_warning(r <- dv_prey_size(p, predator_size = "pred_len", min_measured = 1), "infinite")
  cod <- r[r$predator == "cod", ]
  expect_equal(est(cod, "n_measured"), 1)
  expect_equal(est(cod, "pct_measured"), 100 / 3)
})

test_that("molecular shares are not called weight and drop the mass indices", {
  d <- net_tiny(); d$n <- c(2, 1, 3, 1, 2, 1)
  p <- dv_prepare(d, dv_spec(predator = "predator", stomach = "st", prey_name = "prey",
                             weight = "w", count = "n", weight_type = "reads"),
                  taxonomy = "columns", gaps = "keep", verbose = FALSE)
  r <- dv_composition(p, rank = "family")
  expect_true("pct_reads" %in% r$metric)
  expect_false(any(c("pct_weight", "iri", "pct_iri", "pct_psiri") %in% r$metric))
  expect_match(attr(dv_diversity(p, rank = "family"), "currency"), "reads")
  pr <- dv_prepare(d, dv_spec(predator = "predator", stomach = "st", prey_name = "prey",
                              weight = "w", weight_type = "rra"),
                   taxonomy = "columns", gaps = "keep", verbose = FALSE)
  expect_true("pct_rra" %in% dv_composition(pr, rank = "family")$metric)
  av <- data.frame(family = c("Gadidae", "Calanidae", "Pandalidae"), available = 1)
  expect_warning(dv_selectivity(p, av, rank = "family"), "not prey mass")
  # mass data keep the classical indices
  pm <- dv_prepare(d, dv_spec(predator = "predator", stomach = "st", prey_name = "prey",
                              weight = "w", count = "n"),
                   taxonomy = "columns", gaps = "keep", verbose = FALSE)
  expect_true(all(c("pct_weight", "iri", "pct_psiri") %in%
                    dv_composition(pm, rank = "family")$metric))
})

test_that("volume is reported as %V and keeps the volumetric IRI", {
  d <- net_tiny(); d$n <- c(2, 1, 3, 1, 2, 1)
  p <- dv_prepare(d, dv_spec(predator = "predator", stomach = "st", prey_name = "prey",
                             weight = "w", count = "n", weight_type = "volume"),
                  taxonomy = "columns", gaps = "keep", verbose = FALSE)
  r <- dv_composition(p, rank = "family")
  expect_true(all(c("pct_volume", "iri", "pct_iri", "pct_psiri", "pct_fo") %in% r$metric))
  expect_false("pct_weight" %in% r$metric)
  # same numbers as mass, other name
  pm <- dv_prepare(d, dv_spec(predator = "predator", stomach = "st", prey_name = "prey",
                              weight = "w", count = "n"),
                   taxonomy = "columns", gaps = "keep", verbose = FALSE)
  rm <- dv_composition(pm, rank = "family")
  expect_equal(r$estimate[r$metric == "pct_volume"], rm$estimate[rm$metric == "pct_weight"])
  expect_equal(attr(dv_diversity(p, rank = "family"), "currency"), "volume")
  expect_match(attr(dv_build_tree(d, ranks = "family", weight_col = "w", weight_type = "volume"),
                    "weight_type"), "volume")
  av <- data.frame(family = c("Gadidae", "Calanidae", "Pandalidae"), available = 1)
  expect_no_warning(dv_selectivity(p, av, rank = "family"))
})

est_prep <- function() {
  # mixing-model output: 4 seals x 3 sources, every contribution > 0
  d <- expand.grid(seal = paste0("s", 1:4), source = c("Clupeidae", "Gadidae", "Pandalidae"),
                   stringsAsFactors = FALSE)
  d$p <- c(0.6, 0.5, 0.2, 0.1, 0.3, 0.3, 0.3, 0.2, 0.1, 0.2, 0.5, 0.7)
  d$group <- ifelse(d$seal %in% c("s1", "s2"), "grey", "harbour")
  d$family <- d$source
  d$kingdom <- "Animalia"; d$phylum <- "X"; d$class <- NA; d$order <- NA
  d$genus <- NA; d$species <- NA
  dv_prepare(d, dv_spec(predator = "group", stomach = "seal", prey_name = "source",
                        weight = "p", weight_type = "estimated"),
             taxonomy = "columns", gaps = "keep", verbose = FALSE)
}

test_that("estimated contributions keep shares and refuse presence-based results", {
  p <- est_prep()
  r <- dv_composition(p, rank = "family")
  expect_setequal(unique(r$metric), "pct_estimated")
  g <- r[r$group == "grey", ]
  # pooled share of the summed contributions = mean over the two seals
  expect_equal(g$estimate[g$prey == "Clupeidae"], 100 * (0.6 + 0.5) / 2)
  expect_match(dv_provenance(r)$method, "not observed")
  dvr <- dv_diversity(p, rank = "family")
  expect_false("richness" %in% dvr$metric)
  expect_true("hill_1" %in% dvr$metric)
  expect_error(dv_accumulation(p, rank = "family"), "observed in guts")
  expect_error(dv_overlap(p, rank = "family", index = "jaccard"), "observed in guts")
  expect_error(dv_overlap(p, rank = "family", currency = "records"), "presence")
  ov <- dv_overlap(p, rank = "family", index = "morisita_horn", format = "long")
  expect_true(ov$estimate > 0 && ov$estimate < 1)
  net <- dv_network_metrics(p, rank = "family")
  expect_setequal(net$metric, c("n_predators", "n_prey", "generality_w", "vulnerability_w"))
  d <- p$data; d$period <- ifelse(d$seal %in% c("s1", "s3"), "A", "B")
  p2 <- dv_prepare(d, dv_spec(predator = "group", stomach = "seal", prey_name = "source",
                              weight = "p", weight_type = "estimated", covariates = "period"),
                   taxonomy = "columns", gaps = "keep", verbose = FALSE)
  expect_error(dv_turnover(p2, by = "period", rank = "family"), "observed in guts")
})

test_that("estimated contributions are checked as proportions", {
  d <- est_prep()$data; d$p[1] <- 60
  expect_error(dv_prepare(d, dv_spec(predator = "group", stomach = "seal", prey_name = "source",
                                     weight = "p", weight_type = "estimated"),
                          taxonomy = "columns", gaps = "keep", verbose = FALSE),
               "expects proportions")
  expect_error(dv_spec(predator = "a", stomach = "b", prey_name = "c",
                       weight_type = "estimated"), "estimated contributions")
})

test_that("QFASA diet estimates enter through dv_wide_to_long() as estimated contributions", {
  skip_if_not_installed("QFASA")
  e <- new.env()
  utils::data("bal.diet.data", package = "QFASA", envir = e)
  w <- e$bal.diet.data
  w$diet_id <- paste(w$Seal.ID, w$Year, sep = "_")
  prey <- setdiff(names(w), c("Seal.ID", "Year", "diet_id"))
  long <- dv_wide_to_long(w[c("diet_id", "Year", prey)], taxa_in = "columns",
                          id_cols = c("diet_id", "Year"), sample = "diet_id", value = "p",
                          taxon = "prey_name")
  expect_equal(nrow(long), nrow(w) * length(prey))          # every source > 0
  long$predator <- "seal"; long$year <- paste0("Y", long$Year)
  # the sources of a mixing model are prey groups chosen by the analyst (here
  # common names, squid among fish), not taxa: one rank, "source"
  long$source <- long$prey_name
  p <- dv_prepare(long, dv_spec(predator = "predator", stomach = "diet_id", prey_name = "prey_name",
                                weight = "p", weight_type = "estimated", covariates = "year",
                                ranks = "source"),
                  taxonomy = "columns", gaps = "keep", verbose = FALSE)
  r <- dv_composition(p, rank = "source", by = "year")
  expect_setequal(unique(r$metric), "pct_estimated")
  # pooled share = mean contribution over the seals of a year (each diet sums to 1)
  y1 <- w[w$Year == 1, prey]
  expect_equal(r$estimate[r$year == "Y1" & r$prey == "capelin"], 100 * mean(y1$capelin),
               tolerance = 1e-8)
  expect_error(dv_accumulation(p, rank = "source"), "observed in guts")
  ov <- dv_overlap(p, rank = "source", group = "year", index = "morisita_horn", format = "long")
  expect_true(ov$estimate > 0 && ov$estimate < 1)
})

test_that("real volumetric diets (Magalhaes et al. 2015, via dietr) give %V", {
  skip_if_not_installed("dietr")
  e <- new.env()
  utils::data("Herichthys", package = "dietr", envir = e)
  hh <- e$Herichthys
  h <- hh[hh$total %in% "100", c("individual", "lake", "year",
                                grep("^X\\.[A-Za-z]", names(hh), value = TRUE))]
  names(h) <- sub("^X\\.", "", names(h))
  long <- dv_wide_to_long(h, taxa_in = "columns", id_cols = c("individual", "lake", "year"),
                          sample = "individual", value = "vol", taxon = "category")
  long$vol <- as.numeric(long$vol)
  long$kingdom <- "Food"
  long$group <- ifelse(long$category %in% c("Digested", "Other"), NA, long$category)
  long$predator <- "Herichthys minckleyi"
  p <- dv_prepare(long, dv_spec(predator = "predator", stomach = "individual",
                                prey_name = "category", weight = "vol", weight_type = "volume",
                                covariates = "year", ranks = c("kingdom", "group")),
                  taxonomy = "columns", gaps = "keep", verbose = FALSE)
  r <- dv_composition(p, rank = "group", by = "year")
  expect_false("pct_weight" %in% r$metric)
  y <- long[long$year == 11 & !is.na(long$group), ]
  hand <- 100 * tapply(y$vol, y$group, sum) / sum(y$vol)
  got <- r[r$year == "11" & r$metric == "pct_volume", ]
  expect_equal(got$estimate[match(names(hand), got$prey)], unname(c(hand)), tolerance = 1e-10)
  expect_true("pct_fo" %in% r$metric)       # IRI needs counts, absent here
})

test_that("a grouping column with no value at all gives a clear error", {
  d <- net_tiny(); d$area <- NA
  p <- dv_prepare(d, dv_spec(predator = "predator", stomach = "st", prey_name = "prey",
                             weight = "w", covariates = "area"),
                  taxonomy = "columns", gaps = "keep", verbose = FALSE)
  expect_error(dv_composition(p, rank = "family", by = "area"), "No record has a value")
  expect_error(dv_network_metrics(p, rank = "family", by = "area"), "No record has a value")
})
