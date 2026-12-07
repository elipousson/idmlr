graphic_order <- c(
  "Language", "Color", "Ink", "MixedInkGroup", "MixedInk", "PastedSmoothShade",
  "Tint", "Swatch", "Gradient", "StrokeStyle", "DashedStrokeStyle",
  "DottedStrokeStyle", "StripedStrokeStyle"
)

#' Import styles from another `idml` object
#'
#' [idml_import_styles()] copies styles from one `idml` object (`from`) into
#' another (`idml`), together with what they need: styles that they are based
#' on or refer to (next styles, character styles for bullets and nested
#' styles, the cell styles of a table style, and so on), and the colors, tints,
#' gradients, mixed inks, stroke styles and inks that they use. Parent pages
#' and page items are not imported.
#'
#' Styles, and the things that they need, that already exist in `idml` (they
#' have the same `self`) are not imported again: the styles that were imported
#' refer to the ones that are already there. Only the styles you ask for with
#' `styles` and `type` can conflict, and `on_conflict` says what to do with
#' them:
#'
#' - `"skip"`: keep the style in `idml`.
#' - `"rename"`: import the style with a new name, such as `"Body (imported)"`,
#'   and refer to the new name from the other imported styles.
#' - `"overwrite"`: replace the style in `idml` with the one from `from`.
#'   Other styles that refer to it now use the new definition.
#'
#' Imported styles keep their group, and the groups are created if needed.
#' TOC styles are imported with the paragraph styles that they list.
#'
#' Fonts are not imported. A message lists the fonts that imported styles use
#' that are not in `idml`. Resources are matched by `self`: if a resource in
#' both documents has the same `self` but a different definition, the one in
#' `idml` is kept with a warning.
#'
#' The original `idml` object is not changed.
#'
#' @inheritParams idml_rename_styles
#' @param from An `idml` object to import styles from.
#' @param styles The `self` values of the styles to import. The default,
#'   `NULL`, is all styles of the types in `type` that are not built in.
#' @param type Types of style to import when `styles` is `NULL`.
#' @param on_conflict What to do when `idml` already has a style with the same
#'   `self` as one to import.
#' @returns A new `idml` object.
#' @examples
#' path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
#' from <- idml_add_styles(
#'   read_idml(path),
#'   data.frame(style_type = "paragraph", name = "Caption", point_size = 8)
#' )
#' idml <- read_idml(path)
#'
#' idml <- idml_import_styles(idml, from)
#' @export
idml_import_styles <- function(idml,
                               from,
                               styles = NULL,
                               type = c(
                                 "paragraph", "character", "object", "table",
                                 "cell", "toc"
                               ),
                               on_conflict = c("skip", "rename", "overwrite"),
                               error_call = caller_env()) {
  validate_idml(idml, error_call = error_call)
  validate_idml(from, error_call = error_call)
  check_character(styles, allow_null = TRUE, allow_na = FALSE, call = error_call)
  type <- arg_match(type, multiple = TRUE, error_call = error_call)
  on_conflict <- arg_match(on_conflict, error_call = error_call)

  source_doc <- from@contents[["Resources"]][["Styles.xml"]]
  target_doc <- idml@contents[["Resources"]][["Styles.xml"]]
  if (is.null(source_doc) || is.null(target_doc)) {
    cli_abort("Both documents must have {.file Resources/Styles.xml}.", call = error_call)
  }

  style_xpath <- paste(sprintf("//%s", style_elements), collapse = "|")
  source_nodes <- xml2::xml_find_all(source_doc, style_xpath)
  source_self <- xml2::xml_attr(source_nodes, "Self")
  source_type <- names(style_elements)[match(xml2::xml_name(source_nodes), style_elements)]
  candidates <- !grepl("$ID/", source_self, fixed = TRUE)

  if (is.null(styles)) {
    selected <- source_self[candidates & source_type %in% type]
  } else {
    missing <- setdiff(styles, source_self)
    if (length(missing) > 0) {
      cli_abort("Can't find styles to import in {.arg from}: {.val {missing}}.", call = error_call)
    }
    built_in <- styles[!styles %in% source_self[candidates]]
    if (length(built_in) > 0) {
      cli_abort("Built-in styles are in every document: {.val {built_in}}.", call = error_call)
    }
    selected <- unique(styles)
  }

  target_nodes <- xml2::xml_find_all(target_doc, style_xpath)
  target_self <- xml2::xml_attr(target_nodes, "Self")

  source_graphic <- from@contents[["Resources"]][["Graphic.xml"]]
  target_graphic <- idml@contents[["Resources"]][["Graphic.xml"]]
  graphic_nodes <- if (is.null(source_graphic)) list() else as.list(xml2::xml_find_all(source_graphic, "/*/*[@Self]"))
  graphic_self <- vapply(graphic_nodes, xml2::xml_attr, character(1), attr = "Self")
  target_graphic_self <- if (is.null(target_graphic)) character() else {
    xml2::xml_attr(xml2::xml_find_all(target_graphic, "/*/*[@Self]"), "Self")
  }

  needed <- import_closure(
    selected, source_nodes, source_self, source_type, candidates, target_self,
    graphic_nodes, graphic_self, target_graphic_self, from
  )

  if (length(needed$resources) > 0 && is.null(target_graphic)) {
    cli_abort("{.arg idml} has no {.file Resources/Graphic.xml} for the colors and strokes to import.", call = error_call)
  }

  target <- xml2::read_xml(as.character(target_doc))
  graphic <- if (is.null(target_graphic)) NULL else xml2::read_xml(as.character(target_graphic))

  ids <- new.env()
  ids$used <- unique(unlist(lapply(flatten_parts(idml@contents), function(part) {
    if (inherits(part, "xml_document")) xml2::xml_text(xml2::xml_find_all(part, "//@Self"))
  })))

  # Resources first, so styles can refer to them
  copy_resources(needed$resources, graphic_nodes, graphic_self, graphic, ids, error_call)

  conflicts <- selected[selected %in% target_self]
  plan <- import_plan(conflicts, selected, needed$styles, source_nodes, source_self, source_type, target_self, on_conflict)

  paragraph_names <- paragraph_name_map(source_nodes, source_self, source_type, plan)

  for (self in plan$copy) {
    node <- source_nodes[[match(self, source_self)]]
    import_style_node(
      target, node, plan, paragraph_names,
      overwrite = on_conflict == "overwrite" && self %in% conflicts,
      ids = ids
    )
  }

  idml@contents[["Resources"]][["Styles.xml"]] <- target
  if (!is.null(graphic)) {
    idml@contents[["Resources"]][["Graphic.xml"]] <- graphic
  }

  inform_missing_fonts(idml, from, plan$copy, source_nodes, source_self)
  validate_idml(idml, error_call = error_call)

  idml
}

