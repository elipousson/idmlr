#' Move styles to a different style group
#'
#' [idml_move_styles()] moves styles into a style group (a folder in
#' InDesign's styles panels), creating the group if it does not exist yet. The
#' group is part of a style's identity, so a move changes `self` and every
#' reference to the style is updated, as in [idml_rename_styles()].
#'
#' Nested groups are written as in the `group` column of [idml_get_styles()],
#' separated by `" > "`, for example `"Headings > Numbered"`. Use `NA` to move
#' a style out of all groups. Groups that become empty are left in place.
#'
#' Built-in styles can't be moved, and TOC styles are not in groups. A style
#' can't be moved to a group that already has a style with the same name.
#'
#' The original `idml` object is not changed.
#'
#' @inheritParams idml_rename_styles
#' @param group The group to move the styles to: a single value or one for each
#'   style in `from`.
#' @returns A new `idml` object.
#' @examples
#' path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
#' idml <- read_idml(path)
#'
#' styles <- idml_get_styles(idml, type = "paragraph")
#' self <- styles$self[!styles$is_default][[1]]
#' moved <- idml_move_styles(idml, from = self, group = "Archive")
#' @export
idml_move_styles <- function(idml, from, group, error_call = caller_env()) {
  validate_idml(idml, error_call = error_call)
  check_character(from, allow_na = FALSE, call = error_call)
  if (is.logical(group) && all(is.na(group))) {
    group <- as.character(group)
  }
  check_character(group, allow_na = TRUE, call = error_call)

  if (length(group) == 1) {
    group <- rep(group, length(from))
  }

  if (length(from) != length(group)) {
    cli_abort(
      "{.arg group} must have length 1 or the same length as {.arg from}.",
      call = error_call
    )
  }

  if (anyDuplicated(from)) {
    cli_abort("{.arg from} must not repeat a style.", call = error_call)
  }

  if (any(grepl("%", group, fixed = TRUE)) ||
    any(grepl(":", group, fixed = TRUE)) ||
    any(!is.na(group) & !nzchar(trimws(group)))) {
    cli_abort(
      "{.arg group} must be {.code NA} or group names separated by {.val  > }, with no {.val :} or {.val %}.",
      call = error_call
    )
  }

  found <- locate_styles(idml, from, error_call = error_call)

  types <- xml2::xml_name(found$nodes)
  if (any(types == "TOCStyle")) {
    cli_abort("TOC styles are not in groups, so they can't be moved.", call = error_call)
  }

  moves <- plan_moves(found$nodes, group)
  keep <- moves$new_self != moves$old_self
  moves <- moves[keep, , drop = FALSE]

  if (nrow(moves) == 0) {
    return(idml)
  }

  found$nodes <- found$nodes[keep]
  found$position <- found$position[keep]
  check_new_selves(moves, found, error_call = error_call)

  idml <- apply_renames(idml, moves, error_call = error_call)

  doc <- idml@contents[["Resources"]][["Styles.xml"]]
  for (i in seq_len(nrow(moves))) {
    move_style_node(doc, moves[i, ])
  }

  validate_idml(idml, error_call = error_call)

  idml
}

#' Old and new `self` and `Name` of each style to move
#' @noRd
plan_moves <- function(nodes, group) {
  type <- names(style_elements)[match(xml2::xml_name(nodes), style_elements)]
  old_group <- vapply(as.list(nodes), style_group_path, character(1))
  old_name <- xml2::xml_attr(nodes, "Name")
  short <- mapply(strip_group_prefix, old_name, old_group, USE.NAMES = FALSE)

  path <- gsub(" > ", ":", group, fixed = TRUE)
  new_name <- ifelse(is.na(path), short, paste0(path, ":", short))

  data.frame(
    type = type,
    old_self = xml2::xml_attr(nodes, "Self"),
    old_name = old_name,
    to = short,
    new_name = new_name,
    new_self = paste0(
      style_elements[type], "/", gsub(":", "%3a", new_name, fixed = TRUE)
    ),
    new_group = path,
    stringsAsFactors = FALSE
  )
}

#' Move a style node into its group, creating the groups on the way
#' @noRd
move_style_node <- function(doc, move) {
  node <- xml2::xml_find_first(
    doc,
    sprintf("//*[@Self = %s]", xpath_literal(move$new_self))
  )
  element <- style_elements[[move$type]]
  parent <- xml2::xml_find_first(doc, sprintf("//%s", style_root_elements[[move$type]]))

  if (!is.na(move$new_group)) {
    parts <- strsplit(move$new_group, ":", fixed = TRUE)[[1]]
    for (i in seq_along(parts)) {
      parent <- find_or_add_group(parent, move$type, paste(parts[seq_len(i)], collapse = ":"))
    }
  }

  xml2::xml_add_child(parent, node)
  xml2::xml_remove(node)
}

#' A style group inside `parent`, added at the end if it does not exist
#' @noRd
find_or_add_group <- function(parent, type, path) {
  element <- paste0(style_elements[[type]], "Group")
  groups <- xml2::xml_find_all(parent, paste0("./", element))
  names <- sub("^\\$ID/", "", xml2::xml_attr(groups, "Name"))

  if (path %in% names) {
    return(groups[[match(path, names)]])
  }

  xml2::xml_add_child(
    parent, element,
    Self = paste0(element, "/$ID/", gsub(":", "%3a", path, fixed = TRUE)),
    Name = paste0("$ID/", path)
  )
}
