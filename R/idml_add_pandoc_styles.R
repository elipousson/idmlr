#' Add the styles that pandoc uses to a template
#'
#' [idml_add_pandoc_styles()] adds the paragraph, character, table, cell, and object
#' styles for content from pandoc or Quarto that `idml` does not have. It makes a
#' template that works like a reference document for Word (`--reference-doc`):
#' change how the styles look in InDesign, but keep their names, and the content
#' gets that look with [idml_set_story()], without a `style_map`.
#'
#' `pandoc_names` is the set of styles to add, and it has to be the one that the
#' content uses:
#'
#' - `"simple"` (default): fewer styles, and cell styles for tables. Use it with
#'   content from the pandoc writer of this package, or from `pandoc -t icml` or
#'   Quarto's `format: icml` with `idml_set_story(pandoc_names = "simple")`.
#' - `"standard"`: the styles of pandoc's ICML writer, for `pandoc -t icml` or
#'   Quarto's `format: icml` with the defaults of [idml_set_story()].
#'
#' See [idml_set_story()] for how they differ.
#'
#' Styles that `idml` already has are not changed. The new ones look as pandoc
#' defines them, on top of `[Basic Paragraph]` of `idml`.
#'
#' The new styles are based on each other, so there are fewer to change:
#'
#' - Lists: `BulList > BulList`, `Blockquote > BulList`, and (standard)
#'   `BulList > first` follow `BulList`, and the same for `NumList`. Nested lists
#'   have their own indent.
#' - Text in block quotes and footnotes, and extra paragraphs of list items, follow
#'   `Paragraph`.
#' - Table text follows `TablePar`, including the paragraph style `TableHeader`
#'   (standard: `TablePar > TableHeader`).
#' - Cell styles (simple): `TableHeader` and `TableFooter` follow `Cell`. They set
#'   the paragraph style of the text, and the table style `Table` uses them for
#'   its header, body, and footer rows.
#' - `Bold Code` follows `Code`, `Bold Link` follows `Link`, and so on.
#' - Object styles (simple): `Figure Image` for the frames of images in figures, and
#'   `Inline Image` for other images. Use them for strokes, text wrap, and so on.
#'
#' Each heading, `Header1` to `Header6`, is separate. If `idml` already has one of
#' the styles that others follow, the new ones follow that.
#'
#' Styles have to keep the exact names, such as `Header1`, and can't be moved to a
#' style group, because the group is part of the name. For a template with other
#' names, use the `style_map` of [idml_set_story()], or [idml_rename_styles()].
#'
#' @section Which styles are added:
#' pandoc makes up a name for each combination of nested elements, like
#' `BulList > NumList > BulList`, so there is no complete list. The styles are those
#' for headings, paragraphs, block quotes, code blocks, definition lists, figures,
#' captions, footnotes, and tables, for lists in lists, and for common
#' combinations of character styles. They were made with pandoc 3.13.
#'
#' Other styles, including those from the `custom-style` of a div or span, are
#' still imported from the content by [idml_set_story()]. Use
#' [idml_check_content()] to see which ones a document needs.
#'
#' @inheritParams idml_get_xml
#' @param pandoc_names The set of styles: `"simple"` (default) or `"standard"`.
#' @returns A new `idml` object. Use [write_idml()] to save it.
#' @seealso [idml_check_content()], [idml_set_story()], [idml_import_styles()]
#' @examples
#' idml <- read_idml(system.file("idml/letter_portrait_standard.idml", package = "idmlr"))
#' reference <- idml_add_pandoc_styles(idml)
#'
#' setdiff(
#'   idml_get_styles(reference, type = "paragraph")$name,
#'   idml_get_styles(idml, type = "paragraph")$name
#' )
#' @export
idml_add_pandoc_styles <- function(idml,
                                   pandoc_names = c("simple", "standard"),
                                   error_call = caller_env()) {
  validate_idml(idml, error_call = error_call)
  pandoc_names <- arg_match(pandoc_names, error_call = error_call)

  file <- sprintf("pandoc/styles-%s.icml", pandoc_names)
  pandoc <- read_icml(system.file(file, package = "idmlr", mustWork = TRUE))
  types <- names(style_types)
  styles <- idml_get_styles(pandoc, type = types)
  styles <- styles$self[!grepl("$ID/", styles$self, fixed = TRUE)]
  missing <- setdiff(styles, idml_get_styles(idml, type = types, error_call = error_call)$self)

  if (length(missing) == 0) {
    return(idml)
  }

  idml_import_styles(idml, pandoc, styles = missing, error_call = error_call)
}
