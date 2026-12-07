# Get inks from an `idml` object

`idml_get_inks()` returns the inks defined in `Resources/Graphic.xml`,
one row per ink. Every document has the four process inks (cyan,
magenta, yellow and black); each spot color used in the document adds an
ink, and mixed inks add more. Inks are the plates a document is
separated into for printing; use
[`idml_get_colors()`](https://elipousson.github.io/idmlr/reference/idml_get_colors.md)
for the swatches that styles and page items refer to.

## Usage

``` r
idml_get_inks(idml, error_call = caller_env())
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

- `self`, `name`: Ink identifier and name (without the `$ID/` prefix
  used for the built-in process inks).

- `built_in`: Whether the ink is a built-in process ink.

- `ink_type`: `"Normal"`, `"Transparent"`, `"Opaque"`, or
  `"OpaqueIgnore"`, as stored.

- `alias_ink_name`: The ink this ink is an alias of, or `NA`.

- `convert_to_process`: Whether the ink is converted to process colors.

- `print_ink`: Whether the ink is printed.

- `angle`, `frequency`, `neutral_density`: Halftone screen angle and
  frequency, and neutral density of the ink.

- `trap_order`: The ink's position in the trapping order.

## Examples

``` r
path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
idml <- read_idml(path)

idml_get_inks(idml)
#> # A tibble: 4 × 11
#>   self       name  built_in ink_type alias_ink_name convert_to_process print_ink
#>   <chr>      <chr> <lgl>    <chr>    <chr>          <lgl>              <lgl>    
#> 1 Ink/$ID/P… Proc… TRUE     Normal   NA             FALSE              TRUE     
#> 2 Ink/$ID/P… Proc… TRUE     Normal   NA             FALSE              TRUE     
#> 3 Ink/$ID/P… Proc… TRUE     Normal   NA             FALSE              TRUE     
#> 4 Ink/$ID/P… Proc… TRUE     Normal   NA             FALSE              TRUE     
#> # ℹ 4 more variables: angle <dbl>, frequency <dbl>, neutral_density <dbl>,
#> #   trap_order <int>
```
