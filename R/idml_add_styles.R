#' Add styles to an `idml` object
#'
#' [idml_add_styles()] creates new styles. It takes a data frame in the form
#' returned by [idml_get_styles()]: one row for each new style, with the
#' columns `style_type` and `name`, and any of the properties to set (such as
#' `point_size` or `applied_font`).
#'
#' - `group` puts the style in a style group, written like the `group` column
#'   of [idml_get_styles()] (nested groups are separated by `" > "`). The group
#'   is created if it does not exist. `NA` or no `group` column means no group.
#' - `based_on` is the `self` of the style to base the new style on. By
#'   default, new styles are based on the built-in default style of their type
#'   (such as `"[No paragraph style]"`), if the document defines it.
#' - Other columns set properties as in [idml_update_styles()]: `NA` leaves a
#'   property to be inherited, and a property can only be set if at least one
#'   style of the type already sets it in the document.
#'
#' The `self` of a new style is made from its group and name, as InDesign does.
#' A style can't have the same group and name as an existing style of the same
#' type. Names can't contain `":"` or `"%"`. TOC styles can't be added.
#'
#' The original `idml` object is not changed.
#'
#' @inheritParams idml_update_styles
#' @param styles A data frame with a row for each new style and the columns
#'   `style_type` and `name`, and optionally `group`, `based_on` and the
#'   properties to set.
#' @returns A new `idml` object.
#' @examples
#' path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
#' idml <- read_idml(path)
#'
#' new <- data.frame(
#'   style_type = "paragraph",
#'   name = "Caption",
#'   group = "Added",
#'   point_size = 8
#' )
#' idml <- idml_add_styles(idml, new)
#' @export
idml_add_styles <- function(idml, styles, error_call = caller_env()) {
  validate_idml(idml, error_call = error_call)

  if (!is.data.frame(styles) || !all(c("style_type", "name") %in% names(styles))) {
    cli_abort(
      "{.arg styles} must be a data frame with {.field style_type} and {.field name} columns.",
      call = error_call
    )
  }

  addable <- setdiff(names(style_elements), "toc")
  type <- as.character(styles$style_type)
  if (anyNA(type) || !all(type %in% addable)) {
    cli_abort(
      "{.field style_type} must be one of {.or {.val {addable}}}.",
      call = error_call
    )
  }

  name <- as.character(styles$name)
  if (anyNA(name) || any(!nzchar(name)) || any(grepl("[:%]", name))) {
    cli_abort(
      "{.field name} must be non-empty with no {.val :} or {.val %}.",
      call = error_call
    )
  }

  group <- if ("group" %in% names(styles)) as.character(styles$group) else rep(NA_character_, length(name))
  if (any(grepl("[:%]", group)) || any(!is.na(group) & !nzchar(trimws(group)))) {
    cli_abort(
      "{.field group} must be {.code NA} or group names separated by {.val  > }, with no {.val :} or {.val %}.",
      call = error_call
    )
  }

  skip <- c("style_type", "name", "group", "self", "is_default", "properties")
  columns <- setdiff(names(styles), skip)
  list_columns <- columns[vapply(styles[columns], is.list, logical(1))]
  if (length(list_columns) > 0) {
    cli_abort("Can't add list columns: {.field {list_columns}}.", call = error_call)
  }

  path <- gsub(" > ", ":", group, fixed = TRUE)
  full_name <- ifelse(is.na(path), name, paste0(path, ":", name))
  self <- paste0(style_elements[type], "/", gsub(":", "%3a", full_name, fixed = TRUE))

  doc <- xml2::read_xml(as.character(idml@contents[["Resources"]][["Styles.xml"]]))
  existing <- xml2::xml_find_all(
    doc, paste(sprintf("//%s", style_elements), collapse = "|")
  )
  existing_self <- xml2::xml_attr(existing, "Self")

  taken <- self %in% existing_self | duplicated(self)
  if (any(taken)) {
    cli_abort(
      "Can't add styles that already exist: {.val {self[taken]}}.",
      call = error_call
    )
  }

  peers_by_type <- lapply(
    stats::setNames(nm = addable),
    function(x) {
      nodes <- existing[xml2::xml_name(existing) == style_elements[[x]]]
      lapply(as.list(nodes), style_slots)
    }
  )

  for (i in seq_along(self)) {
    node <- add_style_node(doc, type[[i]], self[[i]], full_name[[i]], path[[i]])
    slots <- list()

    values <- lapply(stats::setNames(nm = columns), function(column) cell_text(styles[[column]][[i]]))

    if (is.na(values[["based_on"]] %||% NA_character_)) {
      default <- default_styles[[type[[i]]]]
      if (default %in% existing_self) {
        values[["based_on"]] <- default
      }
    }

    for (column in names(values)) {
      if (!is.na(values[[column]])) {
        update_style_value(
          node, slots, column, values[[column]], type[[i]],
          peers = peers_by_type[[type[[i]]]], self = self[[i]], error_call = error_call
        )
        slots <- style_slots(node)
      }
    }
  }

  idml@contents[["Resources"]][["Styles.xml"]] <- doc
  validate_idml(idml, error_call = error_call)

  idml
}

#' Add an empty style node to its group (created as needed)
#' @noRd
add_style_node <- function(doc, type, self, full_name, group_path) {
  parent <- xml2::xml_find_first(doc, sprintf("//%s", style_root_elements[[type]]))

  if (inherits(parent, "xml_missing")) {
    cli_abort("The document has no {.field {style_root_elements[[type]]}}.")
  }

  if (!is.na(group_path)) {
    parts <- strsplit(group_path, ":", fixed = TRUE)[[1]]
    for (i in seq_along(parts)) {
      parent <- find_or_add_group(parent, type, paste(parts[seq_len(i)], collapse = ":"))
    }
  }

  xml2::xml_add_child(parent, style_elements[[type]], Self = self, Name = full_name)
}
