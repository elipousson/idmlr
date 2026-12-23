# Read an InCopy (ICML) file to an `idml` object

`read_icml()` reads an ICML file, the single-story format that pandoc
and Quarto write for InDesign (`pandoc -t icml`), and returns an `idml`
object that holds the story and its styles. All the `idml_get_*()`
functions that read stories and styles work on the result, and it can be
the `from` of
[`idml_import_styles()`](https://elipousson.github.io/idmlr/reference/idml_import_styles.md)
or the `content` of
[`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md).

## Usage

``` r
read_icml(file, error_call = caller_env())
```

## Arguments

- file:

  Path to an ICML file.

- error_call:

  The execution environment of a currently running function, e.g.
  `caller_env()`. The function will be mentioned in error messages as
  the source of the error. See the `call` argument of
  [`abort()`](https://rlang.r-lib.org/reference/abort.html) for more
  information.

## Value

An `idml` object with a "designmap.xml" part, the "Resources/Styles.xml"
part, and one story in "Stories".

## Details

The object is not a complete IDML package: it has no pages, spreads, or
resources besides the styles, and it can't be written with
[`write_idml()`](https://elipousson.github.io/idmlr/reference/write_idml.md)
as a document.

Some names in the ICML are changed to match what InDesign uses in an
IDML file:

- pandoc's default styles `$ID/NormalCharacterStyle` and the unnamed
  character style become `CharacterStyle/$ID/[No character style]`,

- style references without the type prefix (e.g. `"Header1"`) get it
  (`"ParagraphStyle/Header1"`),

- paragraphs with an empty style name, which pandoc writes for a figure
  with several images, get `[Basic Paragraph]`,

- image frames with an object style lose pandoc's local stroke weight of
  0, so the stroke of the object style is used,

- the `BasedOn` of a built-in style is a string, as in IDML.

Hyperlinks (`Hyperlink` and the URL destinations) are kept in
`designmap.xml`, where IDML has them.

## See also

[`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md),
[`read_idml()`](https://elipousson.github.io/idmlr/reference/read_idml.md)

## Examples

``` r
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

read_icml(icml)
#> <idml>: file1beb78e24e9d.icml
#> Extracted to: /tmp/RtmpaxXkK3
#> Spreads: 0, master spreads: 0, stories: 1
```
