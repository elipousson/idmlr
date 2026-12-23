#' Check the styles of content against a template
#'
#' [idml_check_content()] lists the styles that the content of an ICML file uses
#' and whether a template has them. Use it before [idml_set_story()] to see which
#' styles would be imported, what to put in a `style_map`, and which entries of a
#' `style_map` do nothing, for example because a name is misspelled.
#'
#' Styles are looked for where [idml_set_story()] does, which includes text in
#' tables and footnotes. Built-in styles such as `[No character style]` are left
#' out, and so are styles of an `override_map`.
#'
#' @inheritParams idml_set_story
#' @param idml An `idml` object: the template.
#' @returns A tibble with a row for each style that is applied in the content,
#'   and for each entry of `style_map` that the content does not use:
#'   - `style_type`: `"paragraph"`, `"character"`, `"table"`, `"cell"`, or
#'     `"object"`. `NA`
#'     for an unused entry of a `style_map` vector that is only a name.
#'   - `name`: The name of the style in the content, with its style group
#'     (`"Group:Style"`), as used under `idml-styles` in a YAML file.
#'   - `status`:
#'     - `"defined"`: the template has the style.
#'     - `"mapped"`: `style_map` changes it to a style that the template has.
#'     - `"missing"`: the template does not have the style and it is not in
#'       `style_map`. [idml_set_story()] imports it, or gives an error with
#'       `styles = "error"`.
#'     - `"missing_target"`: `style_map` changes it to a style that the template
#'       does not have, or to a name that several of its styles have. This is an
#'       error in [idml_set_story()].
#'     - `"unused"`: it is in `style_map` but the content does not use it. This
#'       is normal for a file that is shared by several documents.
#'   - `count`: How many ranges of text, tables, or cells have the style.
#'   - `self`: The `self` of the style in the content. `NA` for `"unused"`.
#'   - `target`: The `self` of the style in the template that is used, or that is
#'     missing. `NA` for `"missing"`. For `"missing_target"` and `"unused"` it
#'     can be a name, as given in a `style_map` vector.
#' @seealso [idml_set_story()], [idml_count_style_usage()]
#' @examples
#' idml <- read_idml(system.file("idml/letter_portrait_standard.idml", package = "idmlr"))
#'
#' icml <- tempfile(fileext = ".icml")
#' writeLines(
#'   c(
#'     '<Document DOMVersion="8.0" Self="doc">',
#'     '  <Story Self="story">',
#'     '    <ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/Header1">',
#'     "      <CharacterStyleRange><Content>Title</Content></CharacterStyleRange>",
#'     "    </ParagraphStyleRange>",
#'     '    <ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/Paragraph">',
#'     "      <CharacterStyleRange><Content>Hello</Content></CharacterStyleRange>",
#'     "    </ParagraphStyleRange>",
#'     "  </Story>",
#'     "</Document>"
#'   ),
#'   icml
#' )
#'
#' idml_check_content(idml, icml)
#' idml_check_content(idml, icml, style_map = c(Header1 = "TableCaption", Header9 = "Paragraph"))
#' @export
idml_check_content <- function(idml,
                               content,
                               style_map = NULL,
                               pandoc_names = c("standard", "simple"),
                               error_call = caller_env()) {
  validate_idml(idml, error_call = error_call)
  check_style_map(style_map, error_call = error_call)
  pandoc_names <- arg_match(pandoc_names, error_call = error_call)

  if (is_string(content)) {
    content <- read_icml(content, error_call = error_call)
  }
  validate_idml(content, error_call = error_call)

  story <- content@contents[["Stories"]][[1]]
  if (is.null(story)) {
    cli_abort("{.arg content} has no story.", call = error_call)
  }

  if (pandoc_names == "simple") {
    content <- simplify_pandoc_content(content)
    story <- content@contents[["Stories"]][[1]]
  }

  used <- applied_styles(story)
  template <- idml_get_styles(idml, type = names(style_types), error_call = error_call)
  map <- match_style_map(style_map, used, content, template, error_call = error_call)

  entry <- match(used$self, map$self)
  target <- map$target[entry]
  is_mapped <- !is.na(entry)
  in_template <- used$self %in% template$self

  status <- ifelse(in_template, "defined", "missing")
  status[is_mapped] <- ifelse(target[is_mapped] %in% template$self, "mapped", "missing_target")
  target[status == "defined"] <- used$self[status == "defined"]

  unused <- map[is.na(map$self), ]

  tibble::tibble(
    style_type = c(used$style_type, unused$style_type),
    name = c(full_style_name(used$self), unused$name),
    status = c(status, rep("unused", nrow(unused))),
    count = c(used$count, rep(0L, nrow(unused))),
    self = c(used$self, unused$self),
    target = c(target, unused$target)
  )
}

#' The name of a style with its group, from its `self`
#' @noRd
full_style_name <- function(self) {
  gsub("%3a", ":", sub("^[A-Za-z]+Style/", "", self), fixed = TRUE)
}

#' Match the entries of a style map to styles applied in content
#' @returns A data frame with a row for each entry: `style_type`, `name`, `self`
#'   (`NA` if the content does not use the style), and `target`.
#' @noRd
match_style_map <- function(style_map, used, content, template, error_call) {
  if (is_style_map_file(style_map)) {
    styles <- read_style_file(style_map, error_call = error_call)
    position <- match(styles$from, used$self)
    encoded <- match(styles$from_encoded, used$self)
    position[is.na(position)] <- encoded[is.na(position)]

    return(data.frame(
      style_type = styles$style_type,
      name = full_style_name(styles$from),
      self = used$self[position],
      target = styles$to,
      stringsAsFactors = FALSE
    ))
  }

  defined <- idml_get_styles(content, type = names(style_types), error_call = error_call)

  rows <- lapply(seq_along(style_map), function(i) {
    key <- names(style_map)[[i]]
    self <- unique(c(
      used$self[used$self == key],
      intersect(defined$self[defined$name == key], used$self)
    ))
    if (length(self) == 0) {
      # Styles that are applied but not defined in the content have no name
      self <- used$self[full_style_name(used$self) == key]
    }
    if (length(self) > 1) {
      cli_abort(
        "{.val {key}} is the name of more than one style in {.arg content}: use its {.field self}.",
        call = error_call
      )
    }

    prefix <- sub("/.*$", "", if (length(self) == 1) self else key)
    type <- names(style_types)[match(prefix, style_types)]
    to <- style_map[[i]]
    found <- template$self[
      (template$self == to | template$name == to) &
        (is.na(type) | template$style_type == type)
    ]

    data.frame(
      style_type = type,
      name = full_style_name(key),
      self = if (length(self) == 1) self else NA_character_,
      target = if (length(found) == 1) found else to,
      stringsAsFactors = FALSE
    )
  })

  if (length(rows) == 0) {
    return(data.frame(
      style_type = character(), name = character(),
      self = character(), target = character()
    ))
  }
  vctrs::vec_rbind(!!!rows)
}
