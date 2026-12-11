test_that("wide factors preserve numbers and output collisions fail", {
  expect_equal(dv_wide_to_long(data.frame(asv="a",S1=factor("100")),id_cols="asv")$reads,100)
  expect_error(dv_wide_to_long(data.frame(sample="x",S1=10),id_cols="sample"),"collide")
  t <- dv_parse_lineage(data.frame(t=c("k__Animalia;p__Chordata","Animalia;Arthropoda")),"t",ranks=c("kingdom","phylum"))
  expect_equal(t$phylum,c("Chordata","Arthropoda"))
})
test_that("strata have local denominators and bootstrap requires valid IDs",{
  d<-data.frame(.key=c("A","B","B"),.lab=c("x","x","y"),id=c("one","one","two"),.n=1,.w=1)
  a<-DietView:::.dv_agg(d,"id",TRUE,TRUE)
  expect_equal(a$n_total[a$.key=="B"],c(2L,2L))
  expect_error(DietView:::.dv_boot_units(data.frame(st=c("s1","s2"),haul=c("h",NA)),"st",character(),"haul"),"missing or blank")
})
test_that("empty network has no phantom rewiring",{
  a<-data.frame(predator=character(),prey=character())
  expect_equal(unname(DietView:::.dv_beta_pair(a,a)["links_rewired"]),0)
})
test_that("DNA zero rows do not become detections and estimated results stay quantitative",{
  d<-data.frame(pred="cod",id=rep(c("a","b"),each=2),family=rep(c("A","B"),2),w=c(10,0,10,0))
  s<-dv_spec(predator="pred",stomach="id",prey_name="family",weight="w",ranks="family",weight_type="reads")
  p<-dv_prepare(d,s,taxonomy="columns",verbose=FALSE)
  expect_equal(dv_foodweb(p,rank="family")$taxon,"A")
  s$weight_type<-"estimated";d$w<-c(.7,.3,.2,.8)
  p<-dv_prepare(d,s,taxonomy="columns",verbose=FALSE)
  expect_true(all(is.na(dv_foodweb(p,rank="family")$pct_fo)))
  expect_error(dv_diet_matrix(p,rank="family",currency="fo"),"observed in guts")
  expect_true(all(is.na(dv_rank_table(dv_tree(p),"family")$pct_occ)))
  expect_error(dv_prepare(transform(d,w=0),s,taxonomy="columns",verbose=FALSE),"sum to 1")
})
test_that("direct tree rejects negative values",{
  expect_error(dv_build_tree(data.frame(family=c("A","B"),w=c(-1,2)),"family",weight_col="w"),"nonnegative")
})
test_that("missing ancestry does not create artificial homonyms", {
  d <- data.frame(order=c("Gadiformes",NA),family=c("Gadidae","Gadidae"))
  expect_equal(DietView:::.dv_taxon_label(d,c("order","family"),"family"),rep("Gadidae",2))
  d$order[2] <- "Other"
  expect_length(unique(DietView:::.dv_taxon_label(d,c("order","family"),"family")),2)
})
