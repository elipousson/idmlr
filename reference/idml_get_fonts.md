# Get fonts from an `idml` object

`idml_get_fonts()` returns the fonts listed in the document, one row per
font, from `Resources/Fonts.xml`.

## Usage

``` r
idml_get_fonts(idml, error_call = caller_env())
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

A tibble with a row for each font. The main columns are `self`,
`family`, `font_style`, `name`, `postscript_name`, `full_name`,
`font_type`, and `status`. Other attributes stored in the file, such as
`version` and `writing_script`, follow in `snake_case`.

Composite fonts are not included; see
[`idml_get_composite_fonts()`](https://elipousson.github.io/idmlr/reference/idml_get_composite_fonts.md).

## Details

Styles refer to fonts by family and style name. The `applied_font`
column from
[`idml_get_styles()`](https://elipousson.github.io/idmlr/reference/idml_get_styles.md)
matches `family` here. The style's `font_style` may not match
`font_style` exactly: it is `NA` when the style inherits it (use
`idml_get_style_properties(values = "resolved")` to fill it in), and
some stored names (such as `"Regular Italic"`) are not listed in the
file.

Use `status` to find fonts that aren't installed, which InDesign reports
as `"Installed"`, `"Substituted"`, and so on.

## Examples

``` r
path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
idml <- read_idml(path)

idml_get_fonts(idml)
#> # A tibble: 73 × 14
#>    self       family font_style name  postscript_name full_name font_type status
#>    <chr>      <chr>  <chr>      <chr> <chr>           <chr>     <chr>     <chr> 
#>  1 di3fFontn… Minio… Regular    Mini… MinionPro-Regu… Minion P… OpenType… Insta…
#>  2 di3fFontn… Minio… Cond Capt… Mini… MinionPro-CnCa… Minion P… OpenType… Insta…
#>  3 di3fFontn… Minio… Cond       Mini… MinionPro-Cn    Minion P… OpenType… Insta…
#>  4 di3fFontn… Minio… Cond Subh… Mini… MinionPro-CnSu… Minion P… OpenType… Insta…
#>  5 di3fFontn… Minio… Cond Disp… Mini… MinionPro-CnDi… Minion P… OpenType… Insta…
#>  6 di3fFontn… Minio… Cond Ital… Mini… MinionPro-CnIt… Minion P… OpenType… Insta…
#>  7 di3fFontn… Minio… Cond Ital… Mini… MinionPro-CnIt  Minion P… OpenType… Insta…
#>  8 di3fFontn… Minio… Cond Ital… Mini… MinionPro-CnIt… Minion P… OpenType… Insta…
#>  9 di3fFontn… Minio… Cond Ital… Mini… MinionPro-CnIt… Minion P… OpenType… Insta…
#> 10 di3fFontn… Minio… Medium Co… Mini… MinionPro-Medi… Minion P… OpenType… Insta…
#> # ℹ 63 more rows
#> # ℹ 6 more variables: writing_script <dbl>, full_name_native <chr>,
#> #   font_style_name_native <chr>, platform_name <chr>, version <chr>,
#> #   typekit_id <chr>
```
