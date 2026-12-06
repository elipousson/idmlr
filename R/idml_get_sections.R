#' Get sections from an `idml` object
#'
#' [idml_get_sections()] returns one row per section defined in
#' `designmap.xml`. A section starts at a page and runs for a number of pages
#' (`length`); it controls page numbering (start number, style, and prefix).
#' Sections are returned in the order they appear in `designmap.xml`, which
#' is document order. A document always has at least one section.
#'
#' @inheritParams idml_get_xml
#' @returns A tibble with columns `self`, `order`, `name` (the section name),
#'   `page_start` (`self` of the first page in the section; join to `self` in
#'   [idml_get_pages()]), `page_start_name` (the page label of that page),
#'   `length` (number of pages), `continue_numbering`, `page_number_start`
#'   (`NA` when numbering continues), `page_number_style` (e.g. `"Arabic"`),
#'   `include_prefix`, `prefix`, `marker`, and `alternate_layout` (the
#'   alternate layout name; `NA` if none).
#' @examples
#' path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
#' idml <- read_idml(path)
#'
#' idml_get_sections(idml)
#' @export
idml_get_sections <- function(idml, error_call = caller_env()) {
  validate_idml(idml, error_call = error_call)

  designmap <- idml@contents[["designmap.xml"]]
  nodes <- if (is.null(designmap)) {
    list()
  } else {
    as.list(xml2::xml_find_all(designmap, "/*/*[local-name() = 'Section']"))
  }

  attr <- function(name) {
    vapply(nodes, function(node) xml2::xml_attr(node, name), character(1))
  }
  flag <- function(name) attr(name) == "true"
  blank_na <- function(x) {
    x[!is.na(x) & !nzchar(x)] <- NA_character_
    x
  }

  style <- vapply(
    nodes,
    function(node) {
      xml2::xml_text(xml2::xml_find_first(node, "./Properties/PageNumberStyle"))
    },
    character(1)
  )

  page_start <- attr("PageStart")
  pages <- idml_get_pages(idml, from = "document", error_call = error_call)

  tibble::tibble(
    self = attr("Self"),
    order = seq_along(nodes),
    name = attr("Name"),
    page_start = page_start,
    page_start_name = unname(
      stats::setNames(pages$name, pages$self)[page_start]
    ),
    length = as.integer(attr("Length")),
    continue_numbering = flag("ContinueNumbering"),
    page_number_start = as.integer(attr("PageNumberStart")),
    page_number_style = blank_na(style),
    include_prefix = flag("IncludeSectionPrefix"),
    prefix = attr("SectionPrefix"),
    marker = attr("Marker"),
    alternate_layout = blank_na(attr("AlternateLayout"))
  )
}
