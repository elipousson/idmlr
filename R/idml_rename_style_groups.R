#' Rename style groups in an `idml` object
#'
#' [idml_rename_style_groups()] renames a style group (a folder in InDesign's
#' styles panels). The group is part of the identity of every style in it,
#' including the styles in groups nested inside it, so their `self` values
#' change and all references to them are updated, as in
#' [idml_rename_styles()].
#'
#' A group is given as in the `group` column of [idml_get_styles()], with
#' nested groups separated by `" > "`. `to` is the new name of the last group
#' in the path: `idml_rename_style_groups(idml, "A > B", "C")` renames the
#' group `B` inside `A` to `C`. Groups of different types (paragraph style
#' groups and character style groups, for example) are separate, so by
#' default every type that has the group is renamed. Use `type` to limit it.
#'
#' The new name can't be used by another group at the same level, and can't
#' contain `":"` or `"%"`. TOC styles are not in groups.
#'
#' The original `idml` object is not changed.
#'
#' @inheritParams idml_rename_styles
#' @param group The group to rename, with nested groups separated by `" > "`.
#' @param to The new name of the group (a single name, not a path).
#' @param type Types of style group to rename. Defaults to all types that have
#'   the group.
#' @returns A new `idml` object.
#' @examples
#' path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
#' idml <- read_idml(path)
#'
#' idml <- idml_add_styles(
#'   idml,
#'   data.frame(style_type = "paragraph", name = "Caption", group = "Old")
#' )
#' idml <- idml_rename_style_groups(idml, "Old", "New")
#' @export
idml_rename_style_groups <- function(idml,
                                     group,
                                     to,
                                     type = c(
                                       "paragraph", "character", "object",
                                       "table", "cell"
                                     ),
                                     error_call = caller_env()) {
  validate_idml(idml, error_call = error_call)
  check_string(group, call = error_call)
  check_string(to, call = error_call)
  type <- arg_match(
    type, c("paragraph", "character", "object", "table", "cell"),
    multiple = TRUE, error_call = error_call
  )

  if (!nzchar(to) || grepl("[:%]", to) || grepl(" > ", to, fixed = TRUE)) {
    cli_abort(
      "{.arg to} must be a non-empty name with no {.val :}, {.val %}, or {.val  > }.",
      call = error_call
    )
  }

  path <- gsub(" > ", ":", group, fixed = TRUE)
  parts <- strsplit(path, ":", fixed = TRUE)[[1]]
  new_path <- paste(c(parts[-length(parts)], to), collapse = ":")

  styles_doc <- idml@contents[["Resources"]][["Styles.xml"]]
  if (is.null(styles_doc)) {
    cli_abort("{.arg idml} has no styles.", call = error_call)
  }

  rows <- list()
  found <- FALSE

  for (x in type) {
    element <- paste0(style_elements[[x]], "Group")
    groups <- xml2::xml_find_all(styles_doc, sprintf("//%s", element))
    group_paths <- sub("^\\$ID/", "", xml2::xml_attr(groups, "Name"))
    inside <- group_paths == path | startsWith(group_paths, paste0(path, ":"))

    if (!any(inside)) {
      next
    }
    found <- TRUE

    if (new_path %in% group_paths) {
      cli_abort(
        "Can't rename the group: {.val {gsub(':', ' > ', new_path)}} already exists.",
        call = error_call
      )
    }

    nodes <- xml2::xml_find_all(
      styles_doc, sprintf("//%s", style_elements[[x]])
    )
    in_group <- vapply(as.list(nodes), style_group_path, character(1))
    affected <- !is.na(in_group) & (in_group == path | startsWith(in_group, paste0(path, ":")))

    renames <- group_style_renames(nodes[affected], in_group[affected], path, new_path, x)
    rows <- c(rows, list(list(type = x, groups = groups[inside], renames = renames)))
  }

  if (!found) {
    cli_abort("Can't find the style group {.val {group}}.", call = error_call)
  }

  all_renames <- do.call(rbind, lapply(rows, `[[`, "renames"))

  if (!is.null(all_renames) && nrow(all_renames) > 0) {
    selves <- xml2::xml_attr(
      xml2::xml_find_all(styles_doc, paste(sprintf("//%s", style_elements), collapse = "|")),
      "Self"
    )
    if (any(all_renames$new_self %in% setdiff(selves, all_renames$old_self))) {
      cli_abort("Can't rename the group: a style with the new name already exists.", call = error_call)
    }
    idml <- apply_renames(idml, all_renames, error_call = error_call)
  }

  doc <- xml2::read_xml(as.character(idml@contents[["Resources"]][["Styles.xml"]]))
  for (row in rows) {
    rename_group_nodes(doc, row$type, path, new_path)
  }
  idml@contents[["Resources"]][["Styles.xml"]] <- doc

  validate_idml(idml, error_call = error_call)

  idml
}

#' Old and new names of the styles in a renamed group
#' @noRd
group_style_renames <- function(nodes, in_group, path, new_path, type) {
  old_name <- xml2::xml_attr(nodes, "Name")
  new_group <- paste0(new_path, substring(in_group, nchar(path) + 1L))
  short <- mapply(strip_group_prefix, old_name, in_group, USE.NAMES = FALSE)
  new_name <- paste0(new_group, ":", short)

  data.frame(
    type = rep(type, length(nodes)),
    old_self = xml2::xml_attr(nodes, "Self"),
    old_name = old_name,
    to = short,
    new_name = new_name,
    new_self = paste0(
      style_elements[[type]], "/", gsub(":", "%3a", new_name, fixed = TRUE)
    ),
    stringsAsFactors = FALSE
  )
}

#' Rename the group elements of a type, including the groups nested in them
#' @noRd
rename_group_nodes <- function(doc, type, path, new_path) {
  element <- paste0(style_elements[[type]], "Group")
  groups <- xml2::xml_find_all(doc, sprintf("//%s", element))

  for (node in groups) {
    name <- xml2::xml_attr(node, "Name")
    current <- sub("^\\$ID/", "", name)

    if (current == path || startsWith(current, paste0(path, ":"))) {
      updated <- paste0(new_path, substring(current, nchar(path) + 1L))
      xml2::xml_set_attr(node, "Name", paste0("$ID/", updated))
      xml2::xml_set_attr(
        node, "Self",
        paste0(element, "/$ID/", gsub(":", "%3a", updated, fixed = TRUE))
      )
    }
  }
}
