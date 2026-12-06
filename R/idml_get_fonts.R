#' Get fonts from an `idml` object
#'
#' [idml_get_fonts()] returns the fonts listed in the document, one row per
#' font, from `Resources/Fonts.xml`.
#'
#' Styles refer to fonts by family and style name. The `applied_font` column
#' from [idml_get_styles()] matches `family` here. The style's `font_style` may
#' not match `font_style` exactly: it is `NA` when the style inherits it (use
#' `idml_get_style_properties(values = "resolved")` to fill it in), and some
#' stored names (such as `"Regular Italic"`) are not listed in the file.
#'
#' Use `status` to find fonts that aren't installed, which InDesign reports
#' as `"Installed"`, `"Substituted"`, and so on.
#'
#' @inheritParams idml_get_xml
#' @returns A tibble with a row for each font. The main columns are `self`,
#'   `family`, `font_style`, `name`, `postscript_name`, `full_name`, `font_type`,
#'   and `status`. Other attributes stored in the file, such as `version` and
#'   `writing_script`, follow in `snake_case`.
#'
#'   Composite fonts are not included; see [idml_get_composite_fonts()].
#' @examples
#' path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
#' idml <- read_idml(path)
#'
#' idml_get_fonts(idml)
#' @export
idml_get_fonts <- function(idml, error_call = caller_env()) {
  fonts_doc <- idml_get_xml(idml, "Resources/Fonts.xml", error_call = error_call)
  nodes <- xml2::xml_find_all(fonts_doc, "//FontFamily/Font")

  fonts <- nodes_to_tibble(
    nodes,
    front = list(
      self = xml2::xml_attr(nodes, "Self"),
      family = xml2::xml_attr(nodes, "FontFamily"),
      font_style = xml2::xml_attr(nodes, "FontStyleName"),
      name = xml2::xml_attr(nodes, "Name")
    ),
    keep = c(
      "self", "name", "font_family", "font_style_name", "post_script_name",
      "full_name", "full_name_native", "font_style_name_native", "version"
    )
  )

  fonts <- fonts[setdiff(names(fonts), c("font_family", "font_style_name"))]
  names(fonts)[names(fonts) == "post_script_name"] <- "postscript_name"

  main <- c("self", "family", "font_style", "name", "postscript_name", "full_name", "font_type", "status")
  fonts[c(intersect(main, names(fonts)), setdiff(names(fonts), main))]
}
