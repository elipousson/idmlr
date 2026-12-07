# Get style properties from an `idml` object in long format

`idml_get_style_properties()` returns the simple (non-list) properties
of styles as a data frame with one row per style and property. This
format is easier to filter, compare, and group than the wide data frame
returned by
[`idml_get_styles()`](https://elipousson.github.io/idmlr/reference/idml_get_styles.md).
Properties that are lists (such as tab lists or GREP styles) are not
included; get them from the `properties` column of
[`idml_get_styles()`](https://elipousson.github.io/idmlr/reference/idml_get_styles.md).

## Usage

``` r
idml_get_style_properties(
  idml,
  type = c("paragraph", "character", "object", "table", "cell", "toc"),
  values = c("explicit", "resolved"),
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

- values:

  Which property values to return: `"explicit"` (default) or
  `"resolved"`.

- error_call:

  The execution environment of a currently running function, e.g.
  `caller_env()`. The function will be mentioned in error messages as
  the source of the error. See the `call` argument of
  [`abort()`](https://rlang.r-lib.org/reference/abort.html) for more
  information.

## Value

A tibble with columns:

- `style_type`, `self`: The type and unique identifier of the style.

- `property`: The property name, in the same `snake_case` form as the
  column names of
  [`idml_get_styles()`](https://elipousson.github.io/idmlr/reference/idml_get_styles.md).

- `value`: The value, as a string exactly as stored in the IDML file.

- `property_group`: The pane of the InDesign style dialog the property
  is shown in, e.g. `"Basic character formats"` or `"Paragraph rules"`.
  Properties not in a known pane have the group `"Other"`.

- `defined_in`: The `self` of the style that sets the value. This is
  always `self` when `values = "explicit"`.

## Explicit and resolved values

IDML files store only the properties that a style sets itself, and a
style inherits everything else from the style it is based on (see
`based_on` in
[`idml_get_styles()`](https://elipousson.github.io/idmlr/reference/idml_get_styles.md)).

- `values = "explicit"` returns only the properties each style sets
  itself.

- `values = "resolved"` returns every property that applies to the
  style, following the chain of `based_on` styles. The `defined_in`
  column shows the style that sets each value.

## Examples

``` r
path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
idml <- read_idml(path)

idml_get_style_properties(idml, type = "paragraph")
#> # A tibble: 470 × 6
#>    style_type self                      property value property_group defined_in
#>    <chr>      <chr>                     <chr>    <chr> <chr>          <chr>     
#>  1 paragraph  ParagraphStyle/$ID/[No p… imported false General        Paragraph…
#>  2 paragraph  ParagraphStyle/$ID/[No p… split_d… false General        Paragraph…
#>  3 paragraph  ParagraphStyle/$ID/[No p… emit_css true  Export tagging Paragraph…
#>  4 paragraph  ParagraphStyle/$ID/[No p… style_u… $ID/  General        Paragraph…
#>  5 paragraph  ParagraphStyle/$ID/[No p… include… true  Export tagging Paragraph…
#>  6 paragraph  ParagraphStyle/$ID/[No p… extende… 0 0 0 General        Paragraph…
#>  7 paragraph  ParagraphStyle/$ID/[No p… empty_n… true  Drop caps and… Paragraph…
#>  8 paragraph  ParagraphStyle/$ID/[No p… empty_l… true  Drop caps and… Paragraph…
#>  9 paragraph  ParagraphStyle/$ID/[No p… empty_g… true  GREP style     Paragraph…
#> 10 paragraph  ParagraphStyle/$ID/[No p… fill_co… Colo… Character col… Paragraph…
#> # ℹ 460 more rows
idml_get_style_properties(idml, type = "paragraph", values = "resolved")
#> # A tibble: 4,209 × 6
#>    style_type self                      property value property_group defined_in
#>    <chr>      <chr>                     <chr>    <chr> <chr>          <chr>     
#>  1 paragraph  ParagraphStyle/$ID/[No p… imported false General        Paragraph…
#>  2 paragraph  ParagraphStyle/$ID/[No p… split_d… false General        Paragraph…
#>  3 paragraph  ParagraphStyle/$ID/[No p… emit_css true  Export tagging Paragraph…
#>  4 paragraph  ParagraphStyle/$ID/[No p… style_u… $ID/  General        Paragraph…
#>  5 paragraph  ParagraphStyle/$ID/[No p… include… true  Export tagging Paragraph…
#>  6 paragraph  ParagraphStyle/$ID/[No p… extende… 0 0 0 General        Paragraph…
#>  7 paragraph  ParagraphStyle/$ID/[No p… empty_n… true  Drop caps and… Paragraph…
#>  8 paragraph  ParagraphStyle/$ID/[No p… empty_l… true  Drop caps and… Paragraph…
#>  9 paragraph  ParagraphStyle/$ID/[No p… empty_g… true  GREP style     Paragraph…
#> 10 paragraph  ParagraphStyle/$ID/[No p… fill_co… Colo… Character col… Paragraph…
#> # ℹ 4,199 more rows
```
