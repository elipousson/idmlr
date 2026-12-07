# Get XML tags, mappings, and elements from an `idml` object

InDesign can tag document content with XML. The `XML/` folder of an IDML
package holds the tag definitions, the mappings between tags and styles,
and the XML elements that are not placed on a page. Most documents only
have the default `Root` tag.

## Usage

``` r
idml_get_tags(idml, error_call = caller_env())

idml_get_xml_mapping(idml, error_call = caller_env())

idml_get_xml_elements(idml, error_call = caller_env())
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

A tibble.

`idml_get_tags()` has columns `self`, `name`, `tag_color`.

`idml_get_xml_mapping()` has columns `self`, `direction` (`"import"`:
tag applied to a style on XML import, or `"export"`: style exported as a
tag), `markup_tag` (`self` of the tag), `mapped_style` (`self` of the
style), and for exports `include_master_page_stories`,
`include_pasteboard_stories`, `include_empty_stories` (`NA` for
imports).

`idml_get_xml_elements()` has columns `source` (the file the element is
in, e.g. `"BackingStory.xml"` or `"Story_u1.xml"`), `self`, `markup_tag`
(`self` of the tag), `parent` (`self` of the parent element, `NA` for
the root), and `xml_content` (`self` of the content item the element is
placed on; `NA` if none).

## Details

- `idml_get_tags()` returns one row per XML tag in `XML/Tags.xml`.

- `idml_get_xml_mapping()` returns one row per tag-to-style mapping in
  `XML/Mapping.xml`. This file only exists when the document has
  mappings, so most documents return a zero-row tibble. Mappings refer
  to styles by `self` (see
  [`idml_get_styles()`](https://elipousson.github.io/idmlr/reference/idml_get_styles.md)),
  so renaming or deleting a style also affects them.

- `idml_get_xml_elements()` returns one row per `XMLElement` in
  `XML/BackingStory.xml` (unplaced XML content) and in stories.

## Examples

``` r
path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
idml <- read_idml(path)

idml_get_tags(idml)
#> # A tibble: 1 × 3
#>   self        name  tag_color
#>   <chr>       <chr> <chr>    
#> 1 XMLTag/Root Root  LightBlue
idml_get_xml_mapping(idml)
#> # A tibble: 0 × 7
#> # ℹ 7 variables: self <chr>, direction <chr>, markup_tag <chr>,
#> #   mapped_style <chr>, include_master_page_stories <lgl>,
#> #   include_pasteboard_stories <lgl>, include_empty_stories <lgl>
idml_get_xml_elements(idml)
#> # A tibble: 1 × 5
#>   source           self  markup_tag  parent xml_content
#>   <chr>            <chr> <chr>       <chr>  <chr>      
#> 1 BackingStory.xml di2   XMLTag/Root NA     NA         
```
