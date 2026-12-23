#' Copy linked files to a folder and link to the copies
#'
#' [idml_copy_links()] copies the files that a document links to (images, PDFs,
#' and other graphics, see [idml_get_links()]) to a folder, and returns an `idml`
#' object that links to the copies. This keeps the images of a document together
#' with it, like the Links folder that InDesign makes for a package.
#'
#' A file that several links use is copied once. Files in `dir` are never
#' overwritten: if there is already a different file with the same name, the copy
#' gets a number (`"photo-1.jpg"`), and if it is the same file it is used as it
#' is.
#'
#' Links to files that do not exist, and links that are not to files, such as web
#' addresses, are not changed, with a warning.
#'
#' @section Moving a document to another computer:
#' Use a folder named `Links` and save the document next to it, then move the two
#' together. InDesign finds the files there, with relative links and also with
#' full paths that are no longer right (checked by opening such files). InDesign
#' itself writes full paths, also in the IDML file of a package.
#'
#' @inheritParams idml_get_xml
#' @param dir The folder to copy the files to. It is created if it does not
#'   exist. Links that are already relative are looked up from the folder that
#'   contains `dir`.
#' @param paths How to write the links:
#'   - `"relative"` (default): from the folder that contains `dir`, for example
#'     `file:Links/photo.jpg`. The document has to be saved in that folder.
#'   - `"full"`: full paths, for a document that is saved somewhere else.
#' @returns A new `idml` object. Use [write_idml()] to save it.
#' @seealso [idml_get_links()], [idml_set_story()]
#' @examples
#' idml <- read_idml(system.file("idml/letter_portrait_standard.idml", package = "idmlr"))
#'
#' # This template has no links, so there is nothing to copy
#' idml_copy_links(idml, file.path(tempdir(), "Links")) |>
#'   write_idml(file.path(tempdir(), "document.idml"))
#' @export
idml_copy_links <- function(idml,
                            dir,
                            paths = c("relative", "full"),
                            error_call = caller_env()) {
  validate_idml(idml, error_call = error_call)
  check_string(dir, allow_empty = FALSE, call = error_call)
  link_paths <- arg_match(paths, error_call = error_call)

  # Work on copies of the parts that have links
  nodes <- list()
  for (group in c("Spreads", "MasterSpreads", "Stories")) {
    for (part in names(idml@contents[[group]])) {
      doc <- idml@contents[[group]][[part]]
      if (length(xml2::xml_find_first(doc, "//Link[@LinkResourceURI]")) > 0) {
        doc <- xml2::read_xml(as.character(doc))
        nodes <- c(nodes, as.list(xml2::xml_find_all(doc, "//Link[@LinkResourceURI]")))
        idml@contents[[group]][[part]] <- doc
      }
    }
  }

  uris <- vapply(nodes, xml2::xml_attr, character(1), attr = "LinkResourceURI")
  paths <- link_uri_to_path(uris)
  relative <- !is.na(paths) & !is_absolute_path(paths)
  document_dir <- dirname(normalizePath(dir, winslash = "/", mustWork = FALSE))
  paths[relative] <- file.path(document_dir, paths[relative])
  found <- !is.na(paths) & file.exists(paths) & !dir.exists(paths)

  if (any(!found)) {
    skipped <- unique(ifelse(is.na(paths), uris, paths)[!found])
    cli_warn(c(
      "{length(skipped)} link{?s} {?is/are} not changed, because {?it is/they are} not to an existing file:",
      set_names(cli_escape(skipped), "*")
    ))
  }

  if (!any(found)) {
    return(idml)
  }

  if (!dir.exists(dir) && !dir.create(dir, recursive = TRUE, showWarnings = FALSE)) {
    cli_abort("Can't create the folder {.file {dir}}.", call = error_call)
  }
  dir <- normalizePath(dir, winslash = "/", mustWork = TRUE)

  sources <- normalizePath(paths[found], winslash = "/")
  copies <- vapply(unique(sources), copy_link_file, character(1), dir = dir, error_call = error_call)

  if (link_paths == "relative") {
    copies[] <- file.path(basename(dir), basename(copies))
  }

  for (i in seq_along(sources)) {
    xml2::xml_set_attr(
      nodes[found][[i]], "LinkResourceURI", path_to_link_uri(copies[[sources[[i]]]])
    )
  }

  validate_idml(idml, error_call = error_call)
  idml
}

#' Copy a file to a folder without overwriting other files
#' @returns The path of the copy, or of the same file if it is already there.
#' @noRd
copy_link_file <- function(path, dir, error_call) {
  name <- sub("([^.])\\.[^.]*$", "\\1", basename(path))
  extension <- substring(basename(path), nchar(name) + 1)
  copy <- file.path(dir, basename(path))

  i <- 0
  while (file.exists(copy)) {
    if (!dir.exists(copy) && identical(unname(tools::md5sum(copy)), unname(tools::md5sum(path)))) {
      return(copy)
    }
    i <- i + 1
    copy <- file.path(dir, paste0(name, "-", i, extension))
  }

  if (!file.copy(path, copy, overwrite = FALSE, copy.date = TRUE)) {
    cli_abort("Can't copy {.file {path}} to {.file {dir}}.", call = error_call)
  }
  copy
}

#' Text that cli shows as it is
#' @noRd
cli_escape <- function(x) {
  gsub("}", "}}", gsub("{", "{{", x, fixed = TRUE), fixed = TRUE)
}

#' @noRd
is_absolute_path <- function(path) {
  grepl("^(/|~|[A-Za-z]:[/\\\\])", path)
}

#' The path of a `file:` URI, or `NA` for other URIs
#' @noRd
link_uri_to_path <- function(uri) {
  vapply(uri, function(x) {
    if (is.na(x) || !grepl("^file:", x)) {
      return(NA_character_)
    }
    path <- utils::URLdecode(sub("^file:(//(localhost)?(?=/))?", "", x, perl = TRUE))
    Encoding(path) <- "UTF-8"
    # file:///C:/folder
    sub("^/([A-Za-z]:/)", "\\1", path)
  }, character(1), USE.NAMES = FALSE)
}

#' The `file:` URI of a path, as InDesign writes it (`file:/folder/a%20b.png`)
#' @noRd
path_to_link_uri <- function(path) {
  parts <- strsplit(enc2utf8(path), "/", fixed = TRUE)[[1]]
  is_drive <- grepl("^[A-Za-z]:$", parts)
  parts[!is_drive] <- vapply(
    parts[!is_drive], utils::URLencode, character(1),
    reserved = TRUE, repeated = TRUE
  )
  paste0("file:", paste(parts, collapse = "/"))
}
