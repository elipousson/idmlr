#' Get placed file links from an `idml` object
#'
#' [idml_get_links()] returns one row per link to a placed file (images, PDFs,
#' and other graphics) in spreads, parent pages, and stories. IDML files
#' normally store links by file path rather than embedding the files, so
#' this is a way to check what a document needs when it is opened elsewhere.
#'
#' The `uri` column holds the path of the linked file as recorded in the
#' document, which usually includes local folder names of the person who made
#' it. Take care before sharing the results.
#'
#' @inheritParams idml_get_xml
#' @returns A tibble with columns:
#'   - `self`: Link identifier.
#'   - `source`: `"spread"`, `"parent"` (parent page), or `"story"`, and
#'     `file`: the part it was found in (e.g. `"Spread_u1.xml"`).
#'   - `graphic`, `graphic_type`: Identifier and element type of the placed
#'     graphic (e.g. `"Image"`, `"PDF"`, `"EPS"`).
#'   - `page_item`: Identifier of the page item (frame) that holds the graphic;
#'     join to `self` in [idml_get_page_items()].
#'   - `uri`: The linked file location (`file:` URI, percent-decoded) and
#'     `file_name`: its last path component.
#'   - `format`: The file format (e.g. `"JPEG"`).
#'   - `stored_state`: Link state stored in the file (e.g. `"Normal"`).
#'   - `resource_modified`, `object_modified`: Whether the file or the placed
#'     object was changed since placing.
#'   - `can_embed`, `can_package`: Whether InDesign can embed the file or
#'     collect it when packaging.
#'   - `import_time`, `import_modification_time`: When the file was placed and
#'     when it was last modified, as strings (`NA` if missing).
#' @examples
#' path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
#' idml <- read_idml(path)
#'
#' idml_get_links(idml)
#' @export
idml_get_links <- function(idml, error_call = caller_env()) {
  validate_idml(idml, error_call = error_call)

  parts <- list(
    spread = idml@contents[["Spreads"]],
    parent = idml@contents[["MasterSpreads"]],
    story = idml@contents[["Stories"]]
  )

  rows <- list()

  for (source in names(parts)) {
    for (file in names(parts[[source]])) {
      nodes <- xml2::xml_find_all(parts[[source]][[file]], "//Link")

      if (length(nodes) > 0) {
        rows[[length(rows) + 1]] <- link_rows(nodes, source, file)
      }
    }
  }

  if (length(rows) == 0) {
    return(empty_links())
  }

  purrr::list_rbind(rows)
}

link_rows <- function(nodes, source, file) {
  attr <- function(name) chr_attr(nodes, name)
  flag <- function(name) {
    value <- attr(name)
    as.logical(ifelse(is.na(value), NA, value == "true"))
  }

  page_item_xpath <- paste0(
    "ancestor::*[",
    paste0("self::", page_item_elements, collapse = " or "),
    "][1]"
  )
  nodes_list <- as.list(nodes)
  find <- function(xpath) lapply(nodes_list, xml2::xml_find_first, xpath = xpath)
  node_attr <- function(found, name) {
    vapply(found, function(node) xml2::xml_attr(node, name), character(1))
  }
  graphic_nodes <- find("parent::*")
  page_item_nodes <- find(page_item_xpath)

  uri <- attr("LinkResourceURI")
  uri <- vapply(
    uri,
    function(x) if (is.na(x)) NA_character_ else utils::URLdecode(x),
    character(1),
    USE.NAMES = FALSE
  )

  tibble::tibble(
    self = attr("Self"),
    source = source,
    file = file,
    graphic = node_attr(graphic_nodes, "Self"),
    graphic_type = vapply(
      graphic_nodes,
      function(node) if (inherits(node, "xml_missing")) NA_character_ else xml2::xml_name(node),
      character(1)
    ),
    page_item = node_attr(page_item_nodes, "Self"),
    uri = uri,
    file_name = basename(uri),
    format = sub("^\\$ID/", "", attr("LinkResourceFormat")),
    stored_state = attr("StoredState"),
    resource_modified = flag("LinkResourceModified"),
    object_modified = flag("LinkObjectModified"),
    can_embed = flag("CanEmbed"),
    can_package = flag("CanPackage"),
    import_time = attr("LinkImportTime"),
    import_modification_time = attr("LinkImportModificationTime")
  )
}

empty_links <- function() {
  tibble::tibble(
    self = character(),
    source = character(),
    file = character(),
    graphic = character(),
    graphic_type = character(),
    page_item = character(),
    uri = character(),
    file_name = character(),
    format = character(),
    stored_state = character(),
    resource_modified = logical(),
    object_modified = logical(),
    can_embed = logical(),
    can_package = logical(),
    import_time = character(),
    import_modification_time = character()
  )
}
