# Get stories from an `idml` object

`idml_get_stories()` returns one row per story, in the order listed in
`designmap.xml`. A story holds the text; text frames on spreads and
parent pages point to it (`parent_story` in
[`idml_get_page_items()`](https://elipousson.github.io/idmlr/reference/idml_get_page_items.md)).
Use
[`idml_get_paragraphs()`](https://elipousson.github.io/idmlr/reference/idml_get_paragraphs.md)
for the text itself.

## Usage

``` r
idml_get_stories(idml, error_call = caller_env())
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

A tibble with columns `self`, `file`, `order`, `story_title` (`NA` if
the story has no title), `user_text` (`FALSE` for stories InDesign
creates itself), `is_endnote_story`, `applied_toc_style`, `n_paragraphs`
and `n_characters` (from
[`idml_get_paragraphs()`](https://elipousson.github.io/idmlr/reference/idml_get_paragraphs.md);
paragraphs in table cells are included), `n_text_frames` (text frames on
spreads, parent pages and anchored in text that show the story), and
`n_pages` (document pages those frames are on).

## Details

A story with `n_text_frames = 0` is not placed in any text frame,
including frames anchored in text. That does not always mean it is
unused: footnotes and endnotes are reached from another story, and the
unplaced XML in the backing story is not included here (see
[`idml_get_xml_elements()`](https://elipousson.github.io/idmlr/reference/idml_get_tags.md)).

## Examples

``` r
path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
idml <- read_idml(path)

idml_get_stories(idml)
#> # A tibble: 1 × 11
#>   self  file      order story_title user_text is_endnote_story applied_toc_style
#>   <chr> <chr>     <int> <chr>       <lgl>     <lgl>            <chr>            
#> 1 u2d5  Story_u2…     1 NA          TRUE      FALSE            NA               
#> # ℹ 4 more variables: n_paragraphs <int>, n_characters <int>,
#> #   n_text_frames <int>, n_pages <int>
```
