#' Get text variables from an `idml` object
#'
#' [idml_get_text_variables()] returns one row per text variable defined in
#' `designmap.xml`, in the order listed there. Text variables are placeholders
#' in text that InDesign fills in: running headers (the text of the first or
#' last paragraph with a given style on a page), page and chapter numbers,
#' dates, the file name, or custom text. Built-in variable types are always
#' present in a document.
#'
#' The settings that apply depend on `variable_type`, so columns that don't
#' apply to a variable are `NA`. For example, `applied_paragraph_style` is only
#' set for `"MatchParagraphStyleType"` (running header) variables. The text of
#' each use of a variable is stored in the story, as its current result (see
#' [idml_get_paragraphs()]).
#'
#' @inheritParams idml_get_xml
#' @returns A tibble with columns `self`, `order`, `name`, `variable_type`
#'   (e.g. `"CustomTextType"`, `"MatchParagraphStyleType"`, `"FileNameType"`),
#'   `text_before`, `text_after`, `format`, `scope`, `applied_paragraph_style`
#'   and `applied_character_style` (the `self` of the style), `search_strategy`,
#'   `change_case`, `delete_end_punctuation`, `include_path`,
#'   `include_extension`, `contents` (the text of a custom text variable), and
#'   `n_instances` (the number of times the variable is used in stories).
#' @examples
#' path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
#' idml <- read_idml(path)
#'
#' idml_get_text_variables(idml)
#' @export
idml_get_text_variables <- function(idml, error_call = caller_env()) {
  validate_idml(idml, error_call = error_call)

  designmap <- idml@contents[["designmap.xml"]]
  nodes <- if (is.null(designmap)) {
    empty_nodeset()
  } else {
    xml2::xml_find_all(designmap, "/*/*[local-name() = 'TextVariable']")
  }

  # The settings are in a single child element named after the variable type
  settings <- lapply(
    as.list(nodes),
    function(node) xml2::xml_find_first(node, "./*[contains(name(), 'Preference')]")
  )
  setting <- function(name) {
    vapply(settings, function(node) xml2::xml_attr(node, name), character(1))
  }
  flag <- function(name) {
    value <- setting(name)
    as.logical(ifelse(is.na(value), NA, value == "true"))
  }

  contents <- vapply(
    settings,
    function(node) xml2::xml_text(xml2::xml_find_first(node, "./Properties/Contents")),
    character(1)
  )

  self <- chr_attr(nodes, "Self")

  used <- character()
  for (doc in idml@contents[["Stories"]]) {
    used <- c(used, xml2::xml_attr(
      xml2::xml_find_all(doc, "//TextVariableInstance"),
      "AssociatedTextVariable"
    ))
  }

  tibble::tibble(
    self = self,
    order = seq_along(self),
    name = chr_attr(nodes, "Name"),
    variable_type = chr_attr(nodes, "VariableType"),
    text_before = setting("TextBefore"),
    text_after = setting("TextAfter"),
    format = setting("Format"),
    scope = setting("Scope"),
    applied_paragraph_style = setting("AppliedParagraphStyle"),
    applied_character_style = setting("AppliedCharacterStyle"),
    search_strategy = setting("SearchStrategy"),
    change_case = setting("ChangeCase"),
    delete_end_punctuation = flag("DeleteEndPunctuation"),
    include_path = flag("IncludePath"),
    include_extension = flag("IncludeExtension"),
    contents = ifelse(is.na(contents) | !nzchar(contents), NA_character_, contents),
    n_instances = as.integer(vapply(
      self,
      function(id) sum(used == id, na.rm = TRUE),
      numeric(1),
      USE.NAMES = FALSE
    ))
  )
}
