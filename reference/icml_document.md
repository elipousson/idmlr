# R Markdown output format for InDesign (ICML)

`icml_document()` converts an R Markdown file to ICML with the pandoc
writer of this package (see "The pandoc writer" in
[`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md)).
Use the result as the `content` of
[`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md),
or place it in InDesign.

## Usage

``` r
icml_document(
  dev = "pdf",
  fig_width = 7,
  fig_height = 5,
  dpi = 300,
  style_map = NULL,
  pandoc_names = c("simple", "standard"),
  md_extensions = NULL,
  pandoc_args = NULL,
  keep_md = FALSE
)
```

## Arguments

- dev:

  The graphics device for plots.

- fig_width, fig_height:

  The default size of plots, in inches.

- dpi:

  The resolution of plots from devices with pixels.

- style_map:

  Path to a YAML file with `idml-styles`, to use the style names of a
  template (see
  [`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md)).
  `NULL` for the names of pandoc.

- pandoc_names:

  `"simple"` (default) or `"standard"`: the names of styles, see
  [`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md).
  With `"standard"`, alt text, alignment, and widths in percent are not
  used.

- md_extensions, pandoc_args, keep_md:

  See
  [`rmarkdown::md_document()`](https://pkgs.rstudio.com/rmarkdown/reference/md_document.html).

## Value

An R Markdown output format for
[`rmarkdown::render()`](https://pkgs.rstudio.com/rmarkdown/reference/render.html).

## Details

    output: idmlr::icml_document

## Plots

Plots are PDF files by default, which stay sharp and have the size of
`fig.width` and `fig.height` in InDesign, so text in a plot has the size
it has in R. `dev = "svg"` also works. For pixels, `dev = "ragg_png"`
(ragg package) writes files that have their resolution, but the PNG
device that R uses by default on macOS does not: use the `image_dpi` of
[`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md)
for those.

These chunk options are used:

- `fig.cap`, `fig.alt`: the caption and the alt text.

- `out.width`, `out.height`: a size such as `"3in"`, or a width in
  percent of the text frame. This scales the plot with its text.

- `fig.align`: the alignment of the paragraphs with the image and the
  caption.

- `out.extra`: other attributes, such as `'object-style="Photo"'` for
  the object style of the frame.

knitr's own output for these options is HTML, which is not part of ICML.
Images from
[`knitr::include_graphics()`](https://rdrr.io/pkg/knitr/man/include_graphics.html)
work the same way.

The files of the plots are in a folder next to the ICML file, and the
ICML has links to them, so keep them together. See
[`idml_copy_links()`](https://elipousson.github.io/idmlr/reference/idml_copy_links.md).

## See also

[`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md),
[`read_icml()`](https://elipousson.github.io/idmlr/reference/read_icml.md)

## Examples

``` r
format <- icml_document(fig_width = 5)
if (FALSE) { # \dontrun{
rmarkdown::render("report.Rmd", format)
} # }
```
