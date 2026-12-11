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
