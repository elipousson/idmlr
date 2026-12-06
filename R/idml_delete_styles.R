default_styles <- c(
  paragraph = "ParagraphStyle/$ID/[No paragraph style]",
  character = "CharacterStyle/$ID/[No character style]",
  object = "ObjectStyle/$ID/[None]",
  table = "TableStyle/$ID/[No table style]",
  cell = "CellStyle/$ID/[None]",
  toc = "TOCStyle/$ID/DefaultTOCStyleName"
)

#' Delete styles from an `idml` object
#'
#' [idml_delete_styles()] removes styles from `Resources/Styles.xml` and
#' replaces every reference to them, so the document stays valid. Use
#' [idml_count_style_usage()] and [idml_get_style_dependencies()] first to see
#' what a style is used by.
#'
#' What happens to the references to a deleted style:
#'
#' - Text, tables, and page items that have the style applied get
#'   `replace_with` instead. So do other references to it, such as the next
#'   style, character styles used for bullets, or the cell styles of a table
#'   style.
#' - Styles that are based on the deleted style are based on the style it was
#'   based on (the first one that is not also deleted), or on `replace_with`
#'   if there is none. They stop inheriting the properties that the deleted
#'   style set, so their formatting can change: compare the result with
#'   `idml_get_style_properties(values = "resolved")` if it matters.
#' - Entries of TOC styles for a deleted paragraph style are removed.
#'
#' Built-in styles can't be deleted.
#'
#' The original `idml` object is not changed.
#'
#' @inheritParams idml_rename_styles
#' @param styles The `self` values of the styles to delete.
#' @param replace_with The `self` of the style that takes the place of the
#'   deleted styles: one value, or one for each of `styles`. It must be a
#'   style of the same type that is not deleted. The default is `NULL`, the
#'   built-in default style of the type (such as `"[No paragraph style]"`).
#' @returns A new `idml` object.
#' @examples
#' path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
#' idml <- read_idml(path)
#'
#' styles <- idml_count_style_usage(idml, type = "character")
#' unused <- styles$self[styles$count == 0 & !styles$is_default & styles$defined]
#' if (length(unused) > 0) {
#'   idml <- idml_delete_styles(idml, unused)
#' }
#' @export
idml_delete_styles <- function(idml,
                               styles,
                               replace_with = NULL,
                               error_call = caller_env()) {
  validate_idml(idml, error_call = error_call)
  check_character(styles, allow_na = FALSE, call = error_call)
  check_character(replace_with, allow_null = TRUE, allow_na = FALSE, call = error_call)

  if (anyDuplicated(styles)) {
    cli_abort("{.arg styles} must not repeat a style.", call = error_call)
  }

  found <- locate_styles(idml, styles, error_call = error_call)
  all_styles <- idml_get_styles(idml, error_call = error_call)
  type <- all_styles$style_type[match(styles, all_styles$self)]

  replacement <- delete_replacements(
    styles, type, replace_with, all_styles, error_call = error_call
  )

  parents <- stats::setNames(all_styles$based_on, all_styles$self)
  new_parent <- vapply(
    styles,
    function(self) {
      parent <- parents[[self]]
      while (!is.na(parent) && parent %in% styles) {
        parent <- parents[[parent]]
      }
      if (is.na(parent)) replacement[[self]] else parent
    },
    character(1)
  )

  # Remove the styles before replacing references, which would also rewrite
  # the `Self` of the deleted styles
  doc <- xml2::read_xml(as.character(idml@contents[["Resources"]][["Styles.xml"]]))
  rebase_styles(doc, styles, new_parent)
  position <- match(styles, all_styles$self)
  remove_style_nodes(doc, styles, all_styles$name[position], all_styles$group[position], type)
  idml@contents[["Resources"]][["Styles.xml"]] <- doc

  idml@contents <- rename_references(idml@contents, replacement)

  validate_idml(idml, error_call = error_call)

  idml
}

#' The style that takes the place of each deleted style, named by `self`
#' @noRd
delete_replacements <- function(styles, type, replace_with, all_styles, error_call) {
  if (is.null(replace_with)) {
    replace_with <- unname(default_styles[type])
  } else if (length(replace_with) == 1) {
    replace_with <- rep(replace_with, length(styles))
  } else if (length(replace_with) != length(styles)) {
    cli_abort(
      "{.arg replace_with} must have length 1 or the same length as {.arg styles}.",
      call = error_call
    )
  }

  position <- match(replace_with, all_styles$self)

  if (anyNA(position)) {
    cli_abort(
      c(
        "Can't find the style{?s} to replace deleted styles with: {.val {unique(replace_with[is.na(position)])}}.",
        "i" = "Use {.arg replace_with} to choose a style that is defined."
      ),
      call = error_call
    )
  }

  if (any(replace_with %in% styles)) {
    cli_abort(
      "{.arg replace_with} must not be one of the deleted styles.",
      call = error_call
    )
  }

  wrong_type <- all_styles$style_type[position] != type
  if (any(wrong_type)) {
    cli_abort(
      "{.arg replace_with} must be a style of the same type as the deleted style: {.val {replace_with[wrong_type]}}.",
      call = error_call
    )
  }

  stats::setNames(replace_with, styles)
}

#' Point styles that are based on a deleted style at a new style
#' @noRd
rebase_styles <- function(doc, styles, new_parent) {
  nodes <- xml2::xml_find_all(
    doc,
    paste(sprintf("//%s/Properties/BasedOn", style_elements), collapse = "|")
  )

  for (node in nodes) {
    style <- xml2::xml_find_first(node, "ancestor::*[@Self][1]")
    type <- names(style_elements)[match(xml2::xml_name(style), style_elements)]
    current <- style_reference(xml2::xml_text(node), type)
    position <- match(current, styles)

    if (!is.na(position)) {
      new <- new_parent[[position]]
      builtin <- grepl("$ID/", new, fixed = TRUE)
      xml2::xml_text(node) <- if (builtin) sub("^[A-Za-z]+/", "", new) else new
      xml2::xml_set_attr(node, "type", if (builtin) "string" else "object")
    }
  }
}

#' Remove the style nodes and TOC entries for deleted paragraph styles
#' @noRd
remove_style_nodes <- function(doc, styles, style_names, groups, type) {
  for (i in seq_along(styles)) {
    nodes <- xml2::xml_find_all(
      doc, sprintf("//*[@Self = %s]", xpath_literal(styles[[i]]))
    )
    xml2::xml_remove(nodes)

    if (type[[i]] == "paragraph") {
      full_name <- if (is.na(groups[[i]])) style_names[[i]] else
        paste0(gsub(" > ", ":", groups[[i]], fixed = TRUE), ":", style_names[[i]])
      entries <- xml2::xml_find_all(
        doc, sprintf("//TOCStyleEntry[@Name = %s]", xpath_literal(full_name))
      )
      xml2::xml_remove(entries)
    }
  }
}
