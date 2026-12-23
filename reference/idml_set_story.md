# Replace the content of a story with content from an ICML file

`idml_set_story()` puts the text of an ICML file (see
[`read_icml()`](https://elipousson.github.io/idmlr/reference/read_icml.md))
into a story of an `idml` object, in place of what the story held. This
is how to reflow a document written in Markdown into an InDesign
template: pandoc or Quarto write the ICML (`pandoc -t icml`), and the
text frames of the template, which hold the story, do the layout.

## Usage

``` r
idml_set_story(
  idml,
  story,
  content,
  styles = c("import", "error"),
  style_map = NULL,
  overrides = c("keep", "clear"),
  override_map = NULL,
  image_dir = NULL,
  fit_images = TRUE,
  image_dpi = NULL,
  pandoc_names = c("standard", "simple"),
  error_call = caller_env()
)
```

## Arguments

- idml:

  An [idml](https://elipousson.github.io/idmlr/reference/idml.md) object
  created with
  [`read_idml()`](https://elipousson.github.io/idmlr/reference/read_idml.md).

- story:

  The `self` of the story to replace (see
  [`idml_get_stories()`](https://elipousson.github.io/idmlr/reference/idml_get_stories.md)).

- content:

  An `idml` object from
  [`read_icml()`](https://elipousson.github.io/idmlr/reference/read_icml.md),
  or the path to an ICML file.

- styles:

  What to do with styles of the content that are not defined in `idml`:
  `"import"` (default) or `"error"`.

- style_map:

  A named character vector that maps styles of the content (the names)
  to styles of `idml` (the values), or the path to a YAML file with
  `idml-styles` (see "Styles of a template with other names"). Reading a
  file needs the yaml12 package.

- overrides:

  What to do with local formatting of the content: `"keep"` (default) or
  `"clear"`.

- override_map:

  A named character vector that maps an attribute and its value
  (`"Position=Superscript"`) to a paragraph or character style.

- image_dir:

  The folder that links to images in `content` are relative to. Defaults
  to the folder of the ICML file. Set it to the folder of the Markdown
  file if that is a different one.

- fit_images:

  Whether to make images that are larger than the text frames smaller
  (see "Images").

- image_dpi:

  The resolution of PNG and JPEG images that do not have one in the
  file, for example the `dpi` of plots from R (see "Images"). `NULL`
  (default) for 72, as in pandoc.

- pandoc_names:

  The names to use for styles of content from pandoc: `"standard"`
  (default) keeps the names that pandoc's ICML writer gives them, and
  `"simple"` changes them (see "Simpler style names"). Use the same as
  in
  [`idml_add_pandoc_styles()`](https://elipousson.github.io/idmlr/reference/idml_add_pandoc_styles.md).

- error_call:

  The execution environment of a currently running function, e.g.
  `caller_env()`. The function will be mentioned in error messages as
  the source of the error. See the `call` argument of
  [`abort()`](https://rlang.r-lib.org/reference/abort.html) for more
  information.

## Value

A new `idml` object.

## Details

The story keeps its `Self` and its story preferences, so the text frames
that show it, and anything else that refers to it, are not changed.
Paragraphs, tables, footnotes, anchored images, and hyperlinks of the
new content replace the old content. Hyperlinks of the old content, and
their destinations if nothing else uses them, are removed from
`designmap.xml`.

## Styles

The content refers to styles by `self`, such as
`"ParagraphStyle/Header1"`. Use `style_map` to change the styles the
content uses to styles of the template, for example
`c("ParagraphStyle/Header1" = "ParagraphStyle/Heading 1")`. Names
(`"Header1"`) can be used in place of `self` if they are only used by
one type of style. The mapping is applied first.

Styles the content still uses that are not defined in `idml` are then
handled by `styles`:

- `"import"`: they are copied from the content with
  [`idml_import_styles()`](https://elipousson.github.io/idmlr/reference/idml_import_styles.md),
  including the styles and colors they depend on. Styles that exist in
  `idml` are never changed.

- `"error"`: it is an error if there are any.

## Style names from pandoc and Quarto

pandoc names the styles itself (`"Header1"`, `"BulList > first"`), and
the `custom-style` of a div only goes in front of them: a paragraph in
`::: {custom-style="Body Text"}` has the style
`"Body Text > Paragraph"`.

The simplest way to use them is a template with styles of the same
names, which then works like a reference document for Word: the look of
the styles comes from the template.
[`idml_add_pandoc_styles()`](https://elipousson.github.io/idmlr/reference/idml_add_pandoc_styles.md)
adds them to a template.

## Simpler style names

pandoc's ICML writer has more styles than InDesign needs. With
`pandoc_names = "simple"`, these are changed before `style_map` is
applied, so use the simple names in `style_map`:

- The first item of a list has the same style as the others:
  `"BulList"`, not `"BulList > first"`. For space around a list but not
  between its items, set the space between paragraphs with the same
  style in InDesign (CC 2019 or later). `"NumList > beginsWith-3"` is
  `"NumList"`. The numbers do not change.

- Text in tables has the style `"TablePar"` or `"TableHeader"`, with the
  alignment as local formatting, in place of
  `"TablePar > TableHeader > RightAlign"` and so on. Cells in the header
  row have the cell style `"TableHeader"`, and others `"Cell"`.

- Frames of images have the object style `"Figure Image"` (in a figure)
  or `"Inline Image"`, unless they have an `object-style`.

`overrides = "clear"` also removes the alignment.

## The pandoc writer

pandoc's ICML writer does not support merged cells, more than one header
row, footer rows, a `custom-style` for a cell, or alt text, alignment,
or a width in percent for images. This package has a writer for pandoc
that does. It is the file
`system.file("pandoc/icml-styles.lua", package = "idmlr")`:

    pandoc -s -t icml-styles.lua doc.md -o doc.icml

It writes the simple names (see above), with the cell style
`"TableFooter"` for footer rows, so `pandoc_names` makes no difference.
Put `idml-pandoc-names: standard` in the metadata of the document to get
the same ICML as from pandoc.
[`icml_document()`](https://elipousson.github.io/idmlr/reference/icml_document.md)
uses the writer for R Markdown, and
[`idml_use_quarto()`](https://elipousson.github.io/idmlr/reference/idml_use_quarto.md)
adds a format that uses it to a Quarto project. With Quarto's own
`format: icml`, use `pandoc_names = "simple"`.

The writer can also use the names of a template, with a file as
described in "Styles of a template with other names", for example to
place the ICML in InDesign directly:

    pandoc -s -t icml-styles.lua --metadata-file styles.yml doc.md -o doc.icml

pandoc reads the names as Markdown, so for the writer, put a name with
characters that mean something in Markdown in backticks
(`` "`Note -- small`" ``). `style_map` removes the backticks.

## Styles of a template with other names

For a template with other names, list the styles to use instead in a
YAML file, which can be shared by all documents for the template:

    idml-styles:
      paragraph:
        Header1: "Headings:Heading 1"
        "Body Text > Paragraph": Body Text
      character:
        Bold: Strong

The keys are `paragraph`, `character`, `table`, `cell`, and `object`. A
style in a style group is `"Group:Style"`. Use the file as the
`style_map`, with ICML from `pandoc -t icml` or from Quarto's
`format: icml`. Styles in the file that the content does not have are
skipped, but it is an error if the content has a style and `idml` lacks
the style to use instead.
[`idml_check_content()`](https://elipousson.github.io/idmlr/reference/idml_check_content.md)
shows both.

## Local formatting (overrides)

ICML from pandoc has formatting applied directly to text on top of the
styles, which InDesign shows as overrides: for example
`NumberingContinue` (so a list restarts) on the first paragraph of a
list, and `Position = "Superscript"` on a footnote marker. `overrides`
decides what happens to it:

- `"keep"` (default) keeps all of it.

- `"clear"` removes everything on paragraph and character ranges except
  the applied styles. Lists no longer restart, so a second numbered list
  continues the numbering of the first; use `override_map` first for
  what should become a style.

`override_map` turns a local formatting attribute into a style, before
`overrides` is applied. It is a named character vector with names like
`"Position=Superscript"` (an attribute and its value) and values that
are styles, for example
`c("Position=Superscript" = "CharacterStyle/Superscript")`. Ranges with
the attribute get the style and lose the attribute. Character styles are
only applied to ranges that have no character style yet. Styles that are
not in `idml` are imported like other styles (see above).

## Images

Images in the content are links to files. pandoc and Quarto write the
links as they are in the Markdown file, usually relative to it, but
InDesign needs to know where the files are, so links to relative paths
are changed to full paths in `image_dir`. There is a warning if a file
does not exist. Links to web addresses are not changed. Use
[`idml_copy_links()`](https://elipousson.github.io/idmlr/reference/idml_copy_links.md)
to collect the files of a document in one folder.

pandoc gives images the size of the file, or the `width` and `height` in
the Markdown file. With `fit_images = TRUE`, images that are wider than
the text frames of the story (a column of the narrowest one) or higher
than the highest one are made smaller to fit. Smaller images are not
changed. Indents of paragraphs and the width of table cells are not
taken into account.

Some programs write PNG and JPEG files without a resolution, such as R's
default PNG device on macOS, which Quarto uses for plots. pandoc uses 72
pixels per inch for those, which is too large for most plots: set
`image_dpi` to the resolution of the plots (96 is the default in
Quarto). It is not used for images with another size in the ICML, from
the file or from a `width`. PDF and SVG files always have the right
size, so they are better for plots: `fig-format: pdf` in Quarto, or the
formats from
[`idml_use_quarto()`](https://elipousson.github.io/idmlr/reference/idml_use_quarto.md)
and
[`icml_document()`](https://elipousson.github.io/idmlr/reference/icml_document.md),
where it is the default.

With pandoc 3.9.0.1 or later, `![](map.png){object-style="Photo"}` gives
the frame of an image the object style `"Photo"`. Object styles are
mapped and imported like other styles. The size of the frame does not
come from the object style.

pandoc's ICML writer ignores a width in percent, and leaves out the alt
text. The pandoc writer of this package (see "The pandoc writer")
supports both:

- `![](map.png){width=50%}` is half the width of a column of the text
  frame. The story needs a text frame before the content is added. To
  place the ICML in InDesign directly, give the width of the text in the
  metadata, such as `idml-text-width: 6.5in`.

- The alt text of an image is in its Object Export Options in InDesign.
  For a figure, where the text in the brackets is the caption, use
  `![Caption](map.png){alt="Alt text"}`. A figure without it has no alt
  text, so the caption is not read twice. `fig-alt` works too.

- `![Caption](map.png){fig-align="center"}` aligns the paragraphs with
  the image and the caption. The values are `left`, `center`, and
  `right`.

## What is not handled

Only one story of the content is used. IDs of the content are renumbered
if the template already uses them. The new `idml` has not been opened in
InDesign.

## See also

[`idml_add_pandoc_styles()`](https://elipousson.github.io/idmlr/reference/idml_add_pandoc_styles.md),
[`idml_check_content()`](https://elipousson.github.io/idmlr/reference/idml_check_content.md),
[`idml_copy_links()`](https://elipousson.github.io/idmlr/reference/idml_copy_links.md),
[`read_icml()`](https://elipousson.github.io/idmlr/reference/read_icml.md),
[`idml_import_styles()`](https://elipousson.github.io/idmlr/reference/idml_import_styles.md),
[`idml_get_stories()`](https://elipousson.github.io/idmlr/reference/idml_get_stories.md)

## Examples

``` r
idml <- read_idml(system.file("idml/letter_portrait_standard.idml", package = "idmlr"))

icml <- tempfile(fileext = ".icml")
writeLines(
  c(
    '<Document DOMVersion="8.0" Self="doc">',
    '  <RootParagraphStyleGroup Self="p">',
    '    <ParagraphStyle Self="ParagraphStyle/Paragraph" Name="Paragraph"/>',
    "  </RootParagraphStyleGroup>",
    '  <Story Self="story">',
    '    <ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/Paragraph">',
    "      <CharacterStyleRange>",
    "        <Content>Hello</Content>",
    "      </CharacterStyleRange>",
    "    </ParagraphStyleRange>",
    "  </Story>",
    "</Document>"
  ),
  icml
)

story <- idml_get_stories(idml)$self[[1]]
idml_get_paragraphs(idml_set_story(idml, story, icml))
#> # A tibble: 1 × 7
#>   story table cell  paragraph paragraph_style          character_style text 
#>   <chr> <chr> <chr>     <int> <chr>                    <chr>           <chr>
#> 1 u2d5  NA    NA            1 ParagraphStyle/Paragraph NA              Hello
```
