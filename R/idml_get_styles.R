style_elements <- c(
  paragraph = "ParagraphStyle",
  character = "CharacterStyle",
  object = "ObjectStyle",
  table = "TableStyle",
  cell = "CellStyle",
  toc = "TOCStyle"
)

style_root_elements <- c(
  paragraph = "RootParagraphStyleGroup",
  character = "RootCharacterStyleGroup",
  object = "RootObjectStyleGroup",
  table = "RootTableStyleGroup",
  cell = "RootCellStyleGroup",
  toc = NA_character_
)

#' Get styles from an `idml` object
#'
#' [idml_get_styles()] returns the paragraph, character, object, table, cell,
#' and table of contents (TOC) styles defined in an `idml` object as a data
#' frame with one row per style.
#'
#' @section Explicit values:
#' IDML files store only the properties that a style sets itself. A property
#' that is `NA` is inherited from the style named in `based_on`, ultimately from
#' the built-in root style for that type (for example
#' `"ParagraphStyle/$ID/[No paragraph style]"`), not unset.
#'
#' @section Columns:
#' - `style_type`: One of the values of `type`.
#' - `self`: The style's unique identifier. This is the value used to refer to
#'   the style from stories, other styles, and pages. Spaces and colons are kept
#'   as stored, except that colons in group paths are encoded as `%3a`.
#' - `name`: The style name without its group.
#' - `group`: Path of the style group containing the style, with nested groups
#'   separated by `" > "`. `NA` for styles that are not in a group.
#' - `based_on`: The `self` value of the style this style is based on, so it can
#'   be joined to `self`. `NA` for built-in root styles.
#' - `is_default`: `TRUE` for built-in styles (those with `$ID/` in `self`).
#' - Attributes of the style and properties stored as simple child elements
#'   (such as `applied_font` and `leading`), converted from `CamelCase` to
#'   `snake_case` column names. Columns where every value is `"true"`/`"false"`
#'   are logical and columns where every value is a number are numeric; others
#'   are character.
#' - For object styles, options stored in a single child element (such as
#'   `TextFramePreference`) are included with the element name as a prefix, for
#'   example `text_frame_preference_vertical_justification`.
#' - `properties`: A list-column with the properties that are not simple values
#'   (such as `tab_list`, `all_nested_styles`, or `TOCStyleEntry` elements) as
#'   a named list for each style.
#'
#' @inheritParams idml_get_xml
#' @param type Types of style to return. Defaults to all types.
#' @returns A tibble.
#' @examples
#' path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
#' idml <- read_idml(path)
#'
#' idml_get_styles(idml)
#' idml_get_styles(idml, type = "paragraph")
#' @export
idml_get_styles <- function(idml,
                            type = c(
                              "paragraph", "character", "object", "table",
                              "cell", "toc"
                            ),
                            error_call = caller_env()) {
  type <- arg_match(type, multiple = TRUE, error_call = error_call)

  styles_doc <- idml_get_xml(idml, "Resources/Styles.xml", error_call = error_call)

  rows <- unlist(
    lapply(type, function(x) style_rows(styles_doc, x)),
    recursive = FALSE
  )

  styles_from_rows(rows)
}

#' One list of fields for each style of one type
#' @noRd
style_rows <- function(styles_doc, type) {
  if (type == "toc") {
    xpath <- ".//TOCStyle"
  } else {
    xpath <- sprintf(
      ".//%s//%s",
      style_root_elements[[type]],
      style_elements[[type]]
    )
  }

  nodes <- xml2::xml_find_all(styles_doc, xpath)

  lapply(nodes, style_fields, type = type)
}

#' Convert one style node to a list of fields
#'
#' Simple values are strings. `properties` is a list.
#' @noRd
style_fields <- function(node, type) {
  attrs <- xml2::xml_attrs(node)

  self <- attrs[["Self"]]
  full_name <- attrs[["Name"]]
  group_path <- style_group_path(node)

  fields <- list(
    style_type = type,
    self = self,
    name = strip_group_prefix(full_name, group_path),
    group = gsub(":", " > ", group_path, fixed = TRUE),
    based_on = NA_character_,
    is_default = grepl("$ID/", self, fixed = TRUE)
  )

  attr_fields <- as.list(attrs[setdiff(names(attrs), c("Self", "Name"))])
  names(attr_fields) <- snake_case(names(attr_fields))

  properties <- list()

  for (child in xml2::xml_children(node)) {
    child_name <- xml2::xml_name(child)

    if (child_name == "Properties") {
      for (property in xml2::xml_children(child)) {
        property_name <- xml2::xml_name(property)

        if (property_name == "BasedOn") {
          fields[["based_on"]] <- style_reference(xml2::xml_text(property), type)
        } else if (is_simple_property(property)) {
          attr_fields[[snake_case(property_name)]] <- xml2::xml_text(property)
        } else {
          properties[[snake_case(property_name)]] <- property_value(property)
        }
      }
    } else if (is_option_element(child, node)) {
      option_attrs <- as.list(xml2::xml_attrs(child))
      names(option_attrs) <- snake_case(paste(child_name, names(option_attrs)))
      attr_fields <- c(attr_fields, option_attrs)
    } else {
      key <- snake_case(child_name)
      properties[[key]] <- c(properties[[key]], list(property_value(child)))
    }
  }

  c(fields, attr_fields, list(properties = list(properties)))
}

