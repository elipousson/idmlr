#' Rename styles in an `idml` object
#'
#' [idml_rename_styles()] changes the names of styles and updates everything
#' that refers to them. A style is identified by its `self` value (see
#' [idml_get_styles()]), which includes its name, so a rename changes `self`
#' too. All references to the old `self` are replaced:
#'
#' - other styles (`based_on`, `next_style`, nested styles, cell styles of a
#'   table style and so on),
#' - the text, tables, and page items in stories, spreads and parent pages,
#' - TOC styles, text variables in `designmap.xml`, and XML mappings.
#'
#' For paragraph styles, the entries of TOC styles that name the style are
#' also updated. See [idml_get_style_dependencies()] and
#' [idml_count_style_usage()] for what a style is used by.
#'
#' Only the name is changed: a style stays in the same group, and the group
#' can't be renamed. Built-in styles (`is_default = TRUE`) can't be renamed.
#' Names can't contain `":"` (InDesign's separator for style groups) or
#' `"%"`.
#'
#' The original `idml` object is not changed.
#'
#' @inheritParams idml_get_xml
#' @param from The `self` values of the styles to rename.
#' @param to The new names, without the group: a character vector the same
#'   length as `from`. A name can't already be used by a style of the same type
#'   in the same group.
#' @returns A new `idml` object.
#' @examples
#' path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
#' idml <- read_idml(path)
#'
#' styles <- idml_get_styles(idml, type = "paragraph")
#' self <- styles$self[!styles$is_default][[1]]
#' renamed <- idml_rename_styles(idml, from = self, to = "New name")
#' @export
idml_rename_styles <- function(idml, from, to, error_call = caller_env()) {
  validate_idml(idml, error_call = error_call)
  check_character(from, allow_na = FALSE, call = error_call)
  check_character(to, allow_na = FALSE, call = error_call)

  if (length(from) != length(to)) {
    cli_abort(
      "{.arg from} and {.arg to} must have the same length, not {length(from)} and {length(to)}.",
      call = error_call
    )
  }

  if (anyDuplicated(from)) {
    cli_abort("{.arg from} must not repeat a style.", call = error_call)
  }

  if (any(grepl("[:%]", to)) || any(to == "")) {
    cli_abort(
      "{.arg to} must be non-empty names with no {.val :} or {.val %}.",
      call = error_call
    )
  }

  found <- locate_styles(idml, from, error_call = error_call)

  renames <- plan_renames(found$nodes, to)
  check_new_selves(renames, found, error_call = error_call)

  apply_renames(idml, renames)
}

#' Find the nodes of the styles to change, with checks shared by rename/move
#' @returns A list with the `nodes` of `from`, all `selves` and `position`.
#' @noRd
locate_styles <- function(idml, from, error_call) {
  styles_doc <- idml@contents[["Resources"]][["Styles.xml"]]
  if (is.null(styles_doc)) {
    cli_abort("{.arg idml} has no styles to change.", call = error_call)
  }

  all_styles <- xml2::xml_find_all(
    styles_doc,
    paste(sprintf("//%s", style_elements), collapse = "|")
  )
  selves <- xml2::xml_attr(all_styles, "Self")

  position <- match(from, selves)
  if (anyNA(position)) {
    cli_abort(
      "Can't find {cli::qty(sum(is.na(position)))}style{?s}:
       {.val {from[is.na(position)]}}.",
      call = error_call
    )
  }

  built_in <- grepl("$ID/", from, fixed = TRUE)
  if (any(built_in)) {
    cli_abort(
      "Can't change built-in {cli::qty(sum(built_in))}style{?s}: {.val {from[built_in]}}.",
      call = error_call
    )
  }

  list(nodes = all_styles[position], selves = selves, position = position)
}

#' Stop if a new `self` is used by another style or twice
#' @noRd
check_new_selves <- function(renames, found, error_call) {
  taken <- (renames$new_self %in% found$selves[-found$position]) |
    duplicated(renames$new_self)

  if (any(taken)) {
    cli_abort(
      "Can't use a name that is already used by a style in the same group: {.val {renames$to[taken]}}.",
      call = error_call
    )
  }
}

#' Rewrite references and names for the planned renames
#' @noRd
apply_renames <- function(idml, renames, error_call = caller_env()) {
  map <- stats::setNames(renames$new_self, renames$old_self)
  idml@contents <- rename_references(idml@contents, map, renames)
  validate_idml(idml, error_call = error_call)

  idml
}

