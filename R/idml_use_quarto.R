#' Add the Quarto format for InDesign to a project
#'
#' [idml_use_quarto()] copies a Quarto extension with the format `idml-icml` to the
#' `_extensions` folder of a project. The format writes ICML with the pandoc writer
#' of this package (see "The pandoc writer" in [idml_set_story()]), for use as the
#' `content` of [idml_set_story()] or to place in InDesign.
#'
#' ```yaml
#' format: idml-icml
#' ```
#'
#' @section Compared to Quarto's `icml` format:
#' These work with `idml-icml`, and not with `format: icml`:
#'
#' - captions, with their numbers, of figures, tables, and listings that have a label
#'   for cross-references, such as `fig-plot`,
#' - `fig-align`, `fig-alt`, and `out-width` in percent,
#' - merged cells and footer rows of tables, for example from the gt package,
#' - the simpler style names, and `idml-styles` with the names of a template.
#'
#' Plots are PDF files by default, which have the size of `fig-width` and
#' `fig-height` in InDesign.
#'
#' ICML has one column of text, so the figures of a layout such as `layout-ncol: 2`
#' are below each other. Callouts have the styles of block quotes.
#'
#' @section Options:
#' Options of the pandoc writer, such as `idml-styles`, `idml-text-width`, and
#' `idml-pandoc-names`, go in the YAML header, in `_quarto.yml`, or in a file from
#' `metadata-files`:
#'
#' ```yaml
#' format: idml-icml
#' metadata-files: [styles.yml]
#' ```
#'
#' @section Updates:
#' The extension is a copy, so run `idml_use_quarto(overwrite = TRUE)` after an
#' update of this package. It was tested with Quarto 1.11.9.
#'
#' @param path The folder of the Quarto project, or of the document.
#' @param overwrite Whether to replace the extension if it is already there.
#' @inheritParams rlang::args_error_context
#' @returns The path to the extension, invisibly.
#' @seealso [idml_set_story()], [icml_document()] for R Markdown
#' @examples
#' project <- tempfile()
#' dir.create(project)
#' idml_use_quarto(project)
#' list.files(project, recursive = TRUE)
#' @export
idml_use_quarto <- function(path = ".", overwrite = FALSE, error_call = caller_env()) {
  check_string(path, call = error_call)
  check_bool(overwrite, call = error_call)
  if (!dir.exists(path)) {
    cli_abort("{.arg path} must be an existing folder.", call = error_call)
  }

  files <- c(
    list.files(system.file("quarto", package = "idmlr", mustWork = TRUE), full.names = TRUE),
    system.file("pandoc/icml-styles.lua", package = "idmlr", mustWork = TRUE)
  )
  extension <- file.path(path, "_extensions", "idml")
  to <- file.path(extension, basename(files))
  if (any(file.exists(to)) && !overwrite) {
    cli_abort(
      c(
        "The extension is already in {.path {extension}}.",
        "i" = "Use {.code overwrite = TRUE} to replace it."
      ),
      call = error_call
    )
  }

  dir.create(extension, recursive = TRUE, showWarnings = FALSE)
  if (!all(file.copy(files, to, overwrite = overwrite))) {
    cli_abort("Can't copy the extension to {.path {extension}}.", call = error_call)
  }
  invisible(extension)
}