#' Built-in styles are referenced without their type, e.g. "$ID/[No paragraph
#' style]", but identified with it in `Self`, e.g. "ParagraphStyle/$ID/[No
#' paragraph style]". Add the type so that references can be joined to `Self`.
#' @noRd
style_reference <- function(reference, type) {
  if (startsWith(reference, "$ID/")) {
    paste0(style_elements[[type]], "/", reference)
  } else {
    reference
  }
}

#' Path of the innermost style group that contains a style
#'
#' InDesign stores the full path in a group's `Name` (e.g. "Heads:Sub" for the
#' group "Sub" inside the group "Heads"), so only the innermost group is needed.
#' Returns `NA` for styles that are not in a group.
#' @noRd
style_group_path <- function(node) {
  groups <- xml2::xml_find_all(
    node,
    "ancestor::*[substring(name(), string-length(name()) - 9) = 'StyleGroup' and not(starts-with(name(), 'Root'))][1]"
  )

  if (length(groups) == 0) {
    return(NA_character_)
  }

  # InDesign stores some group names with an "$ID/" prefix
  sub("^\\$ID/", "", xml2::xml_attr(groups, "Name"))
}

#' Style names include the path of the group they are in, e.g. "Group:Style"
#' @noRd
strip_group_prefix <- function(name, group_path) {
  prefix <- paste0(group_path, ":")

  if (!is.na(group_path) && startsWith(name, prefix)) {
    substring(name, nchar(prefix) + 1L)
  } else {
    name
  }
}

#' A property element with no children that is not a list
#' @noRd
is_simple_property <- function(node) {
  xml2::xml_length(node) == 0 &&
    !identical(xml2::xml_attr(node, "type"), "list")
}

#' A child element that has only attributes and appears once in the style
#' @noRd
is_option_element <- function(child, style_node) {
  xml2::xml_length(child) == 0 &&
    length(xml2::xml_attrs(child)) > 0 &&
    length(xml2::xml_find_all(style_node, paste0("./", xml2::xml_name(child)))) == 1
}

#' Convert an XML property element to a list or a value
#'
#' Elements of `type="list"` become lists of records; records are named lists.
#' @noRd
property_value <- function(node) {
  children <- xml2::xml_children(node)
  type <- xml2::xml_attr(node, "type")
  attrs <- as.list(xml2::xml_attrs(node))
  attrs[["type"]] <- NULL

  if (length(children) == 0) {
    value <- if (length(attrs) > 0) attrs else xml2::xml_text(node)
    return(convert_property_text(value, type))
  }

  values <- lapply(children, property_value)

  if (identical(type, "list")) {
    return(unname(values))
  }

  names(values) <- xml2::xml_name(children)

  c(attrs, values)
}

convert_property_text <- function(value, type) {
  if (!is_string(value) || is.na(type)) {
    return(value)
  }

  switch(type,
    unit = ,
    short = ,
    long = ,
    double = {
      number <- suppressWarnings(as.numeric(value))
      if (is.na(number)) value else number
    },
    bool = identical(value, "true"),
    value
  )
}

#' Convert a CamelCase name (or several words) to snake_case
#' @noRd
snake_case <- function(x) {
  x <- gsub("([a-z0-9])([A-Z])", "\\1_\\2", x)
  x <- gsub("([A-Z]+)([A-Z][a-z])", "\\1_\\2", x)
  x <- gsub("[^A-Za-z0-9]+", "_", x)
  tolower(x)
}

#' Assemble a tibble from a list of style field lists
#' @noRd
styles_from_rows <- function(rows) {
  core <- c("style_type", "self", "name", "group", "based_on", "is_default")

  if (length(rows) == 0) {
    return(tibble::tibble(
      style_type = character(),
      self = character(),
      name = character(),
      group = character(),
      based_on = character(),
      is_default = logical(),
      properties = list()
    ))
  }

  all_names <- unique(unlist(lapply(rows, names)))
  other <- setdiff(all_names, c(core, "properties"))

  columns <- lapply(c(core, other), function(nm) {
    values <- lapply(rows, function(row) row[[nm]] %||% NA)
    values <- unlist(values, use.names = FALSE)

    if (nm %in% core) values else convert_style_column(values)
  })
  names(columns) <- c(core, other)

  columns[["properties"]] <- unlist(
    lapply(rows, `[[`, "properties"),
    recursive = FALSE
  )

  tibble::new_tibble(columns, nrow = length(rows))
}

#' Convert a column of attribute strings to logical or numeric where possible
#' @noRd
convert_style_column <- function(x) {
  values <- x[!is.na(x)]

  if (length(values) == 0) {
    return(x)
  }

  if (all(values %in% c("true", "false"))) {
    return(x == "true")
  }

  if (all(grepl("^-?[0-9]+(\\.[0-9]+)?([eE]-?[0-9]+)?$", values))) {
    return(as.numeric(x))
  }

  x
}