#' All values (attributes and element texts) in some nodes
#' @noRd
node_values <- function(nodes) {
  unique(unlist(lapply(nodes, function(node) {
    xml2::xml_text(xml2::xml_find_all(
      node, "descendant-or-self::*/@* | descendant-or-self::*[not(*)]"
    ))
  })))
}

#' The styles and resources that the selected styles need
#' @noRd
import_closure <- function(selected, source_nodes, source_self, source_type, candidates,
                           target_self, graphic_nodes, graphic_self, target_graphic_self,
                           from) {
  styles <- selected
  resources <- character()
  pending_styles <- selected
  pending_resources <- character()

  paragraph_full <- NULL
  toc <- idml_get_toc_styles(from)

  while (length(pending_styles) > 0 || length(pending_resources) > 0) {
    nodes <- c(
      source_nodes[match(pending_styles, source_self)],
      graphic_nodes[match(pending_resources, graphic_self)]
    )
    values <- node_values(nodes)

    # Paragraph styles listed by TOC styles
    toc_selves <- intersect(pending_styles, toc$self)
    listed <- unique(toc$source_style[toc$self %in% toc_selves])
    values <- c(values, stats::na.omit(listed))

    new_styles <- setdiff(
      intersect(values, source_self[candidates]),
      c(styles, target_self)
    )

    wanted <- intersect(values, graphic_self)
    spot <- vapply(
      graphic_nodes[match(wanted, graphic_self)],
      function(node) identical(xml2::xml_name(node), "Color") && identical(xml2::xml_attr(node, "Model"), "Spot"),
      logical(1)
    )
    spot_nodes <- graphic_nodes[match(wanted, graphic_self)][spot]
    inks <- paste0("Ink/", vapply(spot_nodes, xml2::xml_attr, character(1), attr = "Name"))
    wanted <- c(wanted, intersect(inks, graphic_self))

    new_resources <- setdiff(wanted, c(resources, target_graphic_self))

    styles <- c(styles, new_styles)
    resources <- c(resources, new_resources)
    pending_styles <- new_styles
    pending_resources <- new_resources
  }

  list(styles = styles, resources = resources)
}

