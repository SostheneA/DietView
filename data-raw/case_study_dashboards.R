# Run from package root after installing this version of DietView.
# No network access or species photographs: dashboards reflect bundled data.
library(DietView)
out <- "pkgdown/assets/case-study-dashboards"
dir.create(out, recursive=TRUE, showWarnings=FALSE)
export <- function(p, name, title, bands, strata=character()) {
  dv_export_dashboard(p, file.path(out,paste0(name,".html")),
    title=title, bands=bands, strata=strata, self_contained=FALSE)
}
# 02: reported labels are not a common taxonomic rank; one detection per scat.
r <- read.csv("inst/extdata/case-studies/Harbour_Seal_Hardparts_Diet_Data.csv",
              check.names=FALSE,fileEncoding="UTF-8-BOM")
d <- unique(data.frame(predator="Harbour seal",sample=trimws(r[["Sample ID"]]),
                       category=trimws(r[["Prey species"]])))
d <- d[!is.na(d$sample)&nzchar(d$sample),]
d$category[is.na(d$category)|!nzchar(d$category)] <- NA_character_
p <- dv_prepare(d,dv_spec("predator","sample",prey_name="category",ranks="category"),
                taxonomy="columns",verbose=FALSE)
export(p,"hardparts","02 | Reported hard-parts detections (not prey counts)","occurrence")
# 03: mean relative DNA signal, not biomass.
p <- dv_prepare(salish_seal_dna,
 dv_spec("predator","sample_id",prey_name="prey_label",weight="diet_fraction",
         weight_type="rra",unit_label="scat",covariates="season"),
 taxonomy="table",lineage=salish_seal_lineage,verbose=FALSE)
export(p,"dna","03 | Harbour seal DNA fractions","weight","season")
# 04: published MixSIAR regional means; credible limits remain in the article.
d <- data.frame(region=rep(paste("Region",1:3),each=3),
 source=rep(c("Deer","Marine Mammals","Salmon"),3),
 mean=c(.689,.128,.183,.560,.179,.261,.486,.230,.284),predator="Wolf")
# Use a separate predator label per region, so no unweighted global mean.
d$predator <- paste(d$predator,d$region)
p <- dv_prepare(d,dv_spec("predator","region",prey_name="source",weight="mean",
              ranks="source",weight_type="estimated"),taxonomy="columns",verbose=FALSE)
export(p,"isotopes","04 | MixSIAR regional posterior means only","weight")
# 05: model estimates per individual-year.
w <- read.csv("inst/extdata/case-studies/qfasa-balanced.csv")
w$unit <- paste(w$Seal.ID,w$Year,sep="_")
d <- dv_wide_to_long(w,taxa_in="columns",id_cols=c("unit","Seal.ID","Year"),
                    sample="unit",value="p",taxon="source",drop_zero=FALSE)
d$predator <- "Seal (example)"
p <- dv_prepare(d,dv_spec("predator","unit",prey_name="source",weight="p",
 ranks="source",weight_type="estimated",covariates="Year"),taxonomy="columns",verbose=FALSE)
export(p,"fatty-acids","05 | QFASA example source contributions","weight","Year")
