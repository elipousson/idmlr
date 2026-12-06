#' Get document preferences from an `idml` object
#'
#' [idml_get_preferences()] returns the document preferences stored in
#' `Resources/Preferences.xml` (text defaults, grid and guide settings, margins,
#' text frame and story settings, export options, and so on) in long format:
#' one row per preference property. The long format is used because the
#' preference elements have different properties.
#'
#' Properties stored as attributes (most simple values) and properties stored
#' as child elements of `Properties` (for example colours, e.g. `GridColor`)
#' are both returned. Properties made of nested elements (lists and records,
#' such as some tab or font settings) are skipped; use
#' `idml_get_xml(idml, "Resources/Preferences.xml")` for the full XML.
#'
#' @inheritParams idml_get_xml
#' @param preference Names of preference elements to return (e.g.
#'   `"GridPreference"`, `"TextDefault"`). Names are matched exactly as written
#'   in the file. Default `NULL` returns all preferences.
#' @returns A tibble with columns `preference` (the element name, e.g.
#'   `"GridPreference"`), `property` (snake_case, e.g. `"document_grid_shown"`),
#'   `value` (always a string), and `type` (the IDML type, such as
#'   `"enumeration"` or `"unit"`, for properties stored as child elements; `NA`
#'   for attributes).
#' @examples
#' path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
#' idml <- read_idml(path)
#'
#' idml_get_preferences(idml, preference = "GridPreference")
#' @export
idml_get_preferences <- function(idml,
                                 preference = NULL,
                                 error_call = caller_env()) {
  validate_idml(idml, error_call = error_call)

  if (!is.null(preference)) {
    check_character(preference, call = error_call)
  }

  doc <- idml@contents[["Resources"]][["Preferences.xml"]]

  if (is.null(doc)) {
    return(empty_preferences())
  }

  nodes <- xml2::xml_children(xml2::xml_root(doc))

  if (!is.null(preference)) {
    nodes <- nodes[xml2::xml_name(nodes) %in% preference]
  }

  rows <- lapply(as.list(nodes), preference_rows)
  rows <- rows[lengths(rows) > 0]

  if (length(rows) == 0) {
    return(empty_preferences())
  }

  purrr::list_rbind(rows)
}

#' Rows for one preference element
#' @noRd
preference_rows <- function(node) {
  name <- xml2::xml_name(node)
  attrs <- xml2::xml_attrs(node)

  props <- xml2::xml_find_all(node, "./Properties/*")
  simple <- props[lengths(lapply(as.list(props), xml2::xml_children)) == 0]

  tibble::tibble(
    preference = rep_len(name, length(attrs) + length(simple)),
    property = snake_case(c(names(attrs), xml2::xml_name(simple))),
    value = c(unname(attrs), xml2::xml_text(simple)),
    type = c(
      rep_len(NA_character_, length(attrs)),
      xml2::xml_attr(simple, "type")
    )
  )
}

empty_preferences <- function() {
  tibble::tibble(
    preference = character(),
    property = character(),
    value = character(),
    type = character()
  )
}
