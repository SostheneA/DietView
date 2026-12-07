# Internal: the description and photo of one predator card of the dashboard,
# from the user's `species_info[[predator]]`: list(desc, photo, credit, url).
# The photo is a local file, embedded as a data URI so the page stays one
# file; nothing is fetched online. Returns list(desc, uri, credit, url), each
# NULL when absent.
.dv_card_info <- function(info, predator = "") {
  val <- function(k) {
    v <- if (is.list(info)) info[[k]] else NULL
    if (is.null(v) || !length(v) || is.na(v[1])) return(NULL)
    v <- trimws(as.character(v[1]))
    if (nzchar(v)) v else NULL
  }
  out <- list(desc = val("desc"), uri = NULL, credit = val("credit"), url = val("url"))
  photo <- val("photo")
  if (!is.null(photo)) {
    out$uri <- .dv_image_uri(photo)
    if (is.null(out$uri))
      warning("The photo of ", predator, " (", photo, ") could not be read; ",
              "its card has no photo.", call. = FALSE)
  }
  if (is.null(out$uri)) out[c("credit", "url")] <- list(NULL)
  out
}

# Internal: a local image file as a base64 data URI (NULL if unreadable).
.dv_image_uri <- function(path) {
  if (!file.exists(path)) return(NULL)
  mime <- switch(tolower(tools::file_ext(path)),
                 jpg = , jpeg = "image/jpeg", png = "image/png",
                 webp = "image/webp", svg = "image/svg+xml", gif = "image/gif",
                 NULL)
  if (is.null(mime)) return(NULL)
  raw <- tryCatch(readBin(path, "raw", file.size(path)), error = function(e) NULL)
  if (is.null(raw)) return(NULL)
  paste0("data:", mime, ";base64,", jsonlite::base64_enc(raw))
}
