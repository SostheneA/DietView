cls <- function(ranks, names) data.frame(rank = ranks, scientificname = names)

test_that("a homonym across kingdoms keeps the animal record", {
  skip_if_not_installed("worrms")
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

test_that("a failed WoRMS name batch falls back to one-name requests", {
  skip_if_not_installed("worrms")
  local_worms(
    classification = function(id, ...) cls(c("Kingdom", "Class", "Genus"),
                                            c("Animalia", "Copepoda", "Calanus")),
    names = function(name, ...) data.frame(AphiaID = 104152L, scientificname = "Calanus",
                                           status = "accepted", valid_AphiaID = 104152L,
                                           valid_name = "Calanus"),
    taxamatch = function(name, ...) stop("(204) No Content"))
  testthat::local_mocked_bindings(
    wm_records_names = function(name, ...) stop("Internal Server Error (HTTP 500)"),
    .package = "worrms")
  out <- dv_taxonomy_worms(data.frame(prey_id = NA, prey_name = c("Calanus", "Calanus x")),
                           cache_dir = NULL, verbose = FALSE)
  expect_equal(out$match_type, c("exact", "exact"))
  expect_equal(out$class, c("Copepoda", "Copepoda"))
})

test_that("WoRMS subgenus is dropped from species labels only", {
  expect_equal(DietView:::.dv_drop_subgenus(c("Boreomysis (Boreomysis) arctica",
                                               "Tomopteris (Johnstonella)", "Gadus morhua")),
               c("Boreomysis arctica", "Tomopteris (Johnstonella)", "Gadus morhua"))
})
