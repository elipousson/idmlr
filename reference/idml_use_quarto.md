# Add the Quarto format for InDesign to a project

`idml_use_quarto()` copies a Quarto extension with the format
`idml-icml` to the `_extensions` folder of a project. The format writes
ICML with the pandoc writer of this package (see "The pandoc writer" in
[`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md)),
for use as the `content` of
[`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md)
or to place in InDesign.

## Usage

``` r
idml_use_quarto(path = ".", overwrite = FALSE, error_call = caller_env())
```

## Arguments

- path:

  The folder of the Quarto project, or of the document.

- overwrite:

  Whether to replace the extension if it is already there.

- error_call:

  The execution environment of a currently running function, e.g.
  `caller_env()`. The function will be mentioned in error messages as
  the source of the error. See the `call` argument of
  [`abort()`](https://rlang.r-lib.org/reference/abort.html) for more
  information.

## Value

The path to the extension, invisibly.

## Details

    format: idml-icml

## Compared to Quarto's `icml` format

These work with `idml-icml`, and not with `format: icml`:

- captions, with their numbers, of figures, tables, and listings that
  have a label for cross-references, such as `fig-plot`,

- `fig-align`, `fig-alt`, and `out-width` in percent,

- merged cells and footer rows of tables, for example from the gt
  package,

- the simpler style names, and `idml-styles` with the names of a
  template.

Plots are PDF files by default, which have the size of `fig-width` and
`fig-height` in InDesign.

ICML has one column of text, so the figures of a layout such as
`layout-ncol: 2` are below each other. Callouts have the styles of block
quotes.

## Options

Options of the pandoc writer, such as `idml-styles`, `idml-text-width`,
and `idml-pandoc-names`, go in the YAML header, in `_quarto.yml`, or in
a file from `metadata-files`:

    format: idml-icml
    metadata-files: [styles.yml]

## Updates

The extension is a copy, so run `idml_use_quarto(overwrite = TRUE)`
after an update of this package. It was tested with Quarto 1.11.9.

## See also

[`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md),
[`icml_document()`](https://elipousson.github.io/idmlr/reference/icml_document.md)
for R Markdown

## Examples

``` r
project <- tempfile()
dir.create(project)
idml_use_quarto(project)
list.files(project, recursive = TRUE)
#> [1] "_extensions/idml/_extension.yml"  "_extensions/idml/body.icml"      
#> [3] "_extensions/idml/floats.lua"      "_extensions/idml/icml-styles.lua"
#> [5] "_extensions/idml/writer.lua"     
```
