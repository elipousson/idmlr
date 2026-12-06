color_elements <- c("Color", "Tint", "Gradient", "MixedInk", "MixedInkGroup", "Swatch")

#' Get colors and swatches from an `idml` object
#'
#' [idml_get_colors()] returns the swatches defined in the document, from
#' `Resources/Graphic.xml`: colors, tints, gradients, mixed inks and mixed ink
#' groups, and the built-in `None` swatch. Styles and page items refer to
#' swatches by `self`, e.g. `"Color/Black"`; the `fill_color` and `stroke_color`
#' columns from [idml_get_styles()] and [idml_get_page_items()] match `self`
#' here.
#'
#' Inks and stroke styles are not included; see [idml_get_inks()] and
#' [idml_get_stroke_styles()].
#'
#' @inheritParams idml_get_xml
#' @returns A tibble with a row for each swatch. The main columns are:
#'   - `color_type`: `"color"`, `"tint"`, `"gradient"`, `"mixed_ink"`,
#'     `"mixed_ink_group"`, or `"swatch"`.
#'   - `self`, `name`: Swatch identifier and name.
#'   - `space`, `model`, `color_value`: For colors, the color space (e.g.
#'     `"CMYK"` or `"RGB"`), model (e.g. `"Process"` or `"Spot"`), and the
#'     value as stored (for example `"0 0 0 100"` for CMYK black).
#'   - `hex`: The hex code for colors in the RGB space. `NA` for other spaces:
#'     converting CMYK or LAB to RGB depends on a color profile, so it is not
#'     attempted.
#'
#'   Other attributes stored in the file follow in `snake_case`.
#' @examples
#' path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
#' idml <- read_idml(path)
#'
#' idml_get_colors(idml)
#' @export
idml_get_colors <- function(idml, error_call = caller_env()) {
  graphic_doc <- idml_get_xml(idml, "Resources/Graphic.xml", error_call = error_call)
  xpath <- paste0(
    "/*/*[",
    paste0("self::", color_elements, collapse = " or "),
    "]"
  )
  nodes <- xml2::xml_find_all(graphic_doc, xpath)

  colors <- nodes_to_tibble(
    nodes,
    front = list(
      color_type = snake_case(xml2::xml_name(nodes)),
      self = xml2::xml_attr(nodes, "Self"),
      name = xml2::xml_attr(nodes, "Name")
    ),
    keep = c("self", "name", "color_value", "space", "model")
  )

  colors$hex <- color_hex(colors$space %||% NA_character_, colors$color_value %||% NA_character_)

  colors
}

#' Hex codes for RGB color values ("r g b", each 0-255), `NA` otherwise
#' @noRd
color_hex <- function(space, value) {
  space <- rep_len(space, length(value))
  hex <- rep(NA_character_, length(value))

  for (i in which(space %in% "RGB" & !is.na(value))) {
    channels <- suppressWarnings(as.numeric(strsplit(value[[i]], " ", fixed = TRUE)[[1]]))

    if (length(channels) == 3 && !anyNA(channels)) {
      hex[[i]] <- sprintf("#%02X%02X%02X", round(channels[[1]]), round(channels[[2]]), round(channels[[3]]))
    }
  }

  hex
}
