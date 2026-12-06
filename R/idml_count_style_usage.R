#' Count how often styles are used
#'
#' [idml_count_style_usage()] counts where the styles of an `idml` object are
#' applied, with one row for each style. Styles that are applied in the
#' document but are not defined in it are included with `defined = FALSE`.
#'
#' @section What is counted:
#' - Paragraph styles: paragraphs in stories, including text in tables and on
#'   parent pages. Consecutive paragraphs with the same style are counted
#'   separately (see [idml_get_paragraphs()]). A paragraph that only holds a
#'   table or other anchored object, with no text, is not counted.
#' - Character styles: runs of text with one character style. A run is split at
#'   paragraph breaks.
#' - Object styles: page items on document spreads and parent pages, and
#'   objects anchored inside text (see [idml_get_page_items()]).
#' - Table and cell styles: tables and cells in stories.
#'
#' Pages are not reported. A story can run through frames on many pages, and
#' IDML does not record which page each paragraph is on, so the page of a
#' paragraph style can't be determined reliably. To see where text frames are,
#' use [idml_get_page_items()].
#'
#' A count of `0` does not always mean a style is safe to delete: check
#' `n_referenced_by` first, because other styles may depend on it (see
#' [idml_get_style_dependencies()] for which).
#'
#' @inheritParams idml_get_styles
#' @param type Types of style to count. Defaults to all types except TOC styles.
#' @returns A tibble with columns:
#'   - `style_type`, `self`, `name`, `group`, `is_default`: As in
#'     [idml_get_styles()]. `name` and `group` are `NA` for styles that are not
#'     defined.
#'   - `defined`: `FALSE` for styles that are applied in the document but not
#'     defined in `Styles.xml`.
#'   - `count`: The number of times the style is applied (see above).
#'   - `n_stories`: The number of stories the style is used in. `NA` for object
#'     styles.
#'   - `n_characters`: The number of characters of text with the style. `NA` for
#'     object, table, and cell styles.
#'   - `n_based_on`, `n_next_style`: The number of styles that are based on the
#'     style, or that have it as their next style.
#'   - `n_referenced_by`: The number of other styles that refer to the style in
#'     any way, including `based_on` and `next_style` and also references such
#'     as a bullet's character style, a table style's cell styles, or the
#'     paragraph styles formatted by a TOC style (see
#'     [idml_get_style_dependencies()]).
#' @examples
#' path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
#' idml <- read_idml(path)
#'
#' idml_count_style_usage(idml)
#' @export
idml_count_style_usage <- function(idml,
                                   type = c(
                                     "paragraph", "character", "object",
                                     "table", "cell"
                                   ),
                                   error_call = caller_env()) {
  type <- arg_match(type, c("paragraph", "character", "object", "table", "cell"), multiple = TRUE, error_call = error_call)

  styles <- idml_get_styles(idml, type = type, error_call = error_call)
  usage <- style_usage(idml, type, error_call = error_call)

  defined <- styles[c("style_type", "self", "name", "group", "is_default")]
  defined$defined <- rep(TRUE, nrow(defined))

  missing <- usage[!(usage$self %in% styles$self), c("style_type", "self")]
  if (nrow(missing) > 0) {
    missing$name <- NA_character_
    missing$group <- NA_character_
    missing$is_default <- grepl("$ID/", missing$self, fixed = TRUE)
    missing$defined <- FALSE
  }

  result <- vctrs::vec_rbind(as.data.frame(defined), as.data.frame(missing))
  result <- merge_usage(result, usage)

  result$n_based_on <- count_references(result$self, styles$based_on)
  result$n_next_style <- count_references(result$self, styles[["next_style"]])

  dependencies <- idml_get_style_dependencies(idml, error_call = error_call)
  dependencies <- dependencies[dependencies$source != dependencies$target, ]
  result$n_referenced_by <- vapply(
    result$self,
    function(self) length(unique(dependencies$source[dependencies$target == self])),
    integer(1),
    USE.NAMES = FALSE
  )

  columns <- c(
    "style_type", "self", "name", "group", "is_default", "defined", "count",
    "n_stories", "n_characters", "n_based_on", "n_next_style", "n_referenced_by"
  )

  tibble::as_tibble(result[columns])
}

