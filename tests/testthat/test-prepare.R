test_that("prey missing from the lineage table are reported", {
  e <- example_data()
  lin <- e$lin[e$lin$verified_name != "Mysida", ]
  expect_warning(dv_prepare(e$dat, example_spec(), taxonomy = "table",
                            lineage = lin, verbose = FALSE), "absent from `lineage`")
})

test_that("validation catches negative weights and shared stomach ids", {
  e <- example_data()
  bad <- e$dat; bad$prey_weight[1] <- -1
  expect_error(dv_validate(bad, example_spec(), quiet = TRUE), "negative")
  sh <- e$dat; sh$stomach_id[sh$predator_species_common_name == "Alewife"] <- "GM001"
  expect_error(dv_validate(sh, example_spec(), quiet = TRUE), "more than one predator")
})

test_that("strict_covariates = FALSE really drops the missing covariate", {
  e <- example_data()
  prep <- suppressWarnings(dv_prepare(e$dat, example_spec(covariates = c("period", "depth")),
            taxonomy = "table", lineage = e$lin, strict_covariates = FALSE, verbose = FALSE))
  expect_equal(prep$spec$covariates, "period")
})

test_that("validation messages use the sampling-unit name", {
  d <- data.frame(pred = c("seal", "sea lion"), samp = c("x1", "x1"),
                  name = c("Clupea pallasii", "Merluccius productus"))
  spec <- dv_spec(predator = "pred", stomach = "samp", prey_name = "name",
                  unit_label = "scat")
  expect_error(dv_validate(d, spec, quiet = TRUE), "1 scat id\\(s\\) occur")
})

test_that("a stomach id shared by two predators stops the validation", {
  d <- data.frame(pred = c("cod", "hake"), samp = c("x1", "x1"),
                  name = c("Clupea harengus", "Crangon septemspinosa"))
  spec <- dv_spec(predator = "pred", stomach = "samp", prey_name = "name")
  expect_error(dv_validate(d, spec, quiet = TRUE), "1 stomach id\\(s\\) occur")
  expect_error(dv_validate(d, spec, quiet = TRUE), "Build a unique id first")
  d$uid <- paste(d$pred, d$samp, sep = "_")
  spec2 <- dv_spec(predator = "pred", stomach = "uid", prey_name = "name")
  expect_no_error(dv_validate(d, spec2, quiet = TRUE))
})

test_that("taxonomy = 'table' matches numeric keys whatever their type", {
  d <- data.frame(pred = "cod", stom = c("s1", "s2"), id = c(100000, 107649))
  lin <- data.frame(id = c(100000L, 107649L), kingdom = "Animalia",
                    phylum = "Arthropoda", class = "Malacostraca", order = "Decapoda",
                    family = c("Fam A", "Pandalidae"), genus = c("Genus A", "Pandalus"),
                    species = c("Genus A alpha", "Pandalus borealis"))
  spec <- dv_spec(predator = "pred", stomach = "stom", prey_id = "id")
  expect_no_warning(prep <- dv_prepare(d, spec, taxonomy = "table", lineage = lin,
                                       verbose = FALSE))
  expect_equal(prep$data$family, c("Fam A", "Pandalidae"))
})