#' Which styles to copy, with their new `self` for the ones that are renamed
#' @noRd
import_plan <- function(conflicts, selected, needed, source_nodes, source_self, source_type,
                        target_self, on_conflict) {
  copy <- needed
  map <- character()

  if (on_conflict == "skip") {
    copy <- setdiff(copy, conflicts)
  }

  if (on_conflict == "rename" && length(conflicts) > 0) {
    taken <- c(target_self, needed)
    for (self in conflicts) {
      new_self <- self
      i <- 0
      repeat {
        suffix <- if (i == 0) " (imported)" else sprintf(" (imported %d)", i + 1)
        new_self <- paste0(self, suffix)
        if (!new_self %in% taken) break
        i <- i + 1
      }
      taken <- c(taken, new_self)
      map[[self]] <- new_self
    }
  }

  list(copy = copy, map = map)
}

#' Old to new full names of renamed paragraph styles (for TOC entries)
#' @noRd
paragraph_name_map <- function(source_nodes, source_self, source_type, plan) {
  renamed <- names(plan$map)
  renamed <- renamed[source_type[match(renamed, source_self)] == "paragraph"]
  old <- xml2::xml_attr(source_nodes[match(renamed, source_self)], "Name")
  suffix <- substring(plan$map[renamed], nchar(renamed) + 1L)

  stats::setNames(paste0(old, suffix), old)
}

#' Add one style to the target Styles.xml
#' @noRd
import_style_node <- function(target, node, plan, paragraph_names, overwrite, ids) {
  self <- xml2::xml_attr(node, "Self")
  type <- names(style_elements)[match(xml2::xml_name(node), style_elements)]
  group_path <- style_group_path(node)

  fragment <- xml2::read_xml(as.character(node))
  if (length(plan$map) > 0) {
    replace_references(fragment, plan$map)
  }

  root <- xml2::xml_find_first(fragment, "/*")
  if (self %in% names(plan$map)) {
    old_name <- xml2::xml_attr(root, "Name")
    suffix <- substring(plan$map[[self]], nchar(self) + 1L)
    xml2::xml_set_attr(root, "Name", paste0(old_name, suffix))
  }

  if (type == "toc" && length(paragraph_names) > 0) {
    for (entry in xml2::xml_find_all(root, ".//TOCStyleEntry")) {
      name <- xml2::xml_attr(entry, "Name")
      if (name %in% names(paragraph_names)) {
        xml2::xml_set_attr(entry, "Name", paragraph_names[[name]])
      }
    }
  }

  unique_inner_ids(root, ids)

  new_self <- xml2::xml_attr(root, "Self")

  if (overwrite) {
    existing <- xml2::xml_find_all(target, sprintf("//*[@Self = %s]", xpath_literal(new_self)))
    xml2::xml_remove(existing)
  }

  if (type == "toc") {
    siblings <- xml2::xml_find_all(target, "/*/TOCStyle")
    anchor <- if (length(siblings) > 0) siblings[[length(siblings)]] else
      xml2::xml_find_first(target, "/*/RootParagraphStyleGroup")
    xml2::xml_add_sibling(anchor, root, .where = "after")
    return(invisible())
  }

  parent <- xml2::xml_find_first(target, sprintf("//%s", style_root_elements[[type]]))
  if (inherits(parent, "xml_missing")) {
    cli_abort("The document has no {.field {style_root_elements[[type]]}}.")
  }

  if (!is.na(group_path)) {
    parts <- strsplit(group_path, ":", fixed = TRUE)[[1]]
    for (i in seq_along(parts)) {
      parent <- find_or_add_group(parent, type, paste(parts[seq_len(i)], collapse = ":"))
    }
  }

  xml2::xml_add_child(parent, root)
  invisible()
}

