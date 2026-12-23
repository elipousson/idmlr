# Check the styles of content against a template

`idml_check_content()` lists the styles that the content of an ICML file
uses and whether a template has them. Use it before
[`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md)
to see which styles would be imported, what to put in a `style_map`, and
which entries of a `style_map` do nothing, for example because a name is
misspelled.

## Usage

``` r
idml_check_content(
  idml,
  content,
  style_map = NULL,
  pandoc_names = c("standard", "simple"),
  error_call = caller_env()
)
```

## Arguments

- idml:

  An `idml` object: the template.

- content:

  An `idml` object from
  [`read_icml()`](https://elipousson.github.io/idmlr/reference/read_icml.md),
  or the path to an ICML file.

- style_map:

  A named character vector that maps styles of the content (the names)
  to styles of `idml` (the values), or the path to a YAML file with
  `idml-styles` (see "Styles of a template with other names"). Reading a
  file needs the yaml12 package.

- pandoc_names:

  The names to use for styles of content from pandoc: `"standard"`
  (default) keeps the names that pandoc's ICML writer gives them, and
  `"simple"` changes them (see "Simpler style names"). Use the same as
  in
  [`idml_add_pandoc_styles()`](https://elipousson.github.io/idmlr/reference/idml_add_pandoc_styles.md).

- error_call:

  The execution environment of a currently running function, e.g.
  `caller_env()`. The function will be mentioned in error messages as
  the source of the error. See the `call` argument of
  [`abort()`](https://rlang.r-lib.org/reference/abort.html) for more
  information.

## Value

A tibble with a row for each style that is applied in the content, and
for each entry of `style_map` that the content does not use:

- `style_type`: `"paragraph"`, `"character"`, `"table"`, `"cell"`, or
  `"object"`. `NA` for an unused entry of a `style_map` vector that is
  only a name.

- `name`: The name of the style in the content, with its style group
  (`"Group:Style"`), as used under `idml-styles` in a YAML file.

- `status`:

  - `"defined"`: the template has the style.

  - `"mapped"`: `style_map` changes it to a style that the template has.

  - `"missing"`: the template does not have the style and it is not in
    `style_map`.
    [`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md)
    imports it, or gives an error with `styles = "error"`.

  - `"missing_target"`: `style_map` changes it to a style that the
    template does not have, or to a name that several of its styles
    have. This is an error in
    [`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md).

  - `"unused"`: it is in `style_map` but the content does not use it.
    This is normal for a file that is shared by several documents.

- `count`: How many ranges of text, tables, or cells have the style.

- `self`: The `self` of the style in the content. `NA` for `"unused"`.

- `target`: The `self` of the style in the template that is used, or
  that is missing. `NA` for `"missing"`. For `"missing_target"` and
  `"unused"` it can be a name, as given in a `style_map` vector.

## Details

Styles are looked for where
[`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md)
does, which includes text in tables and footnotes. Built-in styles such
as `[No character style]` are left out, and so are styles of an
`override_map`.

## See also

[`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md),
[`idml_count_style_usage()`](https://elipousson.github.io/idmlr/reference/idml_count_style_usage.md)

## Examples

``` r
idml <- read_idml(system.file("idml/letter_portrait_standard.idml", package = "idmlr"))

icml <- tempfile(fileext = ".icml")
writeLines(
  c(
    '<Document DOMVersion="8.0" Self="doc">',
    '  <Story Self="story">',
    '    <ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/Header1">',
    "      <CharacterStyleRange><Content>Title</Content></CharacterStyleRange>",
    "    </ParagraphStyleRange>",
    '    <ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/Paragraph">',
    "      <CharacterStyleRange><Content>Hello</Content></CharacterStyleRange>",
    "    </ParagraphStyleRange>",
    "  </Story>",
    "</Document>"
  ),
  icml
)

idml_check_content(idml, icml)
#> # A tibble: 2 × 6
#>   style_type name      status  count self                     target            
#>   <chr>      <chr>     <chr>   <int> <chr>                    <chr>             
#> 1 paragraph  Header1   missing     1 ParagraphStyle/Header1   NA                
#> 2 paragraph  Paragraph defined     1 ParagraphStyle/Paragraph ParagraphStyle/Pa…
idml_check_content(idml, icml, style_map = c(Header1 = "TableCaption", Header9 = "Paragraph"))
#> # A tibble: 3 × 6
#>   style_type name      status  count self                     target            
#>   <chr>      <chr>     <chr>   <int> <chr>                    <chr>             
#> 1 paragraph  Header1   mapped      1 ParagraphStyle/Header1   ParagraphStyle/Ta…
#> 2 paragraph  Paragraph defined     1 ParagraphStyle/Paragraph ParagraphStyle/Pa…
#> 3 NA         Header9   unused      0 NA                       ParagraphStyle/Pa…
```