#' Old and new `self` and `Name` of each style to rename
#' @noRd
plan_renames <- function(nodes, to) {
  type <- names(style_elements)[match(xml2::xml_name(nodes), style_elements)]
  groups <- vapply(as.list(nodes), style_group_path, character(1))
  full_name <- ifelse(is.na(groups), to, paste0(groups, ":", to))

  data.frame(
    type = type,
    old_self = xml2::xml_attr(nodes, "Self"),
    old_name = xml2::xml_attr(nodes, "Name"),
    to = to,
    new_name = full_name,
    new_self = paste0(
      style_elements[type], "/", gsub(":", "%3a", full_name, fixed = TRUE)
    ),
    stringsAsFactors = FALSE
  )
}

#' Replace the old identifiers in every part of the package
#' @noRd
rename_references <- function(contents, map, renames = NULL) {
  rewrite <- function(doc, is_styles) {
    if (length(matching_references(doc, map)) == 0 && !is_styles) {
      return(NULL)
    }

    copy <- xml2::read_xml(as.character(doc))
    replace_references(copy, map)

    if (is_styles && !is.null(renames)) {
      rename_style_names(copy, renames)
    }

    copy
  }

  for (name in names(contents)) {
    part <- contents[[name]]

    if (inherits(part, "xml_document")) {
      result <- rewrite(part, is_styles = FALSE)
      if (!is.null(result)) contents[[name]] <- result
    } else if (is.list(part)) {
      for (child in names(part)) {
        is_styles <- identical(name, "Resources") && identical(child, "Styles.xml")
        result <- rewrite(part[[child]], is_styles = is_styles)
        if (!is.null(result)) contents[[name]][[child]] <- result
      }
    }
  }

  contents
}

#' Is an xml_node an attribute (rather than an element)?
#' @noRd
is_attribute_node <- function(node) {
  identical(xml2::xml_type(node), "attribute")
}

#' Set the `Name` of the renamed styles and the TOC entries that use them
#' @noRd
rename_style_names <- function(doc, renames) {
  for (i in seq_len(nrow(renames))) {
    node <- xml2::xml_find_first(
      doc,
      sprintf("//*[@Self = %s]", xpath_literal(renames$new_self[[i]]))
    )
    xml2::xml_set_attr(node, "Name", renames$new_name[[i]])

    if (renames$type[[i]] == "paragraph") {
      entries <- xml2::xml_find_all(
        doc,
        sprintf("//TOCStyleEntry[@Name = %s]", xpath_literal(renames$old_name[[i]]))
      )
      for (entry in entries) {
        xml2::xml_set_attr(entry, "Name", renames$new_name[[i]])
      }
    }
  }
}

#' A string as an XPath literal, whatever quotes it contains
#' @noRd
xpath_literal <- function(x) {
  if (!grepl("'", x, fixed = TRUE)) {
    return(sprintf("'%s'", x))
  }
  if (!grepl('"', x, fixed = TRUE)) {
    return(sprintf('"%s"', x))
  }

  parts <- strsplit(x, "'", fixed = TRUE)[[1]]
  sprintf("concat(%s)", paste(sprintf("'%s'", parts), collapse = ", \"'\", "))
}

#' Attributes and element texts of a document that are a name of `map`
#' @noRd
matching_references <- function(doc, map) {
  prefixes <- unique(sub("/.*$", "", names(map)))
  starts <- paste(sprintf("starts-with(., '%s/')", prefixes), collapse = " or ")

  nodes <- c(
    as.list(xml2::xml_find_all(doc, sprintf("//@*[%s]", starts))),
    as.list(xml2::xml_find_all(doc, sprintf("//*[not(*)][%s]", starts)))
  )
  keep <- vapply(nodes, function(node) xml2::xml_text(node) %in% names(map), logical(1))

  nodes[keep]
}

#' Replace the references named by `map` (old to new) in a document, in place
#' @noRd
replace_references <- function(doc, map) {
  for (node in matching_references(doc, map)) {
    new <- map[[xml2::xml_text(node)]]
    if (is_attribute_node(node)) {
      xml2::xml_set_attr(xml2::xml_find_first(node, ".."), xml2::xml_name(node), new)
    } else {
      xml2::xml_text(node) <- new
    }
  }

  invisible(doc)
}
