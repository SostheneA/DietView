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
test_that("estimated trees never expose observed counts", {
  d <- data.frame(p="cod",s="s1",family=c("A","B"),w=c(.7,.3))
  p <- dv_prepare(d,dv_spec("p","s",prey_name="family",weight="w",
      ranks="family",weight_type="estimated"),taxonomy="columns",verbose=FALSE)
  t <- dv_tree(p)
  expect_true(all(is.na(t$value_occ) & is.na(t$value_item) & is.na(t$pct_occ)))
  expect_equal(as.numeric(t$pct_w),c(70,30))
  expect_s3_class(dv_sunburst(t,mode="weight"),"plotly")
})
test_that("empty and excluded-only samples are distinct including all-empty data", {
  d <- data.frame(p="cod",s=c("s1","s2","s3"),family=c("empty","bait","A"),w=c(0,1,1))
  sp <- dv_spec("p","s",prey_name="family",weight="w",ranks="family")
  p <- dv_prepare(d,sp,taxonomy="columns",empty="empty",exclude="bait",verbose=FALSE)
  r <- dv_summary(p)
  expect_equal(r$n_empty,1L)
  expect_equal(r$n_excluded_only,1L)
  expect_equal(r$pct_empty,33.3)
  r <- dv_summary(dv_prepare(d[1,],sp,taxonomy="columns",empty="empty",verbose=FALSE))
  expect_equal(r$n_empty,1L)
  expect_equal(r$pct_empty,100)
})
test_that("historical positional arguments remain correctly ordered", {
  expect_identical(head(names(formals(dv_prepare)),11),
    c("data","spec","taxonomy","lineage","fuzzy","marine_only","cache_dir",
      "cache_max_age","strict_covariates","gaps","verbose"))
})
