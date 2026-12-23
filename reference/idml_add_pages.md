# Add pages to the end of a document

`idml_add_pages()` adds pages after the last page of the document, each
on its own spread. They have the size, margins, columns, and parent page
of the last page, but none of its page items. The new pages continue the
last section.

## Usage

``` r
idml_add_pages(idml, n = 1, error_call = caller_env())
```

## Arguments

- idml:

  An [idml](https://elipousson.github.io/idmlr/reference/idml.md) object
  created with
  [`read_idml()`](https://elipousson.github.io/idmlr/reference/read_idml.md).

- n:

  The number of pages to add.

- error_call:

  The execution environment of a currently running function, e.g.
  `caller_env()`. The function will be mentioned in error messages as
  the source of the error. See the `call` argument of
  [`abort()`](https://rlang.r-lib.org/reference/abort.html) for more
  information.

## Value

A new `idml` object.

## Details

Use it to make room for a long text before adding threaded text frames
with
[`idml_add_text_frame()`](https://elipousson.github.io/idmlr/reference/idml_add_text_frame.md).

Documents with facing pages are not supported.

The names of the new pages (`name` in
[`idml_get_pages()`](https://elipousson.github.io/idmlr/reference/idml_get_spreads.md))
count on from the last page if its name is a number, and are the
position in the document otherwise.

## See also

[`idml_add_text_frame()`](https://elipousson.github.io/idmlr/reference/idml_add_text_frame.md),
[`idml_get_pages()`](https://elipousson.github.io/idmlr/reference/idml_get_spreads.md)

## Examples

``` r
path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
idml <- read_idml(path)

idml_get_pages(idml_add_pages(idml, 2))
#> # A tibble: 4 × 21
#>   self  spread source   position name  applied_master applied_master_name   top
#>   <chr> <chr>  <chr>       <int> <chr> <chr>          <chr>               <dbl>
#> 1 ud3   uce    document        1 1     u2ce           A-Parent                0
#> 2 u2e9  u2e8   document        1 2     u2ce           A-Parent                0
#> 3 u2eb  u2ea   document        1 3     u2ce           A-Parent                0
#> 4 u2d3  u2ce   parent          1 A     NA             NA                      0
#> # ℹ 13 more variables: left <dbl>, bottom <dbl>, right <dbl>, width <dbl>,
#> #   height <dbl>, margin_top <dbl>, margin_bottom <dbl>, margin_left <dbl>,
#> #   margin_right <dbl>, column_count <int>, column_gutter <dbl>,
#> #   override_count <int>, overrides <list>
```
