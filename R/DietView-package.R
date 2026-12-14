#' DietView: reproducible, resolution-aware analysis of predator stomach-content data
#'
#' DietView takes a long table of diet records (one row per prey record in a
#' stomach, scat, pellet or sample: visual identifications, DNA barcodes or
#' metabarcoding reads, volumes, or contributions estimated upstream by a
#' mixing model), harmonizes the prey names against WoRMS or GBIF (or a
#' lineage table you supply), and shows the whole diet at every rank. The
#' quantity of each record is declared once with `dv_spec(weight_type = )`,
#' and every result is computed only where it is meaningful for it.
#' Every record reaches every rank: a record identified only to a coarse rank
#' is kept as an explicit unidentified category below that rank, so each ring
#' of a sunburst accounts for all the material examined.
#'
#' Descriptive metrics return a [dv_result] with its provenance and, on
#' request, bootstrap intervals: [dv_composition()] (%FO, %N, %W, IRI,
#' %PSIRI), [dv_diversity()], [dv_accumulation()], [dv_overlap()],
#' [dv_network_metrics()], [dv_turnover()], [dv_selectivity()] and
#' [dv_prey_size()]. Predator-prey tables come from [dv_foodweb()] and
#' [dv_size_diet()]; [dv_resolution()] and [dv_digestion_diagnostic()]
#' describe identification depth; [dv_filter_reads()] and
#' [dv_compare_methods()] handle DNA data. DietView fits no model that needs
#' biological parameters from outside the data.
#'
#' Main entry points: [dv_spec()], [dv_prepare()], [dv_composition()],
#' [dv_tree()], [dv_sunburst()], [dv_export_dashboard()], [run_dietview()].
#'
#' @keywords internal
"_PACKAGE"

# d3 category-20 palette.
.DV_D3 <- c("#1f77b4", "#aec7e8", "#ff7f0e", "#ffbb78", "#2ca02c", "#98df8a",
            "#d62728", "#ff9896", "#9467bd", "#c5b0d5", "#8c564b", "#c49c94",
            "#e377c2", "#f7b6d2", "#7f7f7f", "#c7c7c7", "#bcbd22", "#dbdb8d",
            "#17becf", "#9edae5")
