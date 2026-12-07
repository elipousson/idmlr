# Get sections from an `idml` object

`idml_get_sections()` returns one row per section defined in
`designmap.xml`. A section starts at a page and runs for a number of
pages (`length`); it controls page numbering (start number, style, and
prefix). Sections are returned in the order they appear in
`designmap.xml`, which is document order. A document always has at least
one section.

## Usage

``` r
idml_get_sections(idml, error_call = caller_env())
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

A tibble with columns `self`, `order`, `name` (the section name),
`page_start` (`self` of the first page in the section; join to `self` in
[`idml_get_pages()`](https://elipousson.github.io/idmlr/reference/idml_get_spreads.md)),
`page_start_name` (the page label of that page), `length` (number of
pages), `continue_numbering`, `page_number_start` (`NA` when numbering
continues), `page_number_style` (e.g. `"Arabic"`), `include_prefix`,
`prefix`, `marker`, and `alternate_layout` (the alternate layout name;
`NA` if none).

## Examples

``` r
path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
idml <- read_idml(path)

idml_get_sections(idml)
#> # A tibble: 1 × 13
#>   self  order name  page_start page_start_name length continue_numbering
#>   <chr> <int> <chr> <chr>      <chr>            <int> <lgl>             
#> 1 ud4       1 ""    ud3        1                    1 TRUE              
#> # ℹ 6 more variables: page_number_start <int>, page_number_style <chr>,
#> #   include_prefix <lgl>, prefix <chr>, marker <chr>, alternate_layout <chr>
```
