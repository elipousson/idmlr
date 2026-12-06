#' Update styles in an `idml` object
#'
#' [idml_update_styles()] changes the definitions of existing styles. It takes
#' a data frame in the form returned by [idml_get_styles()]: edit the values
#' you want to change and pass the rows back. Only the values that differ from
#' the current definition are changed, so you can pass whole rows or only the
#' `self` column plus the columns you want to change. Like
#' [dplyr::rows_update()], styles are matched on `self`.
#'
#' `NA` means inherited (see [idml_get_styles()]), so setting a value to `NA`
#' removes the property from the style.
#'
#' A property that the style does not set yet is added in the same way as the
#' other styles of that type store it (as an attribute or as an element in
#' `Properties`). This only works for properties that at least one style of
#' the type already sets; otherwise it is an error. Only simple values can be
#' updated: the `properties` list-column is ignored, and tab lists, nested styles
#' and other values that are lists.
#'
#' Renaming or moving a style needs the references to it to be updated, so
#' changing `name`, `group`, `style_type`, `is_default`, or `self` is an error.
#' Changing `based_on` is allowed, but does not check for loops; see
#' [idml_get_style_dependencies()].
#'
#' The original `idml` object is not changed.
#'
#' @inheritParams idml_get_xml
#' @param styles A data frame with a `self` column and the columns to update.
#' @returns A new `idml` object.
#' @examples
#' path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
#' idml <- read_idml(path)
#'
#' styles <- idml_get_styles(idml, type = "paragraph")
#' styles$point_size[styles$name == "Body"] <- 11
#' updated <- idml_update_styles(idml, styles)
#' @export
idml_update_styles <- function(idml, styles, error_call = caller_env()) {
  validate_idml(idml, error_call = error_call)

  if (!is.data.frame(styles) || !"self" %in% names(styles)) {
    cli_abort(
      "{.arg styles} must be a data frame with a {.field self} column.",
      call = error_call
    )
  }

  current <- idml_get_styles(idml, error_call = error_call)
  position <- match(styles$self, current$self)

  if (anyNA(position)) {
    cli_abort(
      "Can't find {cli::qty(sum(is.na(position)))}style{?s} to update:
       {.val {styles$self[is.na(position)]}}.",
      call = error_call
    )
  }

  if (anyDuplicated(styles$self)) {
    cli_abort("{.arg styles} must have one row for each style.", call = error_call)
  }

  fixed <- c("style_type", "name", "group", "is_default")
  for (column in intersect(fixed, names(styles))) {
    if (!identical(cell_text(styles[[column]]), cell_text(current[[column]][position]))) {
      cli_abort(
        c(
          "Can't change {.field {column}} with {.fn idml_update_styles}.",
          "i" = "Renaming and moving styles is not supported yet."
        ),
        call = error_call
      )
    }
  }

  columns <- setdiff(names(styles), c("self", fixed, "properties"))
  list_columns <- columns[vapply(styles[columns], is.list, logical(1))]
  if (length(list_columns) > 0) {
    cli_abort(
      "Can't update list columns: {.field {list_columns}}.",
      call = error_call
    )
  }

  # Nodes belong to the part, so work on a copy to leave `idml` unchanged
  part <- idml@contents[["Resources"]][["Styles.xml"]]
  doc <- xml2::read_xml(as.character(part))

  type_xpath <- paste(sprintf("//%s", style_elements), collapse = "|")
  nodes <- xml2::xml_find_all(doc, type_xpath)
  nodes <- stats::setNames(as.list(nodes), xml2::xml_attr(nodes, "Self"))

  slots <- lapply(nodes, style_slots)

  for (i in seq_along(position)) {
    self <- styles$self[[i]]
    type <- current$style_type[[position[[i]]]]

    for (column in columns) {
      new <- cell_text(styles[[column]][[i]])
      old <- if (column %in% names(current)) cell_text(current[[column]][[position[[i]]]]) else NA_character_

      if (!identical(new, old)) {
        update_style_value(
          nodes[[self]], slots[[self]], column, new, type,
          peers = slots[names(slots) %in% current$self[current$style_type == type]],
          self = self, error_call = error_call
        )
      }
    }
  }

  idml@contents[["Resources"]][["Styles.xml"]] <- doc
  validate_idml(idml, error_call = error_call)

  idml
}

#' A single value as the text stored in the file; `NA` stays `NA`
#' @noRd
cell_text <- function(x) {
  if (is.logical(x)) {
    return(ifelse(is.na(x), NA_character_, tolower(as.character(x))))
  }
  if (is.numeric(x)) {
    return(ifelse(is.na(x), NA_character_, format(x, scientific = FALSE, digits = 15, trim = TRUE)))
  }

  as.character(x)
}

