#' Get the text and applied styles from the stories in an `idml` object
#'
#' [idml_get_paragraphs()] returns the text of every story as a data frame,
#' along with the paragraph and character styles applied to it. Text inside
#' tables is included, with the table and cell it belongs to.
#'
#' IDML groups consecutive paragraphs with the same style into one
#' `ParagraphStyleRange` and separates them with `Br` elements, so paragraphs
#' are numbered by counting `Br` elements, not by counting
#' `ParagraphStyleRange` elements.
#'
#' Style columns hold the style `Self` identifier (e.g.
#' `"ParagraphStyle/Paragraph"`), which can be used to look up the style
#' definition.
#'
#' Page number markers and similar special characters have no text, so they
#' produce a run with `text = ""`. The text of text variables is their current
#' result, as stored in the file.
#'
#' Text in nested structures other than tables (e.g. footnotes) is not
#' separated from the surrounding text and may be ordered approximately.
#'
#' @inheritParams idml_get_xml
#' @param unit Unit for each row of the returned data frame. `"character"`
#'   (default) returns one row per run of text with a single character style.
#'   `"paragraph"` returns one row per paragraph and drops the character style.
#' @returns A data frame with columns:
#'   - `story`: Story identifier.
#'   - `table`, `cell`: Table identifier and cell name for text in a table,
#'     otherwise `NA`.
#'   - `paragraph`: Paragraph number within the story (or within the cell).
#'   - `paragraph_style`: Applied paragraph style.
#'   - `character_style`: Applied character style (only if `unit = "character"`).
#'   - `text`: The text. Empty paragraphs have `""`.
#' @examples
#' path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
#' idml <- read_idml(path)
#'
#' idml_get_paragraphs(idml)
#' idml_get_paragraphs(idml, unit = "paragraph")
#' @export
idml_get_paragraphs <- function(idml,
                                unit = c("character", "paragraph"),
                                error_call = caller_env()) {
  unit <- arg_match(unit, error_call = error_call)

  stories <- idml_get_xml(idml, "Stories", error_call = error_call)

  runs <- purrr::list_rbind(
    lapply(stories, story_text_runs)
  )

  if (nrow(runs) == 0) {
    runs <- empty_text_runs()
  }

  if (unit == "paragraph") {
    runs <- runs_to_paragraphs(runs)
  }

  tibble::as_tibble(runs)
}

empty_text_runs <- function() {
  data.frame(
    story = character(),
    table = character(),
    cell = character(),
    paragraph = integer(),
    paragraph_style = character(),
    character_style = character(),
    text = character(),
    stringsAsFactors = FALSE
  )
}

#' Extract one row per run of text from a story document
#'
#' A run is the text between `Br` elements within one `CharacterStyleRange`.
#' @noRd
story_text_runs <- function(story_doc) {
  story_nodes <- xml2::xml_find_all(story_doc, ".//Story")

  purrr::list_rbind(lapply(story_nodes, function(story) {
    story_id <- xml2::xml_attr(story, "Self")
    ranges <- xml2::xml_find_all(story, ".//CharacterStyleRange")

    rows <- list()
    counters <- list()

    for (range in ranges) {
      cell_node <- xml2::xml_find_first(range, "ancestor::Cell[1]")
      table_node <- xml2::xml_find_first(range, "ancestor::Table[1]")
      para_node <- xml2::xml_find_first(range, "ancestor::ParagraphStyleRange[1]")

      cell <- xml2::xml_attr(cell_node, "Name")
      table <- xml2::xml_attr(table_node, "Self")
      # Cell names are only unique within a table
      container <- paste(table, cell, sep = "|")
      paragraph <- counters[[container]] %||% 1L

      text <- ""
      pieces <- list()
      # TRUE if there is content (even empty content, like a page number marker)
      # after the last Br
      pending <- FALSE

      flush <- function() {
        pieces[[length(pieces) + 1L]] <<- list(paragraph = paragraph, text = text)
        text <<- ""
        pending <<- FALSE
      }

      for (child in xml2::xml_children(range)) {
        nm <- xml2::xml_name(child)

        if (nm == "Content") {
          text <- paste0(text, xml2::xml_text(child))
          pending <- TRUE
        } else if (nm == "TextVariableInstance") {
          # The text of a variable (e.g. a running header) is stored in an
          # attribute
          text <- paste0(text, xml2::xml_attr(child, "ResultText") %|% "")
          pending <- TRUE
        } else if (nm == "Br") {
          flush()
          paragraph <- paragraph + 1L
        }
      }

      # Content after the last Br is its own run. A range with nothing but
      # formatting properties is an empty paragraph. Ranges that only hold other
      # objects (e.g. a table anchor) contribute no text.
      child_names <- xml2::xml_name(xml2::xml_children(range))

      if (pending || all(child_names == "Properties")) {
        flush()
      }

      counters[[container]] <- paragraph

      for (piece in pieces) {
        rows[[length(rows) + 1L]] <- data.frame(
          story = story_id,
          table = table,
          cell = cell,
          paragraph = piece$paragraph,
          paragraph_style = xml2::xml_attr(para_node, "AppliedParagraphStyle"),
          character_style = xml2::xml_attr(range, "AppliedCharacterStyle"),
          text = piece$text,
          stringsAsFactors = FALSE
        )
      }
    }

    purrr::list_rbind(rows)
  }))
}

#' Collapse text runs to one row per paragraph
#' @noRd
runs_to_paragraphs <- function(runs) {
  key <- paste(runs$story, runs$table, runs$cell, runs$paragraph, sep = "\r")
  first <- !duplicated(key)

  paragraphs <- runs[first, setdiff(names(runs), c("character_style", "text")), drop = FALSE]
  paragraphs$text <- vapply(
    split(runs$text, factor(key, levels = unique(key))),
    paste0,
    character(1),
    collapse = ""
  )
  rownames(paragraphs) <- NULL

  paragraphs
}
