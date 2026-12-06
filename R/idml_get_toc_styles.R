#' Get table of contents (TOC) styles from an `idml` object
#'
#' [idml_get_toc_styles()] returns the table of contents styles defined in the
#' document, with the paragraph styles each one collects. A TOC style has a
#' title and a set of entries: each entry names a paragraph style to collect
#' (`source_style`) and the paragraph style used to format the resulting TOC
#' lines (`format_style`).
#'
#' The result has one row per TOC entry, with the settings of its TOC style
#' repeated. A TOC style with no entries has one row with `NA` entry columns.
#' Use [idml_get_styles()] with `type = "toc"` for one row per TOC style.
#'
#' IDML names the collected paragraph style with its group path (for example
#' `"Primary text:Heading 1"`); `source_style` is the matching `self` from
#' [idml_get_styles()], or `NA` if no such style is defined.
#'
#' @inheritParams idml_get_xml
#' @returns A tibble with columns:
#'   - `self`, `name`, `title`, `title_style`: The TOC style and the title
#'     text and paragraph style (`self`) it uses.
#'   - `run_in`, `include_hidden`, `include_book_documents`,
#'     `create_bookmarks`, `numbered_paragraphs`: TOC style options.
#'   - `entry`, `source_name`, `source_style`: The entry identifier, the name
#'     of the collected style as stored, and its `self`.
#'   - `level`: The level of the entry in the TOC.
#'   - `format_style`, `page_number_style`, `separator_style`: Paragraph and
#'     character styles for the TOC line, page number, and separator. The
#'     value `"[Same Style]"` means the style of the line.
#'   - `page_number_position`, `separator`, `sort_alphabetically`.
#' @examples
#' path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
#' idml <- read_idml(path)
#'
#' idml_get_toc_styles(idml)
#' @export
idml_get_toc_styles <- function(idml, error_call = caller_env()) {
  validate_idml(idml, error_call = error_call)

  styles_doc <- idml@contents[["Resources"]][["Styles.xml"]]
  toc_styles <- if (is.null(styles_doc)) {
    list()
  } else {
    as.list(xml2::xml_find_all(styles_doc, "//TOCStyle"))
  }

  paragraph_styles <- idml_get_styles(idml, type = "paragraph", error_call = error_call)

  rows <- lapply(toc_styles, toc_style_rows, paragraph_styles = paragraph_styles$self)
  rows <- rows[lengths(rows) > 0]

  if (length(rows) == 0) {
    return(empty_toc_styles())
  }

  purrr::list_rbind(rows)
}

toc_style_rows <- function(style, paragraph_styles) {
  entries <- as.list(xml2::xml_find_all(style, "./TOCStyleEntry"))
  n <- max(length(entries), 1L)

  flag <- function(name) {
    value <- xml2::xml_attr(style, name)
    as.logical(if (is.na(value)) NA else value == "true")
  }
  entry_attr <- function(name) {
    vapply(entries, function(entry) xml2::xml_attr(entry, name), character(1))
  }
  entry_property <- function(name) {
    vapply(
      entries,
      function(entry) {
        xml2::xml_text(xml2::xml_find_first(entry, paste0("./Properties/", name)))
      },
      character(1)
    )
  }
  pad <- function(x, type = NA_character_) {
    if (length(entries) == 0) rep_len(type, 1L) else x
  }
  strip_builtin <- function(x) sub("^\\$ID/", "", x)

  source_name <- pad(entry_attr("Name"))
  source_style <- paste0("ParagraphStyle/", gsub(":", "%3a", source_name, fixed = TRUE))
  source_style[!source_style %in% paragraph_styles] <- NA_character_

  tibble::tibble(
    self = rep_len(xml2::xml_attr(style, "Self"), n),
    name = rep_len(strip_builtin(xml2::xml_attr(style, "Name")), n),
    title = rep_len(xml2::xml_attr(style, "Title"), n),
    title_style = rep_len(xml2::xml_attr(style, "TitleStyle"), n),
    run_in = rep_len(flag("RunIn"), n),
    include_hidden = rep_len(flag("IncludeHidden"), n),
    include_book_documents = rep_len(flag("IncludeBookDocuments"), n),
    create_bookmarks = rep_len(flag("CreateBookmarks"), n),
    numbered_paragraphs = rep_len(xml2::xml_attr(style, "NumberedParagraphs"), n),
    entry = pad(entry_attr("Self")),
    source_name = source_name,
    source_style = if (length(entries) == 0) NA_character_ else source_style,
    level = pad(as.integer(entry_attr("Level")), NA_integer_),
    format_style = pad(strip_builtin(entry_property("FormatStyle"))),
    page_number_style = pad(strip_builtin(entry_property("PageNumberStyle"))),
    separator_style = pad(strip_builtin(entry_property("SeparatorStyle"))),
    page_number_position = pad(entry_attr("PageNumberPosition")),
    separator = pad(strip_builtin(entry_attr("Separator"))),
    sort_alphabetically = pad(entry_attr("SortAlphabet") == "true", NA)
  )
}

empty_toc_styles <- function() {
  tibble::tibble(
    self = character(),
    name = character(),
    title = character(),
    title_style = character(),
    run_in = logical(),
    include_hidden = logical(),
    include_book_documents = logical(),
    create_bookmarks = logical(),
    numbered_paragraphs = character(),
    entry = character(),
    source_name = character(),
    source_style = character(),
    level = integer(),
    format_style = character(),
    page_number_style = character(),
    separator_style = character(),
    page_number_position = character(),
    separator = character(),
    sort_alphabetically = logical()
  )
}
