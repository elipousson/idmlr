#' Get stories from an `idml` object
#'
#' [idml_get_stories()] returns one row per story, in the order listed in
#' `designmap.xml`. A story holds the text; text frames on spreads and parent
#' pages point to it (`parent_story` in [idml_get_page_items()]). Use
#' [idml_get_paragraphs()] for the text itself.
#'
#' A story with `n_text_frames = 0` is not placed in any text frame on a
#' spread or parent page. That does not always mean it is unused: text in
#' anchored (inline) frames, footnotes and endnotes is reached from another
#' story, and the unplaced XML in the backing story is not included here (see
#' [idml_get_xml_elements()]).
#'
#' @inheritParams idml_get_xml
#' @returns A tibble with columns `self`, `file`, `order`, `story_title`
#'   (`NA` if the story has no title), `user_text` (`FALSE` for stories InDesign
#'   creates itself), `is_endnote_story`, `applied_toc_style`, `n_paragraphs`
#'   and `n_characters` (from [idml_get_paragraphs()]; paragraphs in table cells
#'   are included), `n_text_frames` (text frames on spreads and parent pages
#'   that show the story), and `n_pages` (document pages those frames are on).
#' @examples
#' path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
#' idml <- read_idml(path)
#'
#' idml_get_stories(idml)
#' @export
idml_get_stories <- function(idml, error_call = caller_env()) {
  validate_idml(idml, error_call = error_call)

  docs <- idml@contents[["Stories"]] %||% list()
  files <- names(docs)

  if (length(files) == 0) {
    return(empty_stories())
  }

  rank <- unname(designmap_order(idml, "Story")[files])
  rank[is.na(rank)] <- length(files) + seq_len(sum(is.na(rank)))
  files <- files[order(rank)]

  nodes <- lapply(files, function(file) {
    xml2::xml_find_first(docs[[file]], ".//Story")
  })
  attr <- function(name) {
    vapply(nodes, function(node) xml2::xml_attr(node, name), character(1))
  }
  flag <- function(name) {
    value <- attr(name)
    as.logical(ifelse(is.na(value), NA, value == "true"))
  }

  self <- attr("Self")

  paragraphs <- idml_get_paragraphs(idml, unit = "paragraph", error_call = error_call)
  items <- idml_get_page_items(idml, error_call = error_call)
  frames <- items[!is.na(items$parent_story), ]
  doc_frames <- frames[frames$source == "document" & !is.na(frames$page), ]

  count <- function(x, ids) {
    as.integer(vapply(ids, function(id) sum(x == id, na.rm = TRUE), numeric(1), USE.NAMES = FALSE))
  }

  title <- attr("StoryTitle")
  title[!is.na(title) & title %in% c("", "$ID/")] <- NA_character_

  tibble::tibble(
    self = self,
    file = files,
    order = seq_along(files),
    story_title = title,
    user_text = flag("UserText"),
    is_endnote_story = flag("IsEndnoteStory"),
    applied_toc_style = {
      toc <- attr("AppliedTOCStyle")
      toc[toc %in% "n"] <- NA_character_
      toc
    },
    n_paragraphs = count(paragraphs$story, self),
    n_characters = as.integer(vapply(
      self,
      function(id) sum(nchar(paragraphs$text[paragraphs$story == id]), na.rm = TRUE),
      numeric(1),
      USE.NAMES = FALSE
    )),
    n_text_frames = count(frames$parent_story, self),
    n_pages = as.integer(vapply(
      self,
      function(id) length(unique(doc_frames$page[doc_frames$parent_story == id])),
      numeric(1),
      USE.NAMES = FALSE
    ))
  )
}

empty_stories <- function() {
  tibble::tibble(
    self = character(),
    file = character(),
    order = integer(),
    story_title = character(),
    user_text = logical(),
    is_endnote_story = logical(),
    applied_toc_style = character(),
    n_paragraphs = integer(),
    n_characters = integer(),
    n_text_frames = integer(),
    n_pages = integer()
  )
}
