# Get spreads, pages, and parent pages from an `idml` object

- `idml_get_spreads()` returns one row per spread in the document.

- `idml_get_parent_pages()` returns one row per parent page (called a
  "master spread" in IDML files and in InDesign before version CC 2020).

- `idml_get_pages()` returns one row per page in document spreads,
  parent pages, or both.

## Usage

``` r
idml_get_spreads(idml, error_call = caller_env())

idml_get_parent_pages(idml, error_call = caller_env())

idml_get_pages(idml, from = c("document", "parent"), error_call = caller_env())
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

- from:

  Where to get pages from: `"document"` for pages in document spreads,
  `"parent"` for pages in parent pages. Both by default.

## Value

A tibble.

`idml_get_spreads()` has columns `self`, `file`, `order`, `page_count`,
`binding_location`, `show_master_items`, `allow_page_shuffle`,
`item_transform`.

`idml_get_parent_pages()` has columns `self`, `file`, `order`, `name`,
`name_prefix`, `base_name`, `page_count`, `based_on`,
`show_master_items`.

`idml_get_pages()` has columns `self`, `spread`, `source` (`"document"`
or `"parent"`), `position` (order within the spread), `name` (the page
label), `applied_master`, `applied_master_name`, the page bounds (`top`,
`left`, `bottom`, `right`, `width`, `height`), the margin and column
settings (`margin_top`, `margin_bottom`, `margin_left`, `margin_right`,
`column_count`, `column_gutter`), `override_count`, and a list-column
`overrides` with the `self` ids of the overridden parent page items.

## Details

Spreads and parent pages are returned in the order given by
`designmap.xml`, which is the order they appear in the document. In
IDML, a spread holds the page items (frames, rectangles, and so on) and
its pages hold only attributes such as the applied parent page, margins,
and size.

## Parent pages

Pages refer to their parent page by `self` (the `applied_master`
column), not by name. The parent page name combines a prefix and a base
name (for example prefix `"A"` and base name `"Parent"` give the name
`"A-Parent"`). A parent page can itself be based on another parent page:
IDML records this as the applied parent of the parent page's own pages,
and `idml_get_parent_pages()` returns it as `based_on`.

## Examples

``` r
path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
idml <- read_idml(path)

idml_get_spreads(idml)
#> # A tibble: 1 × 8
#>   self  file           order page_count binding_location show_master_items
#>   <chr> <chr>          <int>      <int>            <int> <lgl>            
#> 1 uce   Spread_uce.xml     1          1                0 TRUE             
#> # ℹ 2 more variables: allow_page_shuffle <lgl>, item_transform <chr>
idml_get_parent_pages(idml)
#> # A tibble: 1 × 9
#>   self  file               order name  name_prefix base_name page_count based_on
#>   <chr> <chr>              <int> <chr> <chr>       <chr>          <int> <chr>   
#> 1 u2ce  MasterSpread_u2ce…     1 A-Pa… A           Parent             1 NA      
#> # ℹ 1 more variable: show_master_items <lgl>
idml_get_pages(idml)
#> # A tibble: 2 × 21
#>   self  spread source   position name  applied_master applied_master_name   top
#>   <chr> <chr>  <chr>       <int> <chr> <chr>          <chr>               <dbl>
#> 1 ud3   uce    document        1 1     u2ce           A-Parent                0
#> 2 u2d3  u2ce   parent          1 A     NA             NA                      0
#> # ℹ 13 more variables: left <dbl>, bottom <dbl>, right <dbl>, width <dbl>,
#> #   height <dbl>, margin_top <dbl>, margin_bottom <dbl>, margin_left <dbl>,
#> #   margin_right <dbl>, column_count <int>, column_gutter <dbl>,
#> #   override_count <int>, overrides <list>
```