#' Usage counts from content, one row per style that is applied
#' @noRd
style_usage <- function(idml, type, error_call) {
  usage <- list()

  if (any(c("paragraph", "character") %in% type)) {
    runs <- idml_get_paragraphs(idml, unit = "character", error_call = error_call)

    if ("paragraph" %in% type) {
      paragraphs <- runs_to_paragraphs(as.data.frame(runs))
      usage$paragraph <- usage_counts("paragraph", paragraphs$paragraph_style, paragraphs$story, nchar(paragraphs$text))
    }

    if ("character" %in% type) {
      usage$character <- usage_counts("character", runs$character_style, runs$story, nchar(runs$text))
    }
  }

  if ("object" %in% type) {
    items <- idml_get_page_items(idml, error_call = error_call)
    usage$object <- usage_counts("object", items$applied_object_style)
  }

  if (any(c("table", "cell") %in% type)) {
    tables <- story_table_styles(idml)

    if ("table" %in% type) {
      usage$table <- usage_counts("table", tables$table_style, tables$story)
    }

    if ("cell" %in% type) {
      usage$cell <- usage_counts("cell", tables$cell_style, tables$cell_story)
    }
  }

  usage <- vctrs::vec_rbind(!!!usage)

  if (nrow(usage) == 0) {
    usage <- data.frame(
      style_type = character(),
      self = character(),
      count = integer(),
      n_stories = integer(),
      n_characters = integer(),
      stringsAsFactors = FALSE
    )
  }

  usage
}

#' Count applications of each style
#' @noRd
usage_counts <- function(type, style, story = NULL, characters = NULL) {
  keep <- !is.na(style)
  style <- style[keep]
  story <- story[keep]
  characters <- characters[keep]

  selves <- unique(style)
  by_style <- factor(style, levels = selves)

  data.frame(
    style_type = rep(type, length(selves)),
    self = selves,
    count = as.integer(table(by_style)),
    n_stories = if (is.null(story)) {
      rep(NA_integer_, length(selves))
    } else {
      as.integer(vapply(split(story, by_style), function(x) length(unique(x)), integer(1)))
    },
    n_characters = if (is.null(characters)) {
      rep(NA_integer_, length(selves))
    } else {
      as.integer(vapply(split(characters, by_style), sum, numeric(1)))
    },
    stringsAsFactors = FALSE
  )
}

#' Table and cell style applications in stories
#' @returns A list with the vectors `table_style`, `story` (for each table),
#'   `cell_style`, and `cell_story` (for each cell).
#' @noRd
story_table_styles <- function(idml) {
  stories <- idml@contents[["Stories"]] %||% list()
  result <- list(table_style = character(), story = character(), cell_style = character(), cell_story = character())

  for (doc in stories) {
    tables <- xml2::xml_find_all(doc, ".//Table")
    cells <- xml2::xml_find_all(doc, ".//Cell")
    story_of <- function(nodes) {
      xml2::xml_attr(xml2::xml_find_first(nodes, "ancestor::Story"), "Self")
    }

    result$table_style <- c(result$table_style, xml2::xml_attr(tables, "AppliedTableStyle"))
    result$story <- c(result$story, if (length(tables)) story_of(tables) else character())
    result$cell_style <- c(result$cell_style, xml2::xml_attr(cells, "AppliedCellStyle"))
    result$cell_story <- c(result$cell_story, if (length(cells)) story_of(cells) else character())
  }

  result
}

#' Add usage counts to the style rows, with 0 for styles that are never applied
#' @noRd
merge_usage <- function(styles, usage) {
  position <- match(paste(styles$style_type, styles$self), paste(usage$style_type, usage$self))
  count <- usage$count[position]
  count[is.na(count)] <- 0L

  styles$count <- count
  styles$n_stories <- usage$n_stories[position]
  styles$n_characters <- usage$n_characters[position]

  # Styles that are never applied have no stories or characters, but only for
  # the types where these are counted
  zero <- is.na(position)
  styles$n_stories[zero & styles$style_type %in% c("paragraph", "character", "table", "cell")] <- 0L
  styles$n_characters[zero & styles$style_type %in% c("paragraph", "character")] <- 0L

  styles
}

#' How many times each style is referenced
#' @noRd
count_references <- function(selves, references) {
  references <- references[!is.na(references)]

  as.integer(vapply(selves, function(self) sum(references == self), numeric(1)))
}
