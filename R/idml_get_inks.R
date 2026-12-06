#' Get inks from an `idml` object
#'
#' [idml_get_inks()] returns the inks defined in `Resources/Graphic.xml`, one
#' row per ink. Every document has the four process inks (cyan, magenta,
#' yellow and black); each spot color used in the document adds an ink, and
#' mixed inks add more. Inks are the plates a document is separated into for
#' printing; use [idml_get_colors()] for the swatches that styles and page
#' items refer to.
#'
#' @inheritParams idml_get_xml
#' @returns A tibble with columns:
#'   - `self`, `name`: Ink identifier and name (without the `$ID/` prefix used
#'     for the built-in process inks).
#'   - `built_in`: Whether the ink is a built-in process ink.
#'   - `ink_type`: `"Normal"`, `"Transparent"`, `"Opaque"`, or
#'     `"OpaqueIgnore"`, as stored.
#'   - `alias_ink_name`: The ink this ink is an alias of, or `NA`.
#'   - `convert_to_process`: Whether the ink is converted to process colors.
#'   - `print_ink`: Whether the ink is printed.
#'   - `angle`, `frequency`, `neutral_density`: Halftone screen angle and
#'     frequency, and neutral density of the ink.
#'   - `trap_order`: The ink's position in the trapping order.
#' @examples
#' path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
#' idml <- read_idml(path)
#'
#' idml_get_inks(idml)
#' @export
idml_get_inks <- function(idml, error_call = caller_env()) {
  validate_idml(idml, error_call = error_call)

  graphic <- idml@contents[["Resources"]][["Graphic.xml"]]
  nodes <- if (is.null(graphic)) {
    empty_nodeset()
  } else {
    xml2::xml_find_all(graphic, "/*/Ink")
  }

  self <- chr_attr(nodes, "Self")
  flag <- function(attr) {
    value <- chr_attr(nodes, attr)
    as.logical(ifelse(is.na(value), NA, value == "true"))
  }
  number <- function(attr) suppressWarnings(as.numeric(chr_attr(nodes, attr)))

  tibble::tibble(
    self = self,
    name = sub("^\\$ID/", "", chr_attr(nodes, "Name")),
    built_in = grepl("^Ink/\\$ID/", self),
    ink_type = chr_attr(nodes, "InkType"),
    alias_ink_name = chr_attr(nodes, "AliasInkName"),
    convert_to_process = flag("ConvertToProcess"),
    print_ink = flag("PrintInk"),
    angle = number("Angle"),
    frequency = number("Frequency"),
    neutral_density = number("NeutralDensity"),
    trap_order = as.integer(number("TrapOrder"))
  )
}
