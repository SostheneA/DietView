# Lot C: dv_turnover() and dv_rank_sensitivity().

net_prep <- function() {
  # period A: cod eats x and y, hake eats x
  # period B: cod eats x and z, hake eats y
  d <- data.frame(
    st = c("a1", "a1", "a2", "a3", "b1", "b2", "b3"),
    predator = c("cod", "cod", "cod", "hake", "cod", "cod", "hake"),
    period = c("A", "A", "A", "A", "B", "B", "B"),
    family = c("Xidae", "Yidae", "Xidae", "Xidae", "Xidae", "Zidae", "Yidae"),
    stringsAsFactors = FALSE)
  d$kingdom <- "Animalia"; d$phylum <- "Arthropoda"; d$class <- NA; d$order <- NA
  d$genus <- NA; d$species <- NA; d$prey <- d$family
  dv_prepare(d, dv_spec(predator = "predator", stomach = "st", prey_name = "prey",
                        covariates = "period"),
             taxonomy = "columns", gaps = "keep", verbose = FALSE)
}
v <- function(r, m) r$estimate[r$metric == m]

test_that("the decomposition matches a hand calculation, both partitions", {
  r <- dv_turnover(net_prep(), by = "period", rank = "family")
  expect_s3_class(r, "dv_result")
  expect_equal(v(r, "beta_wn"), 4 / 6)            # 1 shared, 2 lost, 2 gained
  expect_equal(v(r, "beta_s"), 1 / 9)             # Zidae is new
  # common denominator (Fruend 2021): 3 of the 4 unique links are among
  # shared species (cod-Y, hake-X lost; hake-Y gained), 1 is turnover (cod-Z)
  expect_equal(v(r, "beta_os"), 3 / 6)
  expect_equal(v(r, "beta_st"), 1 / 6)
  rp <- dv_turnover(net_prep(), by = "period", rank = "family", partition = "poisot")
  expect_equal(v(rp, "beta_os"), 3 / 5)           # Sorensen of the shared sub-networks
  expect_equal(v(rp, "beta_st"), 4 / 6 - 3 / 5)
  expect_equal(v(r, "links_shared"), 1); expect_equal(v(r, "links_lost"), 2)
  expect_equal(v(r, "links_gained"), 2); expect_equal(v(r, "links_rewired"), 3)
  L <- attr(r, "links")
  f <- function(p, q) L$fate[L$predator == p & L$prey == q]
  expect_equal(f("cod", "Xidae"), "shared")
  expect_equal(f("cod", "Yidae"), "lost: rewiring")
  expect_equal(f("cod", "Zidae"), "gained: species turnover")
  expect_equal(f("hake", "Yidae"), "gained: rewiring")
  expect_equal(L$fo_a[L$predator == "cod" & L$prey == "Xidae"], 100)
  expect_equal(L$fo_a[L$predator == "cod" & L$prey == "Yidae"], 50)
})

test_that("min_fo removes rare links and identical networks have zero turnover", {
  r <- dv_turnover(net_prep(), by = "period", rank = "family", min_fo = 60)
  expect_equal(v(r, "n_links_a"), 2)              # cod-Yidae (50%) dropped
  p <- net_prep(); p2 <- p
  p2$data <- rbind(p$data[p$data$period == "A", ],
                   transform(p$data[p$data$period == "A", ], period = "B",
                             st = paste0(st, "b")))
  r2 <- dv_turnover(p2, by = "period", rank = "family")
  expect_equal(v(r2, "beta_wn"), 0); expect_equal(v(r2, "beta_os"), 0)
})

test_that("turnover on the sGSL periods, with intervals and pair options", {
  phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
  dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]
  dat <- dat[dat$predator_common %in% c("Atlantic cod", "American plaice", "White hake"), ]
  p <- dv_prepare(dat, dv_spec(predator = "predator_common", stomach = "stomach_id",
                               prey_id = "prey_aphia_id", prey_name = "prey_name",
                               covariates = "period"),
                  taxonomy = "table", lineage = sgsl_lineage, verbose = FALSE)
  expect_warning(r <- dv_turnover(p, by = "period", rank = "family", ci = TRUE, n_boot = 40,
                                  seed = 1), "no bootstrap interval")
  bw <- r[r$metric == "beta_wn", ]
  expect_true(bw$estimate > 0 && bw$estimate < 1)
  expect_null(r$lo)
  expect_equal(v(r, "beta_wn"), v(r, "beta_st") + v(r, "beta_os"))
  expect_error(dv_turnover(p, by = c("period", "predator_common")), "one column")
  p1 <- p; p1$data <- p1$data[p1$data$period == p1$data$period[1], ]
  expect_error(dv_turnover(p1, by = "period"), "fewer than two levels")
})

