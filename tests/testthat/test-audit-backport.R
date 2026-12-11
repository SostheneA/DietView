test_that("missing ancestor is not a second taxon with default gaps", {
  d <- data.frame(p="cod", s=c("s1","s2"), kingdom="Animalia",
                  order=c("Gadiformes",NA), family="Gadidae", w=1)
  p <- dv_prepare(d,dv_spec("p","s",prey_name="family",weight="w",
      ranks=c("kingdom","order","family")),taxonomy="columns",verbose=FALSE)
  f <- dv_foodweb(p,rank="family")
  expect_equal(f$taxon,"Gadidae")
  expect_equal(f$pct_fo,100)
  expect_equal(f$pct_weight,100)
  d$order[2] <- "Other"
  p <- dv_prepare(d,p$spec,taxonomy="columns",verbose=FALSE)
  expect_equal(nrow(dv_foodweb(p,rank="family")),2L)
})
test_that("invalid rank and direct tree measures are rejected", {
  expect_error(dv_spec("p","s",prey_name="family",ranks=c("family","family")),"unique")
  expect_error(dv_build_tree(data.frame(family=c("A","B"),w=c(-1,2)),
      "family",weight_col="w"),"nonnegative")
})
test_that("unidentified-only foodweb handles zero rows", {
  d <- data.frame(p="cod",s="s1",family=NA_character_,prey="unknown",w=1)
  p <- dv_prepare(d,dv_spec("p","s",prey_name="prey",weight="w",ranks="family"),
                  taxonomy="columns",verbose=FALSE)
  expect_equal(nrow(dv_foodweb(p,include_na=FALSE)),0L)
  expect_error(dv_foodweb(p,include_na=FALSE,format="matrix"),"No prey identified")
})
test_that("WoRMS accepts missing key column without querying", {
  skip_if_not_installed("worrms")
  x <- dv_taxonomy_worms(data.frame(prey_id=NA_integer_),cache_dir=NULL,verbose=FALSE)
  expect_equal(x$match_type,"unresolved")
  expect_true(is.na(x$aphia_used))
})
