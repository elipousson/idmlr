#' Add pages to the end of a document
#'
#' [idml_add_pages()] adds pages after the last page of the document, each on its
#' own spread. They have the size, margins, columns, and parent page of the last
#' page, but none of its page items. The new pages continue the last section.
#'
#' Use it to make room for a long text before adding threaded text frames with
#' [idml_add_text_frame()].
#'
#' Documents with facing pages are not supported.
#'
#' The names of the new pages (`name` in [idml_get_pages()]) count on from the
#' last page if its name is a number, and are the position in the document
#' otherwise.
#'
#' @inheritParams idml_get_xml
#' @param n The number of pages to add.
#' @returns A new `idml` object.
#' @seealso [idml_add_text_frame()], [idml_get_pages()]
#' @examples
#' path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
#' idml <- read_idml(path)
#'
#' idml_get_pages(idml_add_pages(idml, 2))
#' @export
idml_add_pages <- function(idml, n = 1, error_call = caller_env()) {
  validate_idml(idml, error_call = error_call)
  check_number_whole(n, min = 1, call = error_call)

  designmap <- idml@contents[["designmap.xml"]]
  spreads <- idml_spread_nodes(idml, "document", error_call = error_call)
  if (is.null(designmap) || length(spreads$node) == 0) {
    cli_abort("{.arg idml} has no document pages to continue from.", call = error_call)
  }

  preferences <- idml@contents[["Resources"]][["Preferences.xml"]]
  facing <- if (!is.null(preferences)) {
    xml2::xml_attr(xml2::xml_find_first(preferences, "//DocumentPreference"), "FacingPages")
  }
  if (identical(facing, "true")) {
    cli_abort("Can't add pages to a document with facing pages.", call = error_call)
  }

  page_ids <- unlist(lapply(spreads$node, function(node) {
    xml2::xml_attr(xml2::xml_find_all(node, "./Page"), "Self")
  }))
  last_file <- spreads$file[[length(spreads$file)]]
  used <- unique(unlist(lapply(flatten_parts(idml@contents), function(part) {
    if (inherits(part, "xml_document")) xml2::xml_text(xml2::xml_find_all(part, "//@Self"))
  })))

  source <- xml2::read_xml(as.character(idml@contents[["Spreads"]][[last_file]]))
  clear_spread(source)
  spread <- xml2::xml_find_first(source, "//Spread")
  page <- xml2::xml_find_first(spread, "./Page")

  bounds <- as.numeric(strsplit(xml2::xml_attr(page, "GeometricBounds"), " ", fixed = TRUE)[[1]])
  position <- as.numeric(strsplit(xml2::xml_attr(spread, "ItemTransform"), " ", fixed = TRUE)[[1]])
  last_name <- xml2::xml_attr(page, "Name")
  first_number <- if (grepl("^[0-9]+$", last_name)) as.integer(last_name) else length(page_ids)

  designmap <- xml2::read_xml(as.character(designmap))
  entries <- xml2::xml_find_all(designmap, "/*/*[local-name() = 'Spread']")
  entry <- entries[[length(entries)]]
  # A prefixed name, not a copy (see add_empty_story())
  entry_name <- xml2::xml_name(entry, ns = xml2::xml_ns(designmap))

  for (i in seq_len(n)) {
    doc <- xml2::read_xml(as.character(source))
    spread <- xml2::xml_find_first(doc, "//Spread")
    page <- xml2::xml_find_first(spread, "./Page")

    spread_id <- unused_id(used)
    page_id <- unused_id(c(used, spread_id))
    used <- c(used, spread_id, page_id)

    # InDesign puts 180 points between spreads
    down <- position
    down[[6]] <- position[[6]] + i * (bounds[[3]] - bounds[[1]] + 180)
    xml2::xml_set_attr(spread, "Self", spread_id)
    xml2::xml_set_attr(spread, "ItemTransform", paste(format_number(down), collapse = " "))
    xml2::xml_set_attr(page, "Self", page_id)
    xml2::xml_set_attr(page, "Name", as.character(first_number + i))

    file <- sprintf("Spread_%s.xml", spread_id)
    idml@contents[["Spreads"]][[file]] <- doc
    xml2::xml_add_sibling(
      entry, entry_name,
      src = paste0("Spreads/", file), .where = "after"
    )
    entry <- xml2::xml_find_first(
      designmap, sprintf("/*/*[@src = %s]", xpath_literal(paste0("Spreads/", file)))
    )
  }

  extend_last_section(designmap, page_ids, n)
  idml@contents[["designmap.xml"]] <- designmap

  validate_idml(idml, error_call = error_call)
  idml
}

#' Keep only the last page of a spread, without items, in place
#' @noRd
clear_spread <- function(doc) {
  spread <- xml2::xml_find_first(doc, "//Spread")
  xml2::xml_remove(xml2::xml_find_all(
    spread, "./*[not(self::FlattenerPreference or self::Page[not(following-sibling::Page)])]"
  ))

  page <- xml2::xml_find_first(spread, "./Page")
  bounds <- as.numeric(strsplit(xml2::xml_attr(page, "GeometricBounds"), " ", fixed = TRUE)[[1]])
  xml2::xml_set_attr(page, "OverrideList", "")

  # The page of a spread with several pages is not in the center
  if (!identical(xml2::xml_attr(spread, "PageCount"), "1")) {
    xml2::xml_set_attr(spread, "PageCount", "1")
    xml2::xml_set_attr(spread, "BindingLocation", "0")
    center <- c(1, 0, 0, 1, -(bounds[[2]] + bounds[[4]]) / 2, -(bounds[[1]] + bounds[[3]]) / 2)
    xml2::xml_set_attr(page, "ItemTransform", paste(format_number(center), collapse = " "))
  }

  invisible(doc)
}

#' Add pages to the length of the section that has the last page, in place
#' @noRd
extend_last_section <- function(designmap, page_ids, n) {
  sections <- xml2::xml_find_all(designmap, "/*/Section")
  start <- match(xml2::xml_attr(sections, "PageStart"), page_ids)
  if (all(is.na(start))) {
    return(invisible(designmap))
  }

  section <- sections[[which.max(start)]]
  for (attr in c("Length", "AlternateLayoutLength")) {
    length <- suppressWarnings(as.integer(xml2::xml_attr(section, attr)))
    if (!is.na(length)) {
      xml2::xml_set_attr(section, attr, as.character(length + as.integer(n)))
    }
  }

  invisible(designmap)
}

#' @noRd
format_number <- function(x) {
  vapply(x, format, character(1), digits = 15, scientific = FALSE, trim = TRUE)
}
