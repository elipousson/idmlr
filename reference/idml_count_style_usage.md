# Count how often styles are used

`idml_count_style_usage()` counts where the styles of an `idml` object
are applied, with one row for each style. Styles that are applied in the
document but are not defined in it are included with `defined = FALSE`.

## Usage

``` r
idml_count_style_usage(
  idml,
  type = c("paragraph", "character", "object", "table", "cell"),
  error_call = caller_env()
)
```

## Arguments

- idml:

  An [idml](https://elipousson.github.io/idmlr/reference/idml.md) object
  created with
  [`read_idml()`](https://elipousson.github.io/idmlr/reference/read_idml.md).

- type:

  Types of style to count. Defaults to all types except TOC styles.

- error_call:

  The execution environment of a currently running function, e.g.
  `caller_env()`. The function will be mentioned in error messages as
  the source of the error. See the `call` argument of
  [`abort()`](https://rlang.r-lib.org/reference/abort.html) for more
  information.

## Value

A tibble with columns:

- `style_type`, `self`, `name`, `group`, `is_default`: As in
  [`idml_get_styles()`](https://elipousson.github.io/idmlr/reference/idml_get_styles.md).
  `name` and `group` are `NA` for styles that are not defined.

- `defined`: `FALSE` for styles that are applied in the document but not
  defined in `Styles.xml`.

- `count`: The number of times the style is applied (see above).

- `n_stories`: The number of stories the style is used in. `NA` for
  object styles.

- `n_characters`: The number of characters of text with the style. `NA`
  for object, table, and cell styles.

- `n_based_on`, `n_next_style`: The number of styles that are based on
  the style, or that have it as their next style.

- `n_referenced_by`: The number of other styles that refer to the style
  in any way, including `based_on` and `next_style` and also references
  such as a bullet's character style, a table style's cell styles, or
  the paragraph styles formatted by a TOC style (see
  [`idml_get_style_dependencies()`](https://elipousson.github.io/idmlr/reference/idml_get_style_dependencies.md)).

## What is counted

- Paragraph styles: paragraphs in stories, including text in tables and
  on parent pages. Consecutive paragraphs with the same style are
  counted separately (see
  [`idml_get_paragraphs()`](https://elipousson.github.io/idmlr/reference/idml_get_paragraphs.md)).
  A paragraph that only holds a table or other anchored object, with no
  text, is not counted.

- Character styles: runs of text with one character style. A run is
  split at paragraph breaks.

- Object styles: page items on document spreads and parent pages, and
  objects anchored inside text (see
  [`idml_get_page_items()`](https://elipousson.github.io/idmlr/reference/idml_get_page_items.md)).

- Table and cell styles: tables and cells in stories.

Pages are not reported. A story can run through frames on many pages,
and IDML does not record which page each paragraph is on, so the page of
a paragraph style can't be determined reliably. To see where text frames
are, use
[`idml_get_page_items()`](https://elipousson.github.io/idmlr/reference/idml_get_page_items.md).

A count of `0` does not always mean a style is safe to delete: check
`n_referenced_by` first, because other styles may depend on it (see
[`idml_get_style_dependencies()`](https://elipousson.github.io/idmlr/reference/idml_get_style_dependencies.md)
for which).

## Examples

``` r
path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
idml <- read_idml(path)

idml_count_style_usage(idml)
#> # A tibble: 29 × 12
#>    style_type self   name  group is_default defined count n_stories n_characters
#>    <chr>      <chr>  <chr> <chr> <lgl>      <lgl>   <int>     <int>        <int>
#>  1 paragraph  Parag… $ID/… NA    TRUE       TRUE        0         0            0
#>  2 paragraph  Parag… $ID/… NA    TRUE       TRUE        1         1            0
#>  3 paragraph  Parag… Para… NA    FALSE      TRUE        0         0            0
#>  4 paragraph  Parag… Tabl… NA    FALSE      TRUE        0         0            0
#>  5 paragraph  Parag… Tabl… NA    FALSE      TRUE        0         0            0
#>  6 paragraph  Parag… Tabl… NA    FALSE      TRUE        0         0            0
#>  7 paragraph  Parag… Tabl… NA    FALSE      TRUE        0         0            0
#>  8 paragraph  Parag… Tabl… NA    FALSE      TRUE        0         0            0
#>  9 paragraph  Parag… Tabl… NA    FALSE      TRUE        0         0            0
#> 10 paragraph  Parag… Tabl… NA    FALSE      TRUE        0         0            0
#> # ℹ 19 more rows
#> # ℹ 3 more variables: n_based_on <int>, n_next_style <int>,
#> #   n_referenced_by <int>
```
