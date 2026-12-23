# Add the styles that pandoc uses to a template

`idml_add_pandoc_styles()` adds the paragraph, character, table, cell,
and object styles for content from pandoc or Quarto that `idml` does not
have. It makes a template that works like a reference document for Word
(`--reference-doc`): change how the styles look in InDesign, but keep
their names, and the content gets that look with
[`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md),
without a `style_map`.

## Usage

``` r
idml_add_pandoc_styles(
  idml,
  pandoc_names = c("simple", "standard"),
  error_call = caller_env()
)
```

## Arguments

- idml:

  An [idml](https://elipousson.github.io/idmlr/reference/idml.md) object
  created with
  [`read_idml()`](https://elipousson.github.io/idmlr/reference/read_idml.md).

- pandoc_names:

  The set of styles: `"simple"` (default) or `"standard"`.

- error_call:

  The execution environment of a currently running function, e.g.
  `caller_env()`. The function will be mentioned in error messages as
  the source of the error. See the `call` argument of
  [`abort()`](https://rlang.r-lib.org/reference/abort.html) for more
  information.

## Value

A new `idml` object. Use
[`write_idml()`](https://elipousson.github.io/idmlr/reference/write_idml.md)
to save it.

## Details

`pandoc_names` is the set of styles to add, and it has to be the one
that the content uses:

- `"simple"` (default): fewer styles, and cell styles for tables. Use it
  with content from the pandoc writer of this package, or from
  `pandoc -t icml` or Quarto's `format: icml` with
  `idml_set_story(pandoc_names = "simple")`.

- `"standard"`: the styles of pandoc's ICML writer, for `pandoc -t icml`
  or Quarto's `format: icml` with the defaults of
  [`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md).

See
[`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md)
for how they differ.

Styles that `idml` already has are not changed. The new ones look as
pandoc defines them, on top of `[Basic Paragraph]` of `idml`.

The new styles are based on each other, so there are fewer to change:

- Lists: `BulList > BulList`, `Blockquote > BulList`, and (standard)
  `BulList > first` follow `BulList`, and the same for `NumList`. Nested
  lists have their own indent.

- Text in block quotes and footnotes, and extra paragraphs of list
  items, follow `Paragraph`.

- Table text follows `TablePar`, including the paragraph style
  `TableHeader` (standard: `TablePar > TableHeader`).

- Cell styles (simple): `TableHeader` and `TableFooter` follow `Cell`.
  They set the paragraph style of the text, and the table style `Table`
  uses them for its header, body, and footer rows.

- `Bold Code` follows `Code`, `Bold Link` follows `Link`, and so on.

- Object styles (simple): `Figure Image` for the frames of images in
  figures, and `Inline Image` for other images. Use them for strokes,
  text wrap, and so on.

Each heading, `Header1` to `Header6`, is separate. If `idml` already has
one of the styles that others follow, the new ones follow that.

Styles have to keep the exact names, such as `Header1`, and can't be
moved to a style group, because the group is part of the name. For a
template with other names, use the `style_map` of
[`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md),
or
[`idml_rename_styles()`](https://elipousson.github.io/idmlr/reference/idml_rename_styles.md).

## Which styles are added

pandoc makes up a name for each combination of nested elements, like
`BulList > NumList > BulList`, so there is no complete list. The styles
are those for headings, paragraphs, block quotes, code blocks,
definition lists, figures, captions, footnotes, and tables, for lists in
lists, and for common combinations of character styles. They were made
with pandoc 3.13.

Other styles, including those from the `custom-style` of a div or span,
are still imported from the content by
[`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md).
Use
[`idml_check_content()`](https://elipousson.github.io/idmlr/reference/idml_check_content.md)
to see which ones a document needs.

## See also

[`idml_check_content()`](https://elipousson.github.io/idmlr/reference/idml_check_content.md),
[`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md),
[`idml_import_styles()`](https://elipousson.github.io/idmlr/reference/idml_import_styles.md)

## Examples

``` r
idml <- read_idml(system.file("idml/letter_portrait_standard.idml", package = "idmlr"))
reference <- idml_add_pandoc_styles(idml)

setdiff(
  idml_get_styles(reference, type = "paragraph")$name,
  idml_get_styles(idml, type = "paragraph")$name
)
#>  [1] "Blockquote > Blockquote > Paragraph" "Blockquote > BulList"               
#>  [3] "Blockquote > NumList"                "Blockquote > Paragraph"             
#>  [5] "BulList"                             "BulList > BulList"                  
#>  [7] "BulList > BulList > BulList"         "BulList > NumList"                  
#>  [9] "BulList > Paragraph"                 "BulList > subParagraph > Paragraph" 
#> [11] "Caption"                             "CodeBlock"                          
#> [13] "DefListDef"                          "DefListTerm"                        
#> [15] "Figure"                              "Footnote > Paragraph"               
#> [17] "Header1"                             "Header2"                            
#> [19] "Header3"                             "Header4"                            
#> [21] "Header5"                             "Header6"                            
#> [23] "NumList"                             "NumList > BulList"                  
#> [25] "NumList > NumList"                   "NumList > Paragraph"                
#> [27] "NumList > subParagraph > Paragraph"  "TableHeader"                        
```
