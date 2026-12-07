# Get page items from an `idml` object

`idml_get_page_items()` returns one row per page item (text frame,
rectangle, oval, line, polygon, or group) on document spreads, parent
pages, or both. Items inside groups are included, with the group in the
`group` column. Items anchored in text (inline or anchored frames and
images, which InDesign stores inside the story rather than on a spread)
are included with `source = "anchored"`.

## Usage

``` r
idml_get_page_items(
  idml,
  from = c("document", "parent", "anchored"),
  error_call = caller_env()
)
```

## Arguments

- idml:

  An [idml](https://elipousson.github.io/idmlr/reference/idml.md) object
  created with
  [`read_idml()`](https://elipousson.github.io/idmlr/reference/read_idml.md).

- from:

  Where to get items from: `"document"` for document spreads, `"parent"`
  for parent pages, and `"anchored"` for items anchored in text. All
  three by default.

- error_call:

  The execution environment of a currently running function, e.g.
  `caller_env()`. The function will be mentioned in error messages as
  the source of the error. See the `call` argument of
  [`abort()`](https://rlang.r-lib.org/reference/abort.html) for more
  information.

## Value

A tibble with columns:

- `self`, `spread`, `source`: The item and spread identifiers, and
  whether the item is on a `"document"` spread, a `"parent"` page, or
  `"anchored"` in text.

- `story`: For anchored items, the `self` of the story they are in
  (otherwise `NA`).

- `page`, `page_name`: The `self` and name (label) of the page.

- `group`: The `self` of the group containing the item, or `NA`.

- `item_type`: The element name, e.g. `"TextFrame"`.

- `name`: The item name, if it has one.

- `applied_object_style`: The `self` of the object style.

- `parent_story`, `previous_text_frame`, `next_text_frame`: For text
  frames, the story in the frame and the frames before and after it in
  the thread (`NA` for none).

- `item_layer`, `locked`, `visible`.

- `top`, `left`, `bottom`, `right`, `width`, `height`: Bounding box.

- `fill_color`, `stroke_color`, `stroke_weight`: Local formatting.
  Styles can also set these, so `NA` doesn't mean no fill or stroke.

- `image_link`: For items that contain an image, the location it links
  to.

## Details

Use `parent_story` to join text frames to the text returned by
[`idml_get_paragraphs()`](https://elipousson.github.io/idmlr/reference/idml_get_paragraphs.md)
(`story`), and `applied_object_style` to join to the object styles from
[`idml_get_styles()`](https://elipousson.github.io/idmlr/reference/idml_get_styles.md)
(`self`).

## Position

Positions are bounding boxes in the coordinates of the spread, in
points. The origin is the center of the spread, so `top` and `left` can
be negative. They are calculated from the anchor points of the item's
path, after applying the transformations of the item and of any groups
it is in. This means that:

- Curved paths are approximated by their anchor points, not their
  curves.

- Stroke weight is not included.

- Rotated or skewed items are reported with the box that encloses them.

An item is assigned to the page it overlaps most. Items that don't
overlap any page (for example on the pasteboard) have `NA` for `page`.
Groups are placed using the box that encloses all of their items.

Anchored items have no position on a spread: their position depends on
the text they are anchored in. For them `spread`, `page` and `page_name`
are `NA`, `top`, `left`, `bottom` and `right` are `NA`, and `width` and
`height` are the size of the item's path. The `story` column gives the
story that contains the anchor (use it with
[`idml_get_paragraphs()`](https://elipousson.github.io/idmlr/reference/idml_get_paragraphs.md)
to find the text).

## Examples

``` r
path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
idml <- read_idml(path)

idml_get_page_items(idml)
#> # A tibble: 1 × 26
#>   self  spread source story page  page_name group item_type name 
#>   <chr> <chr>  <chr>  <chr> <chr> <chr>     <chr> <chr>     <chr>
#> 1 u2e7  u2ce   parent NA    u2d3  A         NA    TextFrame $ID/ 
#> # ℹ 17 more variables: applied_object_style <chr>, parent_story <chr>,
#> #   previous_text_frame <chr>, next_text_frame <chr>, item_layer <chr>,
#> #   locked <lgl>, visible <lgl>, top <dbl>, left <dbl>, bottom <dbl>,
#> #   right <dbl>, width <dbl>, height <dbl>, fill_color <chr>,
#> #   stroke_color <chr>, stroke_weight <dbl>, image_link <chr>
```
