# Get the text and applied styles from the stories in an `idml` object

`idml_get_paragraphs()` returns the text of every story as a data frame,
along with the paragraph and character styles applied to it. Text inside
tables is included, with the table and cell it belongs to.

## Usage

``` r
idml_get_paragraphs(
  idml,
  unit = c("character", "paragraph"),
  error_call = caller_env()
)
```

## Arguments

- idml:

  An [idml](https://elipousson.github.io/idmlr/reference/idml.md) object
  created with
  [`read_idml()`](https://elipousson.github.io/idmlr/reference/read_idml.md).

- unit:

  Unit for each row of the returned data frame. `"character"` (default)
  returns one row per run of text with a single character style.
  `"paragraph"` returns one row per paragraph and drops the character
  style.

- error_call:

  The execution environment of a currently running function, e.g.
  `caller_env()`. The function will be mentioned in error messages as
  the source of the error. See the `call` argument of
  [`abort()`](https://rlang.r-lib.org/reference/abort.html) for more
  information.

## Value

A data frame with columns:

- `story`: Story identifier.

- `table`, `cell`: Table identifier and cell name for text in a table,
  otherwise `NA`.

- `paragraph`: Paragraph number within the story (or within the cell).

- `paragraph_style`: Applied paragraph style.

- `character_style`: Applied character style (only if
  `unit = "character"`).

- `text`: The text. Empty paragraphs have `""`.

## Details

IDML groups consecutive paragraphs with the same style into one
`ParagraphStyleRange` and separates them with `Br` elements, so
paragraphs are numbered by counting `Br` elements, not by counting
`ParagraphStyleRange` elements.

Style columns hold the style `Self` identifier (e.g.
`"ParagraphStyle/Paragraph"`), which can be used to look up the style
definition.

Page number markers and similar special characters have no text, so they
produce a run with `text = ""`. The text of text variables is their
current result, as stored in the file.

Text in nested structures other than tables (e.g. footnotes) is not
separated from the surrounding text and may be ordered approximately.

## Examples

``` r
path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
idml <- read_idml(path)

idml_get_paragraphs(idml)
#> # A tibble: 1 × 7
#>   story table cell  paragraph paragraph_style              character_style text 
#>   <chr> <chr> <chr>     <int> <chr>                        <chr>           <chr>
#> 1 u2d5  NA    NA            1 ParagraphStyle/$ID/NormalPa… CharacterStyle… ""   
idml_get_paragraphs(idml, unit = "paragraph")
#> # A tibble: 1 × 6
#>   story table cell  paragraph paragraph_style                         text 
#>   <chr> <chr> <chr>     <int> <chr>                                   <chr>
#> 1 u2d5  NA    NA            1 ParagraphStyle/$ID/NormalParagraphStyle ""   
```
