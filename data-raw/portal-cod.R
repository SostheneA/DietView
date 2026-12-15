# Run from the repository root after installing the development version.
# Source: Fisheries and Oceans Canada, southern Gulf September surveys.
cod <- subset(DietView::sgsl_diet, predator_common == "Atlantic cod")
lin <- DietView::sgsl_lineage
stopifnot(!anyDuplicated(lin$prey_aphia_id), !anyNA(cod$prey_weight_g))
ranks <- c("phylum", "class", "order", "family")
cod[ranks] <- lin[match(cod$prey_aphia_id, lin$prey_aphia_id), ranks]
tree <- DietView::dv_build_tree(cod, ranks, weight_col = "prey_weight_g")
plot <- DietView::dv_sunburst(tree, mode = "weight", title = "Atlantic cod",
  subtitle = "Southern Gulf of St. Lawrence | September 2004-2006 and 2018-2019 | Prey wet mass")
plot <- plotly::config(plot, responsive = TRUE, displaylogo = FALSE)
htmlwidgets::saveWidget(plot, "pkgdown/assets/portal/cod.html", selfcontained = TRUE,
  title = "DietView | Atlantic cod diet")
