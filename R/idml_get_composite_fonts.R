#' Get composite fonts from an `idml` object
#'
#' [idml_get_composite_fonts()] returns the composite fonts defined in
#' `Resources/Fonts.xml`. A composite font combines several fonts, each for a
#' set of characters (for example Kanji, Kana, punctuation, or digits), and can
#' be applied to text like a single font. Every document includes the built-in
#' `"[No composite font]"`.
#'
#' The result has one row for each entry of each composite font. Composite
#' fonts with no entries have a single row with `NA` entry columns. Use
#' [idml_get_fonts()] for the ordinary fonts that entries refer to.
#'
#' @inheritParams idml_get_xml
#' @returns A tibble with columns:
#'   - `self`, `name`: Composite font identifier and name (without the `$ID/`
#'     prefix used for built-in names).
#'   - `built_in`: Whether the composite font is built in to InDesign.
#'   - `entry_self`, `entry_name`: Identifier and name of the entry, such as
#'     `"Kanji"` or `"Numbers"`.
#'   - `applied_font`: The font family used for the entry.
#'   - `font_style`: The font style of the entry (such as `"Regular"` or the
#'     abbreviation `"R"` that InDesign stores for some built-in entries).
#'   - `custom_characters`: Characters the entry applies to, for entries that
#'     are defined by a character list (`NA` for the built-in character
#'     classes).
#'   - `relative_size`, `horizontal_scale`, `vertical_scale`, `baseline_shift`:
#'     Size and position adjustments for the entry's characters.
#'   - `scale_option`, `locked`: Whether scaling is applied, and whether the
#'     entry is locked.
#' @examples
#' path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
#' idml <- read_idml(path)
#'
#' idml_get_composite_fonts(idml)
#' @export
idml_get_composite_fonts <- function(idml, error_call = caller_env()) {
  validate_idml(idml, error_call = error_call)

  fonts_doc <- idml@contents[["Resources"]][["Fonts.xml"]]
  composites <- if (is.null(fonts_doc)) {
    list()
  } else {
    as.list(xml2::xml_find_all(fonts_doc, "//CompositeFont"))
  }

  rows <- lapply(composites, function(composite) {
    entries <- as.list(xml2::xml_find_all(composite, "./CompositeFontEntry"))
    if (length(entries) == 0) {
      entries <- list(NULL)
    }

    composite_self <- xml2::xml_attr(composite, "Self")
    composite_name <- xml2::xml_attr(composite, "Name")

    lapply(entries, function(entry) {
      entry_attr <- function(attr) {
        if (is.null(entry)) NA_character_ else xml2::xml_attr(entry, attr)
      }
      applied <- if (is.null(entry)) {
        NA_character_
      } else {
        xml2::xml_text(xml2::xml_find_first(entry, "./Properties/AppliedFont"))
      }

      list(
        self = composite_self,
        name = composite_name,
        entry_self = entry_attr("Self"),
        entry_name = entry_attr("Name"),
        applied_font = applied,
        font_style = entry_attr("FontStyle"),
        custom_characters = entry_attr("CustomCharacters"),
        relative_size = entry_attr("RelativeSize"),
        horizontal_scale = entry_attr("HorizontalScale"),
        vertical_scale = entry_attr("VerticalScale"),
        baseline_shift = entry_attr("BaselineShift"),
        scale_option = entry_attr("ScaleOption"),
        locked = entry_attr("Locked")
      )
    })
  })
  rows <- unlist(rows, recursive = FALSE)

  column <- function(name) {
    as.character(vapply(rows, function(row) row[[name]], character(1)))
  }
  number <- function(name) suppressWarnings(as.numeric(column(name)))
  flag <- function(name) {
    value <- column(name)
    as.logical(ifelse(is.na(value), NA, value == "true"))
  }
  unprefix <- function(x) sub("^\\$ID/", "", x)

  self <- column("self")

  tibble::tibble(
    self = self,
    name = unprefix(column("name")),
    built_in = grepl("^CompositeFont/\\$ID/", self),
    entry_self = column("entry_self"),
    entry_name = unprefix(column("entry_name")),
    applied_font = na_if_empty(column("applied_font")),
    font_style = unprefix(column("font_style")),
    custom_characters = column("custom_characters"),
    relative_size = number("relative_size"),
    horizontal_scale = number("horizontal_scale"),
    vertical_scale = number("vertical_scale"),
    baseline_shift = number("baseline_shift"),
    scale_option = flag("scale_option"),
    locked = flag("locked")
  )
}
