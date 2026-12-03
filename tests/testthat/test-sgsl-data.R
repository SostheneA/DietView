# The bundled southern Gulf of St. Lawrence datasets: structure, keys, and the
# standard set-up used in the vignettes.

sgsl_standard_prep <- function() {
  phylum <- sgsl_lineage$phylum[match(sgsl_diet$prey_aphia_id,
                                      sgsl_lineage$prey_aphia_id)]
  dat <- sgsl_diet[sgsl_diet$item_type != "plants_algae" &
                     !phylum %in% "Nematoda", ]
  spec <- dv_spec(predator = "predator_common", predator_latin = "predator_latin",
                  stomach = "stomach_id", prey_id = "prey_aphia_id",
                  prey_name = "prey_name", weight = "prey_weight_g",
                  count = "prey_count", digestion = "digestion_label",
                  covariates = c("period", "size_class", "area"))
  dv_prepare(dat, spec, taxonomy = "table", lineage = sgsl_lineage,
             verbose = FALSE)
}

test_that("the sGSL datasets have the documented dimensions", {
  expect_s3_class(sgsl_diet, "data.frame")
  expect_equal(dim(sgsl_diet), c(42126L, 25L))
  expect_equal(length(unique(sgsl_diet$stomach_id)), 15854L)
  expect_equal(length(unique(sgsl_diet$predator_common)), 40L)
  expect_equal(sort(unique(sgsl_diet$period)), c("2004-2006", "2018-2019"))
  expect_equal(sum(sgsl_diet$item_type == "plants_algae"), 700L)
  expect_equal(sum(is.na(sgsl_diet$prey_aphia_id)), 715L)
  expect_equal(dim(sgsl_lineage), c(321L, 10L))
  expect_false(anyDuplicated(sgsl_lineage$prey_aphia_id) > 0)
})

test_that("every AphiaID of sgsl_diet has a lineage, and the keys are clean", {
  ids <- unique(stats::na.omit(sgsl_diet$prey_aphia_id))
  expect_true(all(ids %in% sgsl_lineage$prey_aphia_id))
  expect_false(any(is.na(sgsl_diet$stomach_id)))
  # one predator per stomach
  np <- tapply(sgsl_diet$predator_common, sgsl_diet$stomach_id,
               function(z) length(unique(z)))
  expect_true(all(np == 1L))
  # prey weights are prey weights: positive and never constant within a
  # stomach the way a predator weight would be
  expect_true(all(sgsl_diet$prey_weight_g > 0))
  expect_true(all(sgsl_diet$digestion_label %in%
                    c("1 undigested", "2 slight", "3 intermediate",
                      "4 advanced", "not recorded")))
})

test_that("the standard sGSL set-up prepares and every ring sums to 100", {
  prep <- sgsl_standard_prep()
  expect_s3_class(prep, "dietview_prep")
  expect_equal(nrow(prep$data), 40538L)
  tr <- dv_tree(prep)
  sums <- tapply(tr$pct_occ, tr$rank, sum)
  expect_true(all(abs(sums - 100) < 1e-8))
  dg <- dv_digestion_diagnostic(prep)
  sp <- dg$p_records[dg$finest_rank == "Species"]
  names(sp) <- dg$digestion[dg$finest_rank == "Species"]
  # identification to species falls with digestion
  expect_true(sp[["1 undigested"]] > sp[["2 slight"]])
  expect_true(sp[["2 slight"]] > sp[["3 intermediate"]])
  expect_true(sp[["3 intermediate"]] > sp[["4 advanced"]])
})