tiny_turn <- function(links) {
  # links: data.frame(period, predator, prey); one stomach per link
  d <- data.frame(st = paste0("s", seq_len(nrow(links))), links, stringsAsFactors = FALSE)
  d$family <- d$prey
  d$kingdom <- "Animalia"; d$phylum <- "Chordata"; d$class <- NA; d$order <- NA
  d$genus <- NA; d$species <- NA
  dv_prepare(d, dv_spec(predator = "predator", stomach = "st", prey_name = "prey",
                        covariates = "period"),
             taxonomy = "columns", gaps = "keep", verbose = FALSE)
}

test_that("disjoint networks, empty networks and predator/prey name clashes", {
  # disjoint: nothing shared
  p <- tiny_turn(data.frame(period = c("A", "B"), predator = c("cod", "hake"),
                            prey = c("Xidae", "Yidae")))
  r <- dv_turnover(p, by = "period", rank = "family")
  expect_equal(v(r, "beta_wn"), 1); expect_equal(v(r, "beta_s"), 1)
  expect_equal(v(r, "beta_os"), 0); expect_equal(v(r, "beta_st"), 1)
  # no link left after min_fo in either network: undefined, not 0
  p2 <- tiny_turn(data.frame(period = c("A", "A", "B", "B"), predator = "cod",
                             prey = c("Xidae", "Yidae", "Xidae", "Yidae")))
  p2$data$st <- c("s1", "s2", "s3", "s4")
  r2 <- dv_turnover(p2, by = "period", rank = "family", min_fo = 60)
  expect_true(is.na(v(r2, "beta_wn")))
  # "Gadidae" is a predator in A and a prey in B: not a shared species
  p3 <- tiny_turn(data.frame(period = c("A", "B"), predator = c("Gadidae", "seal"),
                             prey = c("Xidae", "Gadidae")))
  r3 <- dv_turnover(p3, by = "period", rank = "family")
  expect_equal(v(r3, "beta_s"), 1)
  expect_equal(v(r3, "beta_os"), 0)
})

test_that("turnover agrees with bipartite::betalinkr()", {
  skip_if_not_installed("bipartite")
  phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
  dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]
  p <- dv_prepare(dat, dv_spec(predator = "predator_common", stomach = "stomach_id",
                               prey_id = "prey_aphia_id", prey_name = "prey_name",
                               covariates = "period"),
                  taxonomy = "table", lineage = sgsl_lineage, verbose = FALSE)
  r <- dv_turnover(p, by = "period", rank = "family")
  L <- attr(r, "links")
  la <- L[!is.na(L$fo_a), ]; lb <- L[!is.na(L$fo_b), ]
  prey <- sort(unique(L$prey)); pred <- sort(unique(L$predator_common))
  web <- function(l) {
    m <- matrix(0, length(prey), length(pred), dimnames = list(prey, pred))
    m[cbind(l$prey, l$predator_common)] <- 1; m
  }
  arr <- bipartite::webs2array(list(A = web(la), B = web(lb)))
  for (part in c("commondenom", "poisot")) {
    bl <- bipartite::betalinkr(arr, partitioning = part, binary = TRUE)
    rr <- if (part == "poisot") dv_turnover(p, by = "period", rank = "family", partition = "poisot") else r
    expect_equal(v(rr, "beta_s"), unname(bl["S"]), tolerance = 1e-10)
    expect_equal(v(rr, "beta_wn"), unname(bl["WN"]), tolerance = 1e-10)
    expect_equal(v(rr, "beta_os"), unname(bl["OS"]), tolerance = 1e-10)
    expect_equal(v(rr, "beta_st"), unname(bl["ST"]), tolerance = 1e-10)
  }
})

test_that("dv_rank_sensitivity stacks a metric across ranks", {
  phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id, sgsl_lineage$prey_aphia_id)]
  dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" & !phylum %in% "Nematoda", ]
  dat <- dat[dat$predator_common %in% c("Atlantic cod", "White hake"), ]
  p <- dv_prepare(dat, dv_spec(predator = "predator_common", stomach = "stomach_id",
                               prey_id = "prey_aphia_id", prey_name = "prey_name",
                               weight = "prey_weight_g", covariates = "period"),
                  taxonomy = "table", lineage = sgsl_lineage, verbose = FALSE)
  rs <- dv_rank_sensitivity(p, dv_diversity, ranks = c("class", "order", "family"))
  expect_s3_class(rs, "dv_result")
  expect_equal(unique(rs$rank), c("class", "order", "family"))
  # coverage cannot rise as the rank gets finer
  cv <- tapply(rs$coverage[rs$predator_common == "Atlantic cod"],
               rs$rank[rs$predator_common == "Atlantic cod"], `[`, 1)
  expect_true(cv[["class"]] >= cv[["order"]] && cv[["order"]] >= cv[["family"]])
  ov <- dv_rank_sensitivity(p, dv_overlap, ranks = c("class", "family"), format = "long")
  expect_equal(nrow(ov), 2L)
  expect_error(dv_rank_sensitivity(p, dv_overlap, ranks = "class"), "format = \"long\"")
  expect_error(dv_rank_sensitivity(p, dv_diversity, ranks = "tribe"), "None of")
})
