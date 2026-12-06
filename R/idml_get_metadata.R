#' Get document metadata from an `idml` object
#'
#' [idml_get_metadata()] returns the XMP metadata stored in
#' `META-INF/metadata.xml`: creation, modification and metadata dates, the
#' creator tool, document title and description, and so on. The file is
#' optional, so an `idml` object without it returns a zero-row tibble.
#'
#' Only simple properties are returned: values that are text, or lists of text
#' values (e.g. `dc:creator`, `dc:title`), which get one row per list item.
#' Structured properties (such as the embedded thumbnail in `xmp:PageInfo`,
#' or the `xmpMM:History` log) are skipped. Use
#' `idml_get_xml(idml, "META-INF/metadata.xml")` for the full XMP packet.
#'
#' @inheritParams idml_get_xml
#' @returns A tibble with columns `property` (name with its XMP namespace
#'   prefix, e.g. `"xmp:CreatorTool"`), `value` (a string), and `index` (the
#'   position within a list property, `NA` for single values).
#' @examples
#' path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
#' idml <- read_idml(path)
#'
#' idml_get_metadata(idml)
#' @export
idml_get_metadata <- function(idml, error_call = caller_env()) {
  validate_idml(idml, error_call = error_call)

  metadata <- idml@contents[["META-INF"]][["metadata.xml"]]

  if (is.null(metadata)) {
    return(empty_metadata())
  }

  ns <- xml2::xml_ns(metadata)
  descriptions <- xml2::xml_find_all(
    metadata,
    "//*[local-name() = 'Description']"
  )

  rows <- list()

  for (description in descriptions) {
    # Properties written as attributes
    attrs <- xml2::xml_attrs(description, ns = ns)
    attrs <- attrs[!grepl("^(xmlns|rdf:)", names(attrs))]
    rows <- c(rows, Map(
      function(property, value) metadata_row(property, value),
      names(attrs),
      unname(attrs)
    ))

    # Properties written as child elements
    for (node in xml2::xml_children(description)) {
      property <- xml2::xml_name(node, ns = ns)
      children <- xml2::xml_children(node)

      if (length(children) == 0) {
        rows <- c(rows, list(metadata_row(property, xml2::xml_text(node))))
        next
      }

      # rdf:Alt, rdf:Bag or rdf:Seq of simple rdf:li items
      container <- children[[1]]
      items <- xml2::xml_children(container)
      simple <- length(children) == 1 &&
        xml2::xml_name(container) %in% c("Alt", "Bag", "Seq") &&
        all(lengths(lapply(items, xml2::xml_children)) == 0)

      if (simple) {
        rows <- c(rows, Map(
          function(value, index) metadata_row(property, value, index),
          xml2::xml_text(items),
          seq_along(items)
        ))
      }
    }
  }

  if (length(rows) == 0) {
    return(empty_metadata())
  }

  tibble::tibble(
    property = vapply(rows, `[[`, character(1), "property", USE.NAMES = FALSE),
    value = vapply(rows, `[[`, character(1), "value", USE.NAMES = FALSE),
    index = vapply(rows, `[[`, integer(1), "index", USE.NAMES = FALSE)
  )
}

metadata_row <- function(property, value, index = NA_integer_) {
  list(property = property, value = unname(value), index = as.integer(index))
}

empty_metadata <- function() {
  tibble::tibble(
    property = character(),
    value = character(),
    index = integer()
  )
}
