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
  r <- dv_network_metrics(net_prep(), rank = "family")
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
  r <- dv_network_metrics(p, rank = "family")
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
