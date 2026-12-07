# Get colors and swatches from an `idml` object

`idml_get_colors()` returns the swatches defined in the document, from
`Resources/Graphic.xml`: colors, tints, gradients, mixed inks and mixed
ink groups, and the built-in `None` swatch. Styles and page items refer
to swatches by `self`, e.g. `"Color/Black"`; the `fill_color` and
`stroke_color` columns from
[`idml_get_styles()`](https://elipousson.github.io/idmlr/reference/idml_get_styles.md)
and
[`idml_get_page_items()`](https://elipousson.github.io/idmlr/reference/idml_get_page_items.md)
match `self` here.

## Usage

``` r
idml_get_colors(idml, error_call = caller_env())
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

A tibble with a row for each swatch. The main columns are:

- `color_type`: `"color"`, `"tint"`, `"gradient"`, `"mixed_ink"`,
  `"mixed_ink_group"`, or `"swatch"`.

- `self`, `name`: Swatch identifier and name.

- `space`, `model`, `color_value`: For colors, the color space (e.g.
  `"CMYK"` or `"RGB"`), model (e.g. `"Process"` or `"Spot"`), and the
  value as stored (for example `"0 0 0 100"` for CMYK black).

- `hex`: The hex code for colors in the RGB space. `NA` for other
  spaces: converting CMYK or LAB to RGB depends on a color profile, so
  it is not attempted.

Other attributes stored in the file follow in `snake_case`.

## Details

Inks and stroke styles are not included; see
[`idml_get_inks()`](https://elipousson.github.io/idmlr/reference/idml_get_inks.md)
and
[`idml_get_stroke_styles()`](https://elipousson.github.io/idmlr/reference/idml_get_stroke_styles.md).

## Examples

``` r
path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
idml <- read_idml(path)

idml_get_colors(idml)
#> # A tibble: 16 × 17
#>    color_type self   name  model space color_value color_override convert_to_hsb
#>    <chr>      <chr>  <chr> <chr> <chr> <chr>       <chr>          <lgl>         
#>  1 color      Color… Black Proc… CMYK  0 0 0 100   Specialblack   FALSE         
#>  2 color      Color… C=0 … Proc… CMYK  0 0 100 0   Normal         FALSE         
#>  3 color      Color… C=0 … Proc… CMYK  0 100 0 0   Normal         FALSE         
#>  4 color      Color… C=10… Proc… CMYK  100 0 0 0   Normal         FALSE         
#>  5 color      Color… C=10… Proc… CMYK  100 90 10 0 Normal         FALSE         
#>  6 color      Color… C=15… Proc… CMYK  15 100 100… Normal         FALSE         
#>  7 color      Color… C=75… Proc… CMYK  75 5 100 0  Normal         FALSE         
#>  8 color      Color… Cyan  Proc… CMYK  100 0 0 0   Hiddenreserved FALSE         
#>  9 color      Color… Mage… Proc… CMYK  0 100 0 0   Hiddenreserved FALSE         
#> 10 color      Color… Paper Proc… CMYK  0 0 0 0     Specialpaper   FALSE         
#> 11 color      Color… Regi… Regi… CMYK  100 100 10… Specialregist… FALSE         
#> 12 color      Color… Yell… Proc… CMYK  0 0 100 0   Hiddenreserved FALSE         
#> 13 color      Color… $ID/  Proc… CMYK  0 0 0 100   Normal         FALSE         
#> 14 color      Color… $ID/  Proc… CMYK  0 0 0 0     Normal         FALSE         
#> 15 swatch     Swatc… None  NA    NA    NA          NA             NA            
#> 16 gradient   Gradi… $ID/  NA    NA    NA          NA             NA            
#> # ℹ 9 more variables: alternate_space <chr>, alternate_color_value <chr>,
#> #   color_editable <lgl>, color_removable <lgl>, visible <lgl>,
#> #   swatch_creator_id <dbl>, swatch_color_group_reference <chr>, type <chr>,
#> #   hex <chr>
```