#' Give the elements inside a copied node new ids when the target already uses them
#' @noRd
unique_inner_ids <- function(root, ids) {
  inner <- xml2::xml_find_all(root, ".//*[@Self]")

  for (node in inner) {
    id <- xml2::xml_attr(node, "Self")
    if (id %in% ids$used) {
      id <- unused_id(ids$used)
      xml2::xml_set_attr(node, "Self", id)
    }
    ids$used <- c(ids$used, id)
  }

  invisible()
}

#' A new id like InDesign's "u1f3" that is not in `used`
#' @noRd
unused_id <- function(used) {
  numbers <- suppressWarnings(strtoi(sub("^u", "", used[grepl("^u[0-9a-f]+$", used)]), 16L))
  next_number <- max(c(0L, numbers), na.rm = TRUE) + 1L
  id <- sprintf("u%x", next_number)
  while (id %in% used) {
    next_number <- next_number + 1L
    id <- sprintf("u%x", next_number)
  }

  id
}

#' Add resources of Graphic.xml in the order that the schema requires
#' @noRd
copy_resources <- function(resources, graphic_nodes, graphic_self, graphic, ids, error_call) {
  for (self in resources) {
    node <- graphic_nodes[[match(self, graphic_self)]]
    fragment <- xml2::read_xml(as.character(node))
    root <- xml2::xml_find_first(fragment, "/*")

    if (xml2::xml_name(root) == "Ink") {
      orders <- suppressWarnings(as.numeric(xml2::xml_attr(xml2::xml_find_all(graphic, "/*/Ink"), "TrapOrder")))
      xml2::xml_set_attr(root, "TrapOrder", as.character(max(c(0, orders), na.rm = TRUE) + 1))
    }

    unique_inner_ids(root, ids)

    rank <- match(xml2::xml_name(root), graphic_order)
    children <- xml2::xml_find_all(graphic, "/*/*")
    ranks <- match(xml2::xml_name(children), graphic_order)
    before <- which(!is.na(ranks) & ranks <= rank)

    if (length(before) > 0) {
      xml2::xml_add_sibling(children[[max(before)]], root, .where = "after")
    } else {
      xml2::xml_add_child(graphic, root, .where = 0)
    }
  }

  invisible()
}

#' Say which fonts of the imported styles are missing from the document
#' @noRd
inform_missing_fonts <- function(idml, from, copied, source_nodes, source_self) {
  fonts <- unique(stats::na.omit(unlist(lapply(
    source_nodes[match(copied, source_self)],
    function(node) xml2::xml_text(xml2::xml_find_all(node, ".//AppliedFont"))
  ))))

  if (length(fonts) == 0) {
    return(invisible())
  }

  fonts_doc <- idml@contents[["Resources"]][["Fonts.xml"]]
  known <- if (is.null(fonts_doc)) character() else xml2::xml_attr(xml2::xml_find_all(fonts_doc, "//FontFamily"), "Name")
  absent <- setdiff(fonts, known)

  if (length(absent) > 0) {
    cli::cli_inform(c(
      "i" = "Imported styles use {length(absent)} font{?s} that {?is/are} not in the document: {.val {absent}}."
    ))
  }

  invisible()
}