#' Where each column of `idml_get_styles()` is stored in a style node
#'
#' Mirrors `style_fields()`. Returns a list with one element per column:
#' `kind` ("attribute", "property", or "option") and the `node` holding it
#' (the style node, the property element, or the option element) and `attr`.
#' @noRd
style_slots <- function(node) {
  slots <- list()
  attrs <- xml2::xml_attrs(node)

  for (name in setdiff(names(attrs), c("Self", "Name"))) {
    slots[[snake_case(name)]] <- list(kind = "attribute", node = node, attr = name)
  }

  for (child in xml2::xml_children(node)) {
    child_name <- xml2::xml_name(child)

    if (child_name == "Properties") {
      for (property in xml2::xml_children(child)) {
        property_name <- xml2::xml_name(property)
        if (property_name == "BasedOn") {
          slots[["based_on"]] <- list(kind = "property", node = property, name = property_name)
        } else if (is_simple_property(property)) {
          slots[[snake_case(property_name)]] <- list(kind = "property", node = property, name = property_name)
        }
      }
    } else if (is_option_element(child, node)) {
      for (name in names(xml2::xml_attrs(child))) {
        slots[[snake_case(paste(child_name, name))]] <- list(
          kind = "option", node = child, attr = name
        )
      }
    }
  }

  slots
}

#' Set, add, or remove one value of one style
#' @noRd
update_style_value <- function(node, slots, column, value, type, peers, self, error_call) {
  slot <- slots[[column]]

  if (column == "based_on" && !is.na(value)) {
    prefix <- paste0(style_elements[[type]], "/")
    value <- if (startsWith(value, paste0(prefix, "$ID/"))) substring(value, nchar(prefix) + 1L) else value
  }

  if (is.null(slot)) {
    if (is.na(value)) {
      return(invisible())
    }
    slot <- new_slot(node, column, peers, self, error_call)
  }

  if (slot$kind %in% c("attribute", "option")) {
    xml2::xml_set_attr(slot$node, slot$attr, if (is.na(value)) NULL else value)
    return(invisible())
  }

  if (is.na(value)) {
    xml2::xml_remove(slot$node)
    return(invisible())
  }

  xml2::xml_text(slot$node) <- value
  xml2::xml_set_attr(
    slot$node, "type",
    property_type(value, xml2::xml_attr(slot$node, "type"), column)
  )
}

#' Create the place for a property the style does not set, like its peers do
#' @noRd
new_slot <- function(node, column, peers, self, error_call) {
  analog <- NULL
  for (peer in peers) {
    if (!is.null(peer[[column]])) {
      analog <- peer[[column]]
      break
    }
  }

  if (is.null(analog) && column == "based_on") {
    analog <- list(kind = "property", node = xml2::read_xml("<BasedOn type=\"object\"/>"))
  }

  if (is.null(analog)) {
    cli_abort(
      c(
        "Can't add {.field {column}} to {.val {self}}.",
        "i" = "No style of this type sets it, so it is not known how to store it."
      ),
      call = error_call
    )
  }

  if (analog$kind == "attribute") {
    return(list(kind = "attribute", node = node, attr = analog$attr))
  }

  if (analog$kind == "option") {
    option <- xml2::xml_find_first(node, paste0("./", xml2::xml_name(analog$node)))
    if (inherits(option, "xml_missing")) {
      option <- xml2::xml_add_child(node, xml2::xml_name(analog$node))
    }
    return(list(kind = "option", node = option, attr = analog$attr))
  }

  properties <- xml2::xml_find_first(node, "./Properties")
  if (inherits(properties, "xml_missing")) {
    properties <- xml2::xml_add_child(node, "Properties", .where = 0)
  }
  property <- xml2::xml_add_child(properties, xml2::xml_name(analog$node))
  xml2::xml_set_attr(property, "type", xml2::xml_attr(analog$node, "type"))

  list(kind = "property", node = property)
}

#' The `type` attribute of a property element for a new value
#' @noRd
property_type <- function(value, type, column) {
  numeric_types <- c("unit", "double", "long", "short")
  numeric_value <- !is.na(suppressWarnings(as.numeric(value)))

  if (column == "based_on") {
    return(if (startsWith(value, "$ID/")) "string" else "object")
  }

  if (is.na(type)) {
    return(if (numeric_value) "unit" else "string")
  }

  if (type %in% numeric_types && !numeric_value) {
    return("enumeration")
  }

  if (type == "enumeration" && numeric_value) {
    return("unit")
  }

  type
}
