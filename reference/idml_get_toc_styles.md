# Get table of contents (TOC) styles from an `idml` object

`idml_get_toc_styles()` returns the table of contents styles defined in
the document, with the paragraph styles each one collects. A TOC style
has a title and a set of entries: each entry names a paragraph style to
collect (`source_style`) and the paragraph style used to format the
resulting TOC lines (`format_style`).

## Usage

``` r
idml_get_toc_styles(idml, error_call = caller_env())
```

## Arguments

- idml:

  An [idml](https://elipousson.github.io/idmlr/reference/idml.md) object
  created with
  [`read_idml()`](https://elipousson.github.io/idmlr/reference/read_idml.md).

- error_call:

  The execution environment of a currently running function, e.g.
  `caller_env()`. The function will be mentioned in error messages as
  the source of the error. See the `call` argument of
  [`abort()`](https://rlang.r-lib.org/reference/abort.html) for more
  information.

## Value

A tibble with columns:

- `self`, `name`, `title`, `title_style`: The TOC style and the title
  text and paragraph style (`self`) it uses.

- `run_in`, `include_hidden`, `include_book_documents`,
  `create_bookmarks`, `numbered_paragraphs`: TOC style options.

- `entry`, `source_name`, `source_style`: The entry identifier, the name
  of the collected style as stored, and its `self`.

- `level`: The level of the entry in the TOC.

- `format_style`, `page_number_style`, `separator_style`: Paragraph and
  character styles for the TOC line, page number, and separator. The
  value `"[Same Style]"` means the style of the line.

- `page_number_position`, `separator`, `sort_alphabetically`.

## Details

The result has one row per TOC entry, with the settings of its TOC style
repeated. A TOC style with no entries has one row with `NA` entry
columns. Use
[`idml_get_styles()`](https://elipousson.github.io/idmlr/reference/idml_get_styles.md)
with `type = "toc"` for one row per TOC style.

IDML names the collected paragraph style with its group path (for
example `"Primary text:Heading 1"`); `source_style` is the matching
`self` from
[`idml_get_styles()`](https://elipousson.github.io/idmlr/reference/idml_get_styles.md),
or `NA` if no such style is defined.

## Examples

``` r
path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
idml <- read_idml(path)

idml_get_toc_styles(idml)
#> # A tibble: 1 × 19
#>   self      name  title title_style run_in include_hidden include_book_documents
#>   <chr>     <chr> <chr> <chr>       <lgl>  <lgl>          <lgl>                 
#> 1 TOCStyle… Defa… Cont… ParagraphS… FALSE  FALSE          FALSE                 
#> # ℹ 12 more variables: create_bookmarks <lgl>, numbered_paragraphs <chr>,
#> #   entry <chr>, source_name <chr>, source_style <chr>, level <int>,
#> #   format_style <chr>, page_number_style <chr>, separator_style <chr>,
#> #   page_number_position <chr>, separator <chr>, sort_alphabetically <lgl>
```
