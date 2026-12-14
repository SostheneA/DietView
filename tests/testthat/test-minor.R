# Smaller edge cases, and WoRMS cache management.

test_that("predators whose names reduce to the same id get distinct dashboard tabs", {
  df <- data.frame(pred = c("A-b", "A b"), stom = c("s1", "s2"),
                   name = "x", phylum = c("P1", "P2"))
  spec <- dv_spec(predator = "pred", stomach = "stom", prey_name = "name",
                  ranks = "phylum")
  # a record without a predator belongs to no diet: refused at preparation
  expect_error(dv_prepare(rbind(df, data.frame(pred = NA, stom = "s3", name = "x",
                                               phylum = "P1")),
                          spec, taxonomy = "columns", verbose = FALSE), "no predator")
  prep <- suppressMessages(suppressWarnings(
    dv_prepare(df, spec, taxonomy = "columns", verbose = FALSE)))
  out <- tempfile(fileext = ".html")
  on.exit(unlink(out), add = TRUE)
  dv_export_dashboard(prep, output = out, strata = character(0), bands = "count",
                      self_contained = FALSE)
  html <- paste(readLines(out, warn = FALSE), collapse = "\n")
  # "A-b" and "A b" both reduce to "A_b"; the index keeps the two tabs apart
  for (id in c("view_p1_A_b", "view_p2_A_b")) {
    expect_match(html, sprintf("id=\"%s\"", id), fixed = TRUE)
    expect_match(html, sprintf("showTab(&#39;%s&#39;)", id), fixed = TRUE)
  }
})

test_that("a '|' inside a taxon label does not break node ids", {
  df <- data.frame(phylum = c("A|B", "A|B", "C"), class = c("x", "y", "x"))
  tree <- dv_build_tree(df, c("phylum", "class"))
  expect_equal(nrow(tree), 5L)
  expect_true("A|B" %in% tree$label)                 # label unchanged
  expect_equal(lengths(strsplit(tree$id, "|", fixed = TRUE)),
               ifelse(tree$rank == "Phylum", 1L, 2L))
  # every parent is a node id
  par <- tree$parent[tree$parent != ""]
  expect_true(all(par %in% tree$id))
  expect_equal(sum(tree$value_occ[tree$parent == tree$id[tree$label == "A|B"]]), 2)
})

# --- WoRMS cache --------------------------------------------------------------

no_keys <- data.frame(prey_id = integer(0), prey_name = character(0))
cache_path <- function(dir) file.path(dir, "worms_lineage.rds")
run_worms <- function(keys, dir, ...) suppressMessages(
  dv_taxonomy_worms(keys, cache_dir = dir, verbose = FALSE, ...))

test_that("an unreadable cache file is ignored with a warning and rebuilt", {
  skip_if_not_installed("worrms")
  skip_if_not_installed("withr")
  local_worms(
    record = function(id, ...) data.frame(
      AphiaID = id, scientificname = "Gadus morhua", status = "accepted",
      valid_AphiaID = id, valid_name = "Gadus morhua"),
    classification = function(id, ...) data.frame(
      rank = c("Kingdom", "Phylum"), scientificname = c("Animalia", "Chordata"))
  )
  dir <- withr::local_tempdir()
  writeLines("this is not an rds file", cache_path(dir))
  keys <- data.frame(prey_id = 126436L, prey_name = "Gadus morhua")
  expect_warning(out <- run_worms(keys, dir), "could not be read")
  expect_equal(out$phylum, "Chordata")
  cache <- readRDS(cache_path(dir))
  expect_true(all(c("rec:126436", "id:126436") %in% names(cache)))
  expect_false(file.exists(paste0(cache_path(dir), ".tmp")))
})

test_that("an unreadable cache file is replaced even when nothing is fetched", {
  skip_if_not_installed("worrms")
  skip_if_not_installed("withr")
  dir <- withr::local_tempdir()
  writeLines("this is not an rds file", cache_path(dir))
  expect_warning(run_worms(no_keys, dir), "could not be read")
  expect_type(readRDS(cache_path(dir)), "list")
  expect_no_warning(run_worms(no_keys, dir))
})

