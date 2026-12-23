#' R Markdown output format for InDesign (ICML)
#'
#' [icml_document()] converts an R Markdown file to ICML with the pandoc writer of
#' this package (see "The pandoc writer" in [idml_set_story()]). Use the result as
#' the `content` of [idml_set_story()], or place it in InDesign.
#'
#' ```yaml
#' output: idmlr::icml_document
#' ```
#'
#' @section Plots:
#' Plots are PDF files by default, which stay sharp and have the size of
#' `fig.width` and `fig.height` in InDesign, so text in a plot has the size it has
#' in R. `dev = "svg"` also works. For pixels, `dev = "ragg_png"` (ragg package)
#' writes files that have their resolution, but the PNG device that R uses by
#' default on macOS does not: use the `image_dpi` of [idml_set_story()] for those.
#'
#' These chunk options are used:
#'
#' - `fig.cap`, `fig.alt`: the caption and the alt text.
#' - `out.width`, `out.height`: a size such as `"3in"`, or a width in percent of the
#'   text frame. This scales the plot with its text.
#' - `fig.align`: the alignment of the paragraphs with the image and the caption.
#' - `out.extra`: other attributes, such as `'object-style="Photo"'` for the object
#'   style of the frame.
#'
#' knitr's own output for these options is HTML, which is not part of ICML. Images
#' from `knitr::include_graphics()` work the same way.
#'
#' The files of the plots are in a folder next to the ICML file, and the ICML has
#' links to them, so keep them together. See [idml_copy_links()].
#'
#' @param dev The graphics device for plots.
#' @param fig_width,fig_height The default size of plots, in inches.
#' @param dpi The resolution of plots from devices with pixels.
#' @param style_map Path to a YAML file with `idml-styles`, to use the style names
#'   of a template (see [idml_set_story()]). `NULL` for the names of pandoc.
#' @param pandoc_names `"simple"` (default) or `"standard"`: the names of styles, see
#'   [idml_set_story()]. With `"standard"`, alt text, alignment, and widths in
#'   percent are not used.
#' @param md_extensions,pandoc_args,keep_md See [rmarkdown::md_document()].
#' @returns An R Markdown output format for [rmarkdown::render()].
#' @seealso [idml_set_story()], [read_icml()]
#' @examplesIf rlang::is_installed("rmarkdown")
#' format <- icml_document(fig_width = 5)
#' \dontrun{
#' rmarkdown::render("report.Rmd", format)
#' }
#' @export
icml_document <- function(dev = "pdf",
                          fig_width = 7,
                          fig_height = 5,
                          dpi = 300,
                          style_map = NULL,
                          pandoc_names = c("simple", "standard"),
                          md_extensions = NULL,
                          pandoc_args = NULL,
                          keep_md = FALSE) {
  check_installed(c("rmarkdown", "knitr"), reason = "to use `icml_document()`.")
  pandoc_names <- arg_match(pandoc_names)
  check_string(style_map, allow_null = TRUE)
  if (!is.null(style_map) && !file.exists(style_map)) {
    cli_abort("{.arg style_map} must be the path to an existing YAML file.")
  }

  # "to" is a name that knitr and the folder for figures can use. The writer is a
  # second --to, which pandoc uses.
  writer <- system.file("pandoc/icml-styles.lua", package = "idmlr", mustWork = TRUE)
  args <- c(
    "--standalone", "--to", rmarkdown::pandoc_path_arg(writer),
    if (pandoc_names == "standard") c("--metadata", "idml-pandoc-names=standard"),
    if (!is.null(style_map)) {
      c("--metadata-file", rmarkdown::pandoc_path_arg(normalizePath(style_map, winslash = "/")))
    },
    pandoc_args
  )

  rmarkdown::output_format(
    knitr = rmarkdown::knitr_options(
      opts_chunk = list(
        dev = dev, dpi = dpi, fig.width = fig_width, fig.height = fig_height, fig.retina = NULL
      ),
      knit_hooks = list(plot = icml_plot_hook)
    ),
    pandoc = rmarkdown::pandoc_options(
      to = "icml",
      from = rmarkdown::rmarkdown_format(md_extensions),
      args = args,
      ext = ".icml"
    ),
    keep_md = keep_md,
    clean_supporting = FALSE
  )
}

#' Write a plot as a Markdown image with attributes
#' @noRd
icml_plot_hook <- function(x, options) {
  text <- function(value) {
    if (is.null(value) || length(value) == 0 || is.na(value[[1]])) "" else as.character(value[[1]])
  }
  quoted <- function(name, value) {
    value <- text(value)
    if (value == "") {
      return(NULL)
    }
    value <- gsub("\\s+", " ", gsub('(["\\\\])', "\\\\\\1", value))
    sprintf('%s="%s"', name, value)
  }

  align <- text(options$fig.align)
  attributes <- c(
    quoted("width", options$out.width),
    quoted("height", options$out.height),
    quoted("alt", options$fig.alt),
    if (align != "default") quoted("fig-align", align),
    options$out.extra
  )

  path <- paste0(knitr::opts_knit$get("base.url"), x)
  image <- sprintf(
    "![%s](<%s>)%s", text(options$fig.cap), path,
    if (length(attributes) > 0) paste0("{", paste(attributes, collapse = " "), "}") else ""
  )
  link <- text(options$fig.link)
  if (link != "") {
    image <- sprintf("[%s](<%s>)", image, link)
  }
  paste0("\n\n", image, "\n\n")
}
