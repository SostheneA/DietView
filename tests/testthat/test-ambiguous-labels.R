testthat::test_that("distinct group keys never silently share a display label", {
  d <- data.frame(pred=c("A | B","A","Y"), zone=c("C","B | C","Z"),
                  id=c("1","2","3"), family=c("X","Y","Z"), w=1)
  prep <- function(x) dv_prepare(x, dv_spec("pred","id",prey_name="family",
    weight="w",ranks="family",covariates="zone"), taxonomy="columns",verbose=FALSE)
  p <- prep(d)
  testthat::expect_error(dv_foodweb(p, by="zone", format="matrix"),"Ambiguous group labels")
  testthat::expect_error(dv_overlap(p, group=c("pred","zone")),"Ambiguous group labels")
  if ("format" %in% names(formals(dv_overlap)))
    testthat::expect_error(dv_overlap(p,group=c("pred","zone"),format="long"),"Ambiguous group labels")
  d$zone[2] <- "C"
  m <- dv_foodweb(prep(d),by="zone",format="matrix")
  testthat::expect_equal(nrow(m),3L)
  testthat::expect_true(all(rowSums(m)==100))
})