test_that("a lineage cached with fewer ranks is fetched again for more ranks", {
  skip_if_not_installed("worrms")
  skip_if_not_installed("withr")
  n_class <- 0L
  local_worms(
    record = function(id, ...) data.frame(
      AphiaID = id, scientificname = "Gadus morhua", status = "accepted",
      valid_AphiaID = id, valid_name = "Gadus morhua"),
    classification = function(id, ...) {
      n_class <<- n_class + 1L
      data.frame(rank = c("Kingdom", "Phylum", "Class"),
                 scientificname = c("Animalia", "Chordata", "Teleostei"))
    }
  )
  dir <- withr::local_tempdir()
  keys <- data.frame(prey_id = 126436L, prey_name = "Gadus morhua")
  run_worms(keys, dir, ranks = c("kingdom", "phylum"))
  out <- run_worms(keys, dir, ranks = c("kingdom", "phylum", "class"))
  expect_equal(out$class, "Teleostei")
  expect_equal(n_class, 2L)
  run_worms(keys, dir, ranks = c("kingdom", "phylum"))   # cached superset is reused
  expect_equal(n_class, 2L)
})

test_that("only a WoRMS 204 answer counts as a genuine non-match", {
  nm <- function(msg) DietView:::.dv_is_no_match(simpleError(msg))
  expect_true(nm("(204) No Content - AphiaRecordsByNames"))
  expect_false(nm("Could not resolve host: www.marinespecies.org (host not found)"))
  expect_false(nm("Timeout was reached: port 2043"))
  expect_false(nm("(500) Internal Server Error"))
})

test_that("small edge cases of the exploration and lineage helpers", {
  prep <- example_prep()
  empty <- prep; empty$data <- empty$data[0, ]
  s <- dv_summary(empty)
  expect_equal(nrow(s), 0L)
  expect_true(all(c("n_stomachs", "n_records", "n_taxa") %in% names(s)))
  expect_error(dv_foodweb(prep, rank = "prey_name"), "rank")
  lin <- data.frame(kingdom = c("Animalia", "Animaliaa", NA, "Animalia"),
                    phylum  = c("Chordata", "Mollusca", "Chordata", "Chordata"))
  chk <- dv_check_lineage(lin, ranks = c("kingdom", "phylum"))
  expect_true(any(chk$check == "near_duplicate" & chk$rank == "kingdom"))
  mp <- chk[chk$check == "multi_parent", ]
  expect_true(all(nzchar(mp$variant)))
})

test_that("bad band names give a clear error", {
  prep <- example_prep()
  expect_error(dv_export_dashboard(prep, output = tempfile(fileext = ".html"),
                             bands = "weigth"), "should be one of")
})

test_that("expired and undated cache entries are removed from the file", {
  skip_if_not_installed("worrms")
  skip_if_not_installed("withr")
  dir <- withr::local_tempdir()
  now <- Sys.time()
  saveRDS(list(old     = list(v = 1, t = now - 200 * 86400),
               fresh   = list(v = 2, t = now - 10 * 86400),
               undated = c(kingdom = NA_character_)),
          cache_path(dir))
  run_worms(no_keys, dir, cache_max_age = 180)
  expect_equal(names(readRDS(cache_path(dir))), "fresh")
  # Inf trusts every dated entry
  saveRDS(list(old = list(v = 1, t = now - 2000 * 86400)), cache_path(dir))
  run_worms(no_keys, dir, cache_max_age = Inf)
  expect_equal(names(readRDS(cache_path(dir))), "old")
})

test_that("the cache file is not rewritten when nothing changed", {
  skip_if_not_installed("worrms")
  skip_if_not_installed("withr")
  dir <- withr::local_tempdir()
  saveRDS(list(fresh = list(v = 2, t = Sys.time())), cache_path(dir))
  old_time <- as.POSIXct("2020-01-01 00:00:00", tz = "UTC")
  Sys.setFileTime(cache_path(dir), old_time)
  run_worms(no_keys, dir)
  expect_equal(as.numeric(file.mtime(cache_path(dir))), as.numeric(old_time))
})

test_that("dv_clear_cache() deletes the cache and an emptied cache folder only", {
  dir <- file.path(tempfile("dv_cache_"), "cache")
  dir.create(dir, recursive = TRUE)
  on.exit(unlink(dirname(dir), recursive = TRUE), add = TRUE)
  saveRDS(list(), cache_path(dir))
  expect_true(dv_clear_cache(dir))
  expect_false(dir.exists(dir))
  expect_false(dv_clear_cache(dir))                  # nothing left to delete

  dir.create(dir)
  saveRDS(list(), cache_path(dir))
  writeLines("keep me", file.path(dir, "other.txt"))
  expect_true(dv_clear_cache(dir))
  expect_true(file.exists(file.path(dir, "other.txt")))   # other files untouched
})
