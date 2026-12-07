# Get styles from an `idml` object

`idml_get_styles()` returns the paragraph, character, object, table,
cell, and table of contents (TOC) styles defined in an `idml` object as
a data frame with one row per style.

## Usage

``` r
idml_get_styles(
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

  Types of style to return. Defaults to all types.

- error_call:

  The execution environment of a currently running function, e.g.
  `caller_env()`. The function will be mentioned in error messages as
  the source of the error. See the `call` argument of
  [`abort()`](https://rlang.r-lib.org/reference/abort.html) for more
  information.

## Value

A tibble.

## Explicit values

IDML files store only the properties that a style sets itself. A
property that is `NA` is inherited from the style named in `based_on`,
ultimately from the built-in root style for that type (for example
`"ParagraphStyle/$ID/[No paragraph style]"`), not unset.

## Columns

- `style_type`: One of the values of `type`.

- `self`: The style's unique identifier. This is the value used to refer
  to the style from stories, other styles, and pages. Spaces and colons
  are kept as stored, except that colons in group paths are encoded as
  `%3a`.

- `name`: The style name without its group.

- `group`: Path of the style group containing the style, with nested
  groups separated by `" > "`. `NA` for styles that are not in a group.

- `based_on`: The `self` value of the style this style is based on, so
  it can be joined to `self`. `NA` for built-in root styles.

- `is_default`: `TRUE` for built-in styles (those with `$ID/` in
  `self`).

- Attributes of the style and properties stored as simple child elements
  (such as `applied_font` and `leading`), converted from `CamelCase` to
  `snake_case` column names. Columns where every value is
  `"true"`/`"false"` are logical and columns where every value is a
  number are numeric; others are character.

- For object styles, options stored in a single child element (such as
  `TextFramePreference`) are included with the element name as a prefix,
  for example `text_frame_preference_vertical_justification`.

- `properties`: A list-column with the properties that are not simple
  values (such as `tab_list`, `all_nested_styles`, or `TOCStyleEntry`
  elements) as a named list for each style.

## Examples

``` r
path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
idml <- read_idml(path)

idml_get_styles(idml)
#> # A tibble: 30 × 566
#>    style_type self       name  group based_on is_default imported split_document
#>    <chr>      <chr>      <chr> <chr> <chr>    <lgl>      <lgl>    <lgl>         
#>  1 paragraph  Paragraph… $ID/… NA    NA       TRUE       FALSE    FALSE         
#>  2 paragraph  Paragraph… $ID/… NA    Paragra… TRUE       FALSE    FALSE         
#>  3 paragraph  Paragraph… Para… NA    Paragra… FALSE      FALSE    FALSE         
#>  4 paragraph  Paragraph… Tabl… NA    Paragra… FALSE      FALSE    FALSE         
#>  5 paragraph  Paragraph… Tabl… NA    Paragra… FALSE      FALSE    FALSE         
#>  6 paragraph  Paragraph… Tabl… NA    Paragra… FALSE      FALSE    FALSE         
#>  7 paragraph  Paragraph… Tabl… NA    Paragra… FALSE      FALSE    FALSE         
#>  8 paragraph  Paragraph… Tabl… NA    Paragra… FALSE      FALSE    FALSE         
#>  9 paragraph  Paragraph… Tabl… NA    Paragra… FALSE      FALSE    FALSE         
#> 10 paragraph  Paragraph… Tabl… NA    Paragra… FALSE      FALSE    FALSE         
#> # ℹ 20 more rows
#> # ℹ 558 more variables: emit_css <lgl>, style_unique_id <chr>,
#> #   include_class <lgl>, extended_keyboard_shortcut <chr>,
#> #   empty_nested_styles <lgl>, empty_line_styles <lgl>,
#> #   empty_grep_styles <lgl>, fill_color <chr>, font_style <chr>,
#> #   point_size <dbl>, horizontal_scale <dbl>, kerning_method <chr>,
#> #   ligatures <lgl>, page_number_type <chr>, stroke_weight <dbl>, …
idml_get_styles(idml, type = "paragraph")
#> # A tibble: 13 × 331
#>    style_type self       name  group based_on is_default imported split_document
#>    <chr>      <chr>      <chr> <chr> <chr>    <lgl>      <lgl>    <lgl>         
#>  1 paragraph  Paragraph… $ID/… NA    NA       TRUE       FALSE    FALSE         
#>  2 paragraph  Paragraph… $ID/… NA    Paragra… TRUE       FALSE    FALSE         
#>  3 paragraph  Paragraph… Para… NA    Paragra… FALSE      FALSE    FALSE         
#>  4 paragraph  Paragraph… Tabl… NA    Paragra… FALSE      FALSE    FALSE         
#>  5 paragraph  Paragraph… Tabl… NA    Paragra… FALSE      FALSE    FALSE         
#>  6 paragraph  Paragraph… Tabl… NA    Paragra… FALSE      FALSE    FALSE         
#>  7 paragraph  Paragraph… Tabl… NA    Paragra… FALSE      FALSE    FALSE         
#>  8 paragraph  Paragraph… Tabl… NA    Paragra… FALSE      FALSE    FALSE         
#>  9 paragraph  Paragraph… Tabl… NA    Paragra… FALSE      FALSE    FALSE         
#> 10 paragraph  Paragraph… Tabl… NA    Paragra… FALSE      FALSE    FALSE         
#> 11 paragraph  Paragraph… Tabl… NA    Paragra… FALSE      FALSE    FALSE         
#> 12 paragraph  Paragraph… Tabl… NA    Paragra… FALSE      FALSE    FALSE         
#> 13 paragraph  Paragraph… Tabl… NA    Paragra… FALSE      FALSE    FALSE         
#> # ℹ 323 more variables: emit_css <lgl>, style_unique_id <chr>,
#> #   include_class <lgl>, extended_keyboard_shortcut <chr>,
#> #   empty_nested_styles <lgl>, empty_line_styles <lgl>,
#> #   empty_grep_styles <lgl>, fill_color <chr>, font_style <chr>,
#> #   point_size <dbl>, horizontal_scale <dbl>, kerning_method <chr>,
#> #   ligatures <lgl>, page_number_type <chr>, stroke_weight <dbl>,
#> #   tracking <dbl>, composer <chr>, drop_cap_characters <dbl>, …
```
