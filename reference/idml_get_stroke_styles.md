# Get stroke styles from an `idml` object

`idml_get_stroke_styles()` returns the stroke styles (the line types in
InDesign's Stroke panel) defined in `Resources/Graphic.xml`. Page items
and object, paragraph rule and other styles refer to a stroke style by
`self` (for example in a `StrokeType` attribute).

## Usage

``` r
idml_get_stroke_styles(idml, error_call = caller_env())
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

- `self`, `name`: Stroke style identifier and name (without the `$ID/`
  prefix used for built-in styles).

- `type`: `"preset"` (built-in, no further definition in the file),
  `"dashed"`, `"dotted"`, or `"striped"`.

- `built_in`: Whether the style is built in to InDesign.

- `pattern`: A list-column holding the numbers that define a custom
  style: dash and gap lengths for dashed styles (`DashArray`), the dot
  array for dotted styles, or the stripe array for striped styles.
  `NULL` otherwise.

- `corner_adjustment`, `end_cap`: Corner and end cap settings of dashed
  and dotted styles (`NA` if not set).

- `n_page_items`: Number of elements in spreads, parent pages, and
  stories that use the style.

- `n_styles`: Number of styles in `Resources/Styles.xml` that use it.

## Details

Every document includes the built-in stroke styles (such as `"Solid"`
and `"Dashed"`, with `built_in = TRUE`). Custom stroke styles are
dashed, dotted, or striped, and have a `pattern`.

## Examples

``` r
path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
idml <- read_idml(path)

idml_get_stroke_styles(idml)
#> # A tibble: 18 × 9
#>    self      name  type  built_in pattern corner_adjustment end_cap n_page_items
#>    <chr>     <chr> <chr> <lgl>    <list>  <chr>             <chr>          <int>
#>  1 StrokeSt… Trip… pres… TRUE     <NULL>  NA                NA                 0
#>  2 StrokeSt… Thic… pres… TRUE     <NULL>  NA                NA                 0
#>  3 StrokeSt… Thin… pres… TRUE     <NULL>  NA                NA                 0
#>  4 StrokeSt… Thic… pres… TRUE     <NULL>  NA                NA                 0
#>  5 StrokeSt… Thic… pres… TRUE     <NULL>  NA                NA                 0
#>  6 StrokeSt… Thin… pres… TRUE     <NULL>  NA                NA                 0
#>  7 StrokeSt… Thin… pres… TRUE     <NULL>  NA                NA                 0
#>  8 StrokeSt… Japa… pres… TRUE     <NULL>  NA                NA                 0
#>  9 StrokeSt… Whit… pres… TRUE     <NULL>  NA                NA                 0
#> 10 StrokeSt… Left… pres… TRUE     <NULL>  NA                NA                 0
#> 11 StrokeSt… Righ… pres… TRUE     <NULL>  NA                NA                 0
#> 12 StrokeSt… Stra… pres… TRUE     <NULL>  NA                NA                 0
#> 13 StrokeSt… Wavy  pres… TRUE     <NULL>  NA                NA                 0
#> 14 StrokeSt… Cann… pres… TRUE     <NULL>  NA                NA                 0
#> 15 StrokeSt… Cann… pres… TRUE     <NULL>  NA                NA                 0
#> 16 StrokeSt… Cann… pres… TRUE     <NULL>  NA                NA                 0
#> 17 StrokeSt… Dash… pres… TRUE     <NULL>  NA                NA                 0
#> 18 StrokeSt… Solid pres… TRUE     <NULL>  NA                NA                 0
#> # ℹ 1 more variable: n_styles <int>
```
