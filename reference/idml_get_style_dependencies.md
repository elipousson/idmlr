# Get the references between styles and other resources

`idml_get_style_dependencies()` lists what each style refers to: the
style it is based on, its next style, character styles used for bullets,
nested styles and drop caps, the cell styles of a table style, the
paragraph styles of a TOC style, and the colors, gradients, tints and
stroke styles it uses. It is the information to check before a style is
deleted or renamed: the rows where `target` is the style are everything
in `Resources/Styles.xml` that depends on it.

## Usage

``` r
idml_get_style_dependencies(
  idml,
  type = c("paragraph", "character", "object", "table", "cell", "toc"),
  error_call = caller_env()
)
```

## Arguments

- idml:

  An [idml](https://elipousson.github.io/idmlr/reference/idml.md) object
  created with
  [`read_idml()`](https://elipousson.github.io/idmlr/reference/read_idml.md).

- type:

  Types of style to return the references of. Defaults to all types.

- error_call:

  The execution environment of a currently running function, e.g.
  `caller_env()`. The function will be mentioned in error messages as
  the source of the error. See the `call` argument of
  [`abort()`](https://rlang.r-lib.org/reference/abort.html) for more
  information.

## Value

A tibble with one row for each distinct reference and columns:

- `source_type`, `source`, `source_name`: The style that holds the
  reference: its type (as in
  [`idml_get_styles()`](https://elipousson.github.io/idmlr/reference/idml_get_styles.md)),
  `self`, and `name`.

- `relation`: The property that holds the reference in `snake_case`,
  such as `based_on`, `next_style`, `applied_character_style`,
  `fill_color`, or `format_style`.

- `target_type`: The kind of resource referred to: a style type
  (`"paragraph"`, `"character"`, `"object"`, `"table"`, `"cell"`,
  `"toc"`), or `"stroke"`, `"color"`, `"gradient"`, `"tint"`,
  `"swatch"`, `"mixed_ink_group"`, or `"mixed_ink"`.

- `target`: The `self` value of the resource.

- `target_defined`: `FALSE` if the resource is not defined in
  `Resources/Styles.xml` or `Resources/Graphic.xml`, which means a
  broken reference.

## Details

References are found by looking for values in the style definitions that
have the form of an identifier of another resource (for example
`"ParagraphStyle/Body"` or `"Color/Black"`), so relations that are added
in newer versions of InDesign are included without any change.

Applications of a style in text, on page items, and in tables are not
included here; use
[`idml_count_style_usage()`](https://elipousson.github.io/idmlr/reference/idml_count_style_usage.md)
for those. Fonts are referred to by name rather than identifier, so they
are not included (see the `applied_font` column of
[`idml_get_styles()`](https://elipousson.github.io/idmlr/reference/idml_get_styles.md)).

## Examples

``` r
path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
idml <- read_idml(path)

idml_get_style_dependencies(idml)
#> # A tibble: 120 × 7
#>    source_type source     source_name relation target_type target target_defined
#>    <chr>       <chr>      <chr>       <chr>    <chr>       <chr>  <lgl>         
#>  1 paragraph   Paragraph… $ID/[No pa… fill_co… color       Color… TRUE          
#>  2 paragraph   Paragraph… $ID/[No pa… stroke_… swatch      Swatc… TRUE          
#>  3 paragraph   Paragraph… $ID/Normal… next_st… paragraph   Parag… TRUE          
#>  4 paragraph   Paragraph… Paragraph   next_st… paragraph   Parag… TRUE          
#>  5 paragraph   Paragraph… TableCapti… next_st… paragraph   Parag… TRUE          
#>  6 paragraph   Paragraph… TablePar    next_st… paragraph   Parag… TRUE          
#>  7 paragraph   Paragraph… TablePar >… next_st… paragraph   Parag… TRUE          
#>  8 paragraph   Paragraph… TablePar >… next_st… paragraph   Parag… TRUE          
#>  9 paragraph   Paragraph… TablePar >… next_st… paragraph   Parag… TRUE          
#> 10 paragraph   Paragraph… TablePar >… next_st… paragraph   Parag… TRUE          
#> # ℹ 110 more rows
```
