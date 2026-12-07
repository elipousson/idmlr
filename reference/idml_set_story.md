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
  to styles of `idml` (the values).

- overrides:

  What to do with local formatting of the content: `"keep"` (default) or
  `"clear"`.

- override_map:

  A named character vector that maps an attribute and its value
  (`"Position=Superscript"`) to a paragraph or character style.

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

## What is not handled

Images in the content are links to files (`LinkResourceURI`) as pandoc
wrote them, so the files have to be found by InDesign. Only one story of
the content is used. IDs of the content are renumbered if the template
already uses them. The new `idml` has not been opened in InDesign.

## See also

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
