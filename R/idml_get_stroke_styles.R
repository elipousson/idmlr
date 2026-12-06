#' Get stroke styles from an `idml` object
#'
#' [idml_get_stroke_styles()] returns the stroke styles (the line types in
#' InDesign's Stroke panel) defined in `Resources/Graphic.xml`. Page items and
#' object, paragraph rule and other styles refer to a stroke style by `self`
#' (for example in a `StrokeType` attribute).
#'
#' Every document includes the built-in stroke styles (such as `"Solid"` and
#' `"Dashed"`, with `built_in = TRUE`). Custom stroke styles are dashed,
#' dotted, or striped, and have a `pattern`.
#'
#' @inheritParams idml_get_xml
#' @returns A tibble with columns:
#'   - `self`, `name`: Stroke style identifier and name (without the `$ID/`
#'     prefix used for built-in styles).
#'   - `type`: `"preset"` (built-in, no further definition in the file),
#'     `"dashed"`, `"dotted"`, or `"striped"`.
#'   - `built_in`: Whether the style is built in to InDesign.
#'   - `pattern`: A list-column holding the numbers that define a custom style:
#'     dash and gap lengths for dashed styles (`DashArray`), the dot array for
#'     dotted styles, or the stripe array for striped styles. `NULL` otherwise.
#'   - `corner_adjustment`, `end_cap`: Corner and end cap settings of dashed
#'     and dotted styles (`NA` if not set).
#'   - `n_page_items`: Number of elements in spreads, parent pages, and stories
#'     that use the style.
#'   - `n_styles`: Number of styles in `Resources/Styles.xml` that use it.
#' @examples
#' path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
#' idml <- read_idml(path)
#'
#' idml_get_stroke_styles(idml)
#' @export
idml_get_stroke_styles <- function(idml, error_call = caller_env()) {
  validate_idml(idml, error_call = error_call)

  graphic <- idml@contents[["Resources"]][["Graphic.xml"]]
  nodes <- if (is.null(graphic)) {
    list()
  } else {
    as.list(xml2::xml_find_all(
      graphic,
      "/*/*[local-name() = 'StrokeStyle' or local-name() = 'DashedStrokeStyle' or local-name() = 'DottedStrokeStyle' or local-name() = 'StripedStrokeStyle']"
    ))
  }

  if (length(nodes) == 0) {
    return(empty_stroke_styles())
  }

  element <- vapply(nodes, xml2::xml_name, character(1))
  attr <- function(name) {
    vapply(nodes, function(node) xml2::xml_attr(node, name), character(1))
  }
  self <- attr("Self")

  type <- unname(c(
    StrokeStyle = "preset",
    DashedStrokeStyle = "dashed",
    DottedStrokeStyle = "dotted",
    StripedStrokeStyle = "striped"
  )[element])

  pattern <- lapply(seq_along(nodes), function(i) {
    name <- c(
      DashedStrokeStyle = "DashArray",
      DottedStrokeStyle = "DotArray",
      StripedStrokeStyle = "StripeArray"
    )[element[[i]]]

    if (is.na(name)) {
      return(NULL)
    }

    value <- xml2::xml_attr(nodes[[i]], name)

    if (is.na(value) || !nzchar(value)) {
      return(NULL)
    }

    as.numeric(strsplit(value, " ", fixed = TRUE)[[1]])
  })

  tibble::tibble(
    self = self,
    name = sub("^\\$ID/", "", attr("Name")),
    type = type,
    built_in = grepl("^StrokeStyle/\\$ID/", self),
    pattern = pattern,
    corner_adjustment = attr("StrokeCornerAdjustment"),
    end_cap = attr("EndCap"),
    n_page_items = stroke_type_counts(
      self,
      c(idml@contents[["Spreads"]], idml@contents[["MasterSpreads"]], idml@contents[["Stories"]]),
      "//@StrokeType"
    ),
    n_styles = stroke_type_counts(
      self,
      idml@contents[["Resources"]][c("Styles.xml")],
      "//@StrokeType | //StrokeType"
    )
  )
}

#' Count how often each stroke style `self` is referenced
#' @noRd
stroke_type_counts <- function(self, docs, xpath) {
  docs <- docs[!vapply(docs, is.null, logical(1))]
  used <- unlist(lapply(docs, function(doc) {
    xml2::xml_text(xml2::xml_find_all(doc, xpath))
  }), use.names = FALSE)

  as.integer(vapply(self, function(id) sum(used == id), numeric(1), USE.NAMES = FALSE))
}

empty_stroke_styles <- function() {
  tibble::tibble(
    self = character(),
    name = character(),
    type = character(),
    built_in = logical(),
    pattern = list(),
    corner_adjustment = character(),
    end_cap = character(),
    n_page_items = integer(),
    n_styles = integer()
  )
}
