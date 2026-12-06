#' Get style properties from an `idml` object in long format
#'
#' [idml_get_style_properties()] returns the simple (non-list) properties of
#' styles as a data frame with one row per style and property. This format is
#' easier to filter, compare, and group than the wide data frame returned by
#' [idml_get_styles()]. Properties that are lists (such as tab lists or GREP
#' styles) are not included; get them from the `properties` column of
#' [idml_get_styles()].
#'
#' @section Explicit and resolved values:
#' IDML files store only the properties that a style sets itself, and a style
#' inherits everything else from the style it is based on (see `based_on` in
#' [idml_get_styles()]).
#'
#' - `values = "explicit"` returns only the properties each style sets itself.
#' - `values = "resolved"` returns every property that applies to the style,
#'   following the chain of `based_on` styles. The `defined_in` column shows the
#'   style that sets each value.
#'
#' @inheritParams idml_get_styles
#' @param values Which property values to return: `"explicit"` (default) or
#'   `"resolved"`.
#' @returns A tibble with columns:
#'   - `style_type`, `self`: The type and unique identifier of the style.
#'   - `property`: The property name, in the same `snake_case` form as the
#'     column names of [idml_get_styles()].
#'   - `value`: The value, as a string exactly as stored in the IDML file.
#'   - `property_group`: The pane of the InDesign style dialog the property is
#'     shown in, e.g. `"Basic character formats"` or `"Paragraph rules"`.
#'     Properties not in a known pane have the group `"Other"`.
#'   - `defined_in`: The `self` of the style that sets the value. This is
#'     always `self` when `values = "explicit"`.
#' @examples
#' path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
#' idml <- read_idml(path)
#'
#' idml_get_style_properties(idml, type = "paragraph")
#' idml_get_style_properties(idml, type = "paragraph", values = "resolved")
#' @export
idml_get_style_properties <- function(idml,
                                      type = c(
                                        "paragraph", "character", "object",
                                        "table", "cell", "toc"
                                      ),
                                      values = c("explicit", "resolved"),
                                      error_call = caller_env()) {
  type <- arg_match(type, multiple = TRUE, error_call = error_call)
  values <- arg_match(values, error_call = error_call)

  styles_doc <- idml_get_xml(idml, "Resources/Styles.xml", error_call = error_call)

  rows <- unlist(
    lapply(type, function(x) style_rows(styles_doc, x)),
    recursive = FALSE
  )

  explicit <- style_explicit_properties(rows)

  if (values == "resolved") {
    explicit <- style_resolve_properties(explicit, rows)
  }

  properties <- vctrs::vec_rbind(!!!explicit)

  if (nrow(properties) == 0) {
    properties <- data.frame(
      style_type = character(),
      self = character(),
      property = character(),
      value = character(),
      defined_in = character(),
      stringsAsFactors = FALSE
    )
  }

  properties$property_group <- style_property_group(properties$property)

  tibble::as_tibble(properties[c(
    "style_type", "self", "property", "value", "property_group", "defined_in"
  )])
}

#' Explicit simple properties, as a list of data frames with one per style
#' @noRd
style_explicit_properties <- function(rows) {
  core <- c("style_type", "self", "name", "group", "based_on", "is_default", "properties")

  lapply(rows, function(row) {
    values <- row[setdiff(names(row), core)]
    values <- vapply(values, as.character, character(1))

    data.frame(
      style_type = rep(row[["style_type"]], length(values)),
      self = rep(row[["self"]], length(values)),
      property = names(values),
      value = unname(values),
      defined_in = rep(row[["self"]], length(values)),
      stringsAsFactors = FALSE
    )
  })
}

#' Fill in inherited properties by following `based_on`
#' @noRd
style_resolve_properties <- function(explicit, rows) {
  selves <- vapply(rows, `[[`, character(1), "self")
  based_on <- vapply(rows, function(row) row[["based_on"]] %||% NA_character_, character(1))
  types <- vapply(rows, `[[`, character(1), "style_type")
  names(explicit) <- selves
  names(based_on) <- selves
  names(types) <- selves

  resolved <- list()

  resolve <- function(self, seen = character()) {
    if (!is.null(resolved[[self]])) {
      return(resolved[[self]])
    }

    own <- explicit[[self]]
    parent <- based_on[[self]]

    # A missing parent or a cycle ends the chain
    if (!is.na(parent) && parent %in% selves && !(parent %in% c(seen, self))) {
      inherited <- resolve(parent, c(seen, self))
      inherited <- inherited[!(inherited$property %in% own$property), , drop = FALSE]
      inherited$style_type <- rep(types[[self]], nrow(inherited))
      inherited$self <- rep(self, nrow(inherited))
      result <- vctrs::vec_rbind(own, inherited)
    } else {
      result <- own
    }

    resolved[[self]] <<- result
    result
  }

  lapply(selves, resolve)
}
