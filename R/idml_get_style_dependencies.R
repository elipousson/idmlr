reference_prefixes <- c(
  ParagraphStyle = "paragraph",
  CharacterStyle = "character",
  ObjectStyle = "object",
  TableStyle = "table",
  CellStyle = "cell",
  TOCStyle = "toc",
  StrokeStyle = "stroke",
  Color = "color",
  Gradient = "gradient",
  Tint = "tint",
  Swatch = "swatch",
  MixedInkGroup = "mixed_ink_group",
  MixedInk = "mixed_ink"
)

#' Get the references between styles and other resources
#'
#' [idml_get_style_dependencies()] lists what each style refers to: the style
#' it is based on, its next style, character styles used for bullets, nested
#' styles and drop caps, the cell styles of a table style, the paragraph styles
#' of a TOC style, and the colors, gradients, tints and stroke styles it uses.
#' It is the information to check before a style is deleted or renamed: the
#' rows where `target` is the style are everything in `Resources/Styles.xml`
#' that depends on it.
#'
#' References are found by looking for values in the style definitions that
#' have the form of an identifier of another resource (for example
#' `"ParagraphStyle/Body"` or `"Color/Black"`), so relations that are added in
#' newer versions of InDesign are included without any change.
#'
#' Applications of a style in text, on page items, and in tables are not
#' included here; use [idml_count_style_usage()] for those. Fonts are referred
#' to by name rather than identifier, so they are not included (see the
#' `applied_font` column of [idml_get_styles()]).
#'
#' @inheritParams idml_get_styles
#' @param type Types of style to return the references of. Defaults to all
#'   types.
#' @returns A tibble with one row for each distinct reference and columns:
#'   - `source_type`, `source`, `source_name`: The style that holds the
#'     reference: its type (as in [idml_get_styles()]), `self`, and `name`.
#'   - `relation`: The property that holds the reference in `snake_case`, such
#'     as `based_on`, `next_style`, `applied_character_style`, `fill_color`,
#'     or `format_style`.
#'   - `target_type`: The kind of resource referred to: a style type
#'     (`"paragraph"`, `"character"`, `"object"`, `"table"`, `"cell"`, `"toc"`),
#'     or `"stroke"`, `"color"`, `"gradient"`, `"tint"`, `"swatch"`,
#'     `"mixed_ink_group"`, or `"mixed_ink"`.
#'   - `target`: The `self` value of the resource.
#'   - `target_defined`: `FALSE` if the resource is not defined in
#'     `Resources/Styles.xml` or `Resources/Graphic.xml`, which means a broken
#'     reference.
#' @examples
#' path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
#' idml <- read_idml(path)
#'
#' idml_get_style_dependencies(idml)
#' @export
idml_get_style_dependencies <- function(idml,
                                        type = c(
                                          "paragraph", "character", "object",
                                          "table", "cell", "toc"
                                        ),
                                        error_call = caller_env()) {
  type <- arg_match(type, multiple = TRUE, error_call = error_call)
  validate_idml(idml, error_call = error_call)

  styles_doc <- idml@contents[["Resources"]][["Styles.xml"]]
  if (is.null(styles_doc)) {
    return(empty_style_dependencies())
  }

  style_test <- paste(
    sprintf("self::%s", style_elements),
    collapse = " or "
  )
  source_xpath <- sprintf("ancestor-or-self::*[%s][1]", style_test)

  prefix_test <- paste(
    sprintf("starts-with(., '%s/')", names(reference_prefixes)),
    collapse = " or "
  )

  # Attribute values and the text of elements with no child elements
  attrs <- xml2::xml_find_all(
    styles_doc,
    sprintf(
      "//*[%s]/descendant-or-self::*/@*[local-name() != 'Self'][%s]",
      style_test, prefix_test
    )
  )
  leaves <- xml2::xml_find_all(
    styles_doc,
    sprintf(
      "//*[%s]//*[not(*)][%s or (self::BasedOn and starts-with(., '$ID/'))]",
      style_test, prefix_test
    )
  )

  holder <- function(nodes) {
    # An attribute's element is found from the attribute itself
    xml2::xml_find_first(nodes, source_xpath)
  }

  parts <- list(
    list(nodes = attrs, relation = xml2::xml_name(attrs), value = xml2::xml_text(attrs)),
    list(nodes = leaves, relation = xml2::xml_name(leaves), value = xml2::xml_text(leaves))
  )

  rows <- lapply(parts, function(part) {
    if (length(part$nodes) == 0) {
      return(NULL)
    }
    source <- holder(part$nodes)
    data.frame(
      source_type = names(style_elements)[match(xml2::xml_name(source), style_elements)],
      source = xml2::xml_attr(source, "Self"),
      relation = snake_case(part$relation),
      target = trimws(part$value),
      stringsAsFactors = FALSE
    )
  })
  rows <- vctrs::vec_rbind(!!!rows)

  if (nrow(rows) == 0) {
    return(empty_style_dependencies())
  }

  rows <- rows[!is.na(rows$source), , drop = FALSE]
  rows <- rows[rows$source_type %in% type, , drop = FALSE]

  # Built-in base styles are stored without the type prefix
  bare <- rows$relation == "based_on" & startsWith(rows$target, "$ID/")
  rows$target[bare] <- paste0(
    style_elements[rows$source_type[bare]], "/", rows$target[bare]
  )

  rows$target_type <- unname(reference_prefixes[sub("/.*$", "", rows$target)])
  rows <- unique(rows)

  defined <- defined_resources(idml)
  names_by_self <- style_names(styles_doc)

  tibble::tibble(
    source_type = rows$source_type,
    source = rows$source,
    source_name = unname(names_by_self[rows$source]),
    relation = rows$relation,
    target_type = rows$target_type,
    target = rows$target,
    target_defined = rows$target %in% defined
  )
}

#' Identifiers of everything defined in Styles.xml and Graphic.xml
#' @noRd
defined_resources <- function(idml) {
  selves <- lapply(
    list(
      idml@contents[["Resources"]][["Styles.xml"]],
      idml@contents[["Resources"]][["Graphic.xml"]]
    ),
    function(doc) {
      if (is.null(doc)) character() else xml2::xml_attr(xml2::xml_find_all(doc, "//*[@Self]"), "Self")
    }
  )

  unique(unlist(selves))
}

#' Names of the styles in Styles.xml, named by `self`
#' @noRd
style_names <- function(styles_doc) {
  nodes <- xml2::xml_find_all(
    styles_doc,
    paste(sprintf("//%s", style_elements), collapse = "|")
  )
  stats::setNames(xml2::xml_attr(nodes, "Name"), xml2::xml_attr(nodes, "Self"))
}

empty_style_dependencies <- function() {
  tibble::tibble(
    source_type = character(),
    source = character(),
    source_name = character(),
    relation = character(),
    target_type = character(),
    target = character(),
    target_defined = logical()
  )
}
