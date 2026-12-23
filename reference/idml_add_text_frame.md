# Add a text frame to a page

`idml_add_text_frame()` puts a text frame on a page of the document, so
a story shows up on it. This is the step between a template whose text
frame is on a parent page (where it can't hold the document's text) and
[`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md),
which fills a story with content.

## Usage

``` r
idml_add_text_frame(
  idml,
  page,
  story = NULL,
  bounds = NULL,
  object_style = NULL,
  layer = NULL,
  error_call = caller_env()
)
```

## Arguments

- idml:

  An [idml](https://elipousson.github.io/idmlr/reference/idml.md) object
  created with
  [`read_idml()`](https://elipousson.github.io/idmlr/reference/read_idml.md).

- page:

  The `self` of one or more document pages (see
  [`idml_get_pages()`](https://elipousson.github.io/idmlr/reference/idml_get_spreads.md)).

- story:

  `NULL` for a new story, or the `self` of a story. The story can't be
  one that is only in a text frame on a parent page or in an anchored
  one.

- bounds:

  `NULL` for the area inside the margins, or four numbers
  `c(top, left, bottom, right)` in points, measured from the top left
  corner of the page like `GeometricBounds`.

- object_style:

  The `self` of an object style (see
  [`idml_get_styles()`](https://elipousson.github.io/idmlr/reference/idml_get_styles.md)).
  Defaults to the style of the primary text frame of the parent page, or
  `"ObjectStyle/$ID/[Normal Text Frame]"`.

- layer:

  The `self` of a layer (see
  [`idml_get_layers()`](https://elipousson.github.io/idmlr/reference/idml_get_layers.md)).
  Defaults to the first layer.

- error_call:

  The execution environment of a currently running function, e.g.
  `caller_env()`. The function will be mentioned in error messages as
  the source of the error. See the `call` argument of
  [`abort()`](https://rlang.r-lib.org/reference/abort.html) for more
  information.

## Value

A new `idml` object.

## Details

With `story = NULL`, a new empty story is added, and it is the last row
of
[`idml_get_stories()`](https://elipousson.github.io/idmlr/reference/idml_get_stories.md).
With the `self` of a story, the frame shows that story.

## Threaded text frames

If the story is already in text frames on document pages, the new frame
is threaded after the last of them, so text that does not fit in those
continues in the new one. With several pages, each gets a text frame,
and the frames are threaded in the order of `page`. Use
[`idml_add_pages()`](https://elipousson.github.io/idmlr/reference/idml_add_pages.md)
first if the document has too few pages. How many pages a text needs is
only known when InDesign composes it: it marks text that does not fit as
overset.

## Position and style

The frame is a new item of the spread, not an override of a parent page
item (an override gets its own copy of the story in InDesign, and a link
to the parent item that is not recreated here). Without `bounds` it
fills the area inside the margins of the page, and uses the object style
of the primary text frame of the page's parent page when it has one.

## See also

[`idml_add_pages()`](https://elipousson.github.io/idmlr/reference/idml_add_pages.md),
[`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md),
[`idml_get_page_items()`](https://elipousson.github.io/idmlr/reference/idml_get_page_items.md)

## Examples

``` r
path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
idml <- read_idml(path)

pages <- idml_get_pages(idml)
page <- pages$self[pages$source == "document"][[1]]
framed <- idml_add_text_frame(idml, page)

idml_get_page_items(framed)
#> # A tibble: 2 × 26
#>   self  spread source   story page  page_name group item_type name 
#>   <chr> <chr>  <chr>    <chr> <chr> <chr>     <chr> <chr>     <chr>
#> 1 u2e9  uce    document NA    ud3   1         NA    TextFrame $ID/ 
#> 2 u2e7  u2ce   parent   NA    u2d3  A         NA    TextFrame $ID/ 
#> # ℹ 17 more variables: applied_object_style <chr>, parent_story <chr>,
#> #   previous_text_frame <chr>, next_text_frame <chr>, item_layer <chr>,
#> #   locked <lgl>, visible <lgl>, top <dbl>, left <dbl>, bottom <dbl>,
#> #   right <dbl>, width <dbl>, height <dbl>, fill_color <chr>,
#> #   stroke_color <chr>, stroke_weight <dbl>, image_link <chr>

# Three pages with threaded text frames
longer <- idml_add_pages(idml, 2)
pages <- idml_get_pages(longer)
threaded <- idml_add_text_frame(longer, pages$self[pages$source == "document"])
idml_get_page_items(threaded)[c("page_name", "previous_text_frame", "self", "next_text_frame")]
#> # A tibble: 4 × 4
#>   page_name previous_text_frame self  next_text_frame
#>   <chr>     <chr>               <chr> <chr>          
#> 1 1         NA                  u2ed  u2ee           
#> 2 2         u2ed                u2ee  u2ef           
#> 3 3         u2ee                u2ef  NA             
#> 4 A         NA                  u2e7  NA             
```
