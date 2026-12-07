# idmlr

idmlr reads, modifies, and writes InDesign Markup Language (IDML) files.
An IDML file is a zip archive of XML parts. idmlr reads it into an
`idml` object, gives you data frames for the text, styles, resources,
and layout, and lets you change styles and write a new file.

idmlr works on the XML only. It does not need InDesign, and it has not
been tested by opening its output in InDesign.

## Installation

You can install the development version of idmlr from
[GitHub](https://github.com/) with:

``` r

# install.packages("pak")
pak::pkg_install("elipousson/idmlr")
```

## Usage

``` r

library(idmlr)
```

This is a basic example which shows you how to read an IDML file:

``` r

idml <- read_idml(system.file("idml/letter_portrait_standard.idml", package = "idmlr"))

idml
#> <idml>: 'letter_portrait_standard.idml'
#> Extracted to: '/private/var/folders/3f/50m42dx1333_dfqb5772j6_40000gn/T/Rtmpn6sJle/idml_17e6c3a1f9318'
#> Spreads: 1, master spreads: 1, stories: 1
```

Use the `idml_get_*()` functions to get data frames of the text and
styles in the file:

``` r

idml_get_paragraphs(idml)
#> # A tibble: 1 × 7
#>   story table cell  paragraph paragraph_style              character_style text 
#>   <chr> <chr> <chr>     <int> <chr>                        <chr>           <chr>
#> 1 u2d5  <NA>  <NA>          1 ParagraphStyle/$ID/NormalPa… CharacterStyle… ""

idml_get_styles(idml, type = "paragraph")
#> # A tibble: 13 × 331
#>    style_type self       name  group based_on is_default imported split_document
#>    <chr>      <chr>      <chr> <chr> <chr>    <lgl>      <lgl>    <lgl>         
#>  1 paragraph  Paragraph… $ID/… <NA>  <NA>     TRUE       FALSE    FALSE         
#>  2 paragraph  Paragraph… $ID/… <NA>  Paragra… TRUE       FALSE    FALSE         
#>  3 paragraph  Paragraph… Para… <NA>  Paragra… FALSE      FALSE    FALSE         
#>  4 paragraph  Paragraph… Tabl… <NA>  Paragra… FALSE      FALSE    FALSE         
#>  5 paragraph  Paragraph… Tabl… <NA>  Paragra… FALSE      FALSE    FALSE         
#>  6 paragraph  Paragraph… Tabl… <NA>  Paragra… FALSE      FALSE    FALSE         
#>  7 paragraph  Paragraph… Tabl… <NA>  Paragra… FALSE      FALSE    FALSE         
#>  8 paragraph  Paragraph… Tabl… <NA>  Paragra… FALSE      FALSE    FALSE         
#>  9 paragraph  Paragraph… Tabl… <NA>  Paragra… FALSE      FALSE    FALSE         
#> 10 paragraph  Paragraph… Tabl… <NA>  Paragra… FALSE      FALSE    FALSE         
#> 11 paragraph  Paragraph… Tabl… <NA>  Paragra… FALSE      FALSE    FALSE         
#> 12 paragraph  Paragraph… Tabl… <NA>  Paragra… FALSE      FALSE    FALSE         
#> 13 paragraph  Paragraph… Tabl… <NA>  Paragra… FALSE      FALSE    FALSE         
#> # ℹ 323 more variables: emit_css <lgl>, style_unique_id <chr>,
#> #   include_class <lgl>, extended_keyboard_shortcut <chr>,
#> #   empty_nested_styles <lgl>, empty_line_styles <lgl>,
#> #   empty_grep_styles <lgl>, fill_color <chr>, font_style <chr>,
#> #   point_size <dbl>, horizontal_scale <dbl>, kerning_method <chr>,
#> #   ligatures <lgl>, page_number_type <chr>, stroke_weight <dbl>,
#> #   tracking <dbl>, composer <chr>, drop_cap_characters <dbl>, …
```

Style properties are also available in a long format, with inherited
values filled in if you set `values = "resolved"`:

``` r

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

Use
[`idml_get_xml()`](https://elipousson.github.io/idmlr/reference/idml_get_xml.md)
to get the underlying XML for any part of the file:

``` r

idml_get_xml(idml, "Resources/Fonts.xml")
#> {xml_document}
#> <Fonts DOMVersion="18.5" xmlns:idPkg="http://ns.adobe.com/AdobeInDesign/idml/1.0/packaging">
#> [1] <FontFamily Self="di3f" Name="Minion Pro">\n  <Font Self="di3fFontnMinion ...
#> [2] <FontFamily Self="di9d" Name="Myriad Pro">\n  <Font Self="di9dFontnMyriad ...
#> [3] <FontFamily Self="diaa" Name="Kozuka Mincho Pr6N">\n  <Font Self="diaaFon ...
#> [4] <FontFamily Self="di222" Name="Courier New">\n  <Font Self="di222FontnCou ...
#> [5] <CompositeFont Self="CompositeFont/$ID/[No composite font]" Name="$ID/[No ...
```

## Finding out how styles are used

Count where each style is applied, and which other styles depend on it:

``` r

idml_count_style_usage(idml, type = "paragraph")
#> # A tibble: 13 × 12
#>    style_type self   name  group is_default defined count n_stories n_characters
#>    <chr>      <chr>  <chr> <chr> <lgl>      <lgl>   <int>     <int>        <int>
#>  1 paragraph  Parag… $ID/… <NA>  TRUE       TRUE        0         0            0
#>  2 paragraph  Parag… $ID/… <NA>  TRUE       TRUE        1         1            0
#>  3 paragraph  Parag… Para… <NA>  FALSE      TRUE        0         0            0
#>  4 paragraph  Parag… Tabl… <NA>  FALSE      TRUE        0         0            0
#>  5 paragraph  Parag… Tabl… <NA>  FALSE      TRUE        0         0            0
#>  6 paragraph  Parag… Tabl… <NA>  FALSE      TRUE        0         0            0
#>  7 paragraph  Parag… Tabl… <NA>  FALSE      TRUE        0         0            0
#>  8 paragraph  Parag… Tabl… <NA>  FALSE      TRUE        0         0            0
#>  9 paragraph  Parag… Tabl… <NA>  FALSE      TRUE        0         0            0
#> 10 paragraph  Parag… Tabl… <NA>  FALSE      TRUE        0         0            0
#> 11 paragraph  Parag… Tabl… <NA>  FALSE      TRUE        0         0            0
#> 12 paragraph  Parag… Tabl… <NA>  FALSE      TRUE        0         0            0
#> 13 paragraph  Parag… Tabl… <NA>  FALSE      TRUE        0         0            0
#> # ℹ 3 more variables: n_based_on <int>, n_next_style <int>,
#> #   n_referenced_by <int>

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

Other getters cover the rest of the document:
[`idml_get_colors()`](https://elipousson.github.io/idmlr/reference/idml_get_colors.md),
[`idml_get_inks()`](https://elipousson.github.io/idmlr/reference/idml_get_inks.md),
[`idml_get_stroke_styles()`](https://elipousson.github.io/idmlr/reference/idml_get_stroke_styles.md),
[`idml_get_fonts()`](https://elipousson.github.io/idmlr/reference/idml_get_fonts.md),
[`idml_get_composite_fonts()`](https://elipousson.github.io/idmlr/reference/idml_get_composite_fonts.md),
[`idml_get_toc_styles()`](https://elipousson.github.io/idmlr/reference/idml_get_toc_styles.md),
[`idml_get_layers()`](https://elipousson.github.io/idmlr/reference/idml_get_layers.md),
[`idml_get_pages()`](https://elipousson.github.io/idmlr/reference/idml_get_spreads.md),
[`idml_get_spreads()`](https://elipousson.github.io/idmlr/reference/idml_get_spreads.md),
[`idml_get_parent_pages()`](https://elipousson.github.io/idmlr/reference/idml_get_spreads.md),
[`idml_get_page_items()`](https://elipousson.github.io/idmlr/reference/idml_get_page_items.md),
[`idml_get_stories()`](https://elipousson.github.io/idmlr/reference/idml_get_stories.md),
[`idml_get_links()`](https://elipousson.github.io/idmlr/reference/idml_get_links.md),
[`idml_get_sections()`](https://elipousson.github.io/idmlr/reference/idml_get_sections.md),
[`idml_get_text_variables()`](https://elipousson.github.io/idmlr/reference/idml_get_text_variables.md),
[`idml_get_preferences()`](https://elipousson.github.io/idmlr/reference/idml_get_preferences.md),
[`idml_get_metadata()`](https://elipousson.github.io/idmlr/reference/idml_get_metadata.md),
and
[`idml_get_tags()`](https://elipousson.github.io/idmlr/reference/idml_get_tags.md).

## Changing styles and writing a file

Functions that change an `idml` object return a new object and leave the
original alone. Styles are identified by their `self` value. Renaming or
moving a style also updates every reference to it in the styles and in
the text.

``` r

new <- idml |>
  idml_add_styles(
    data.frame(style_type = "paragraph", name = "Pull quote", based_on = "ParagraphStyle/$ID/[No paragraph style]")
  ) |>
  idml_rename_styles(from = "ParagraphStyle/Pull quote", to = "Callout")

tail(idml_get_styles(new, type = "paragraph")$name, 3)
#> [1] "TablePar > TableHeader > CenterAlign"
#> [2] "TablePar > TableHeader > RightAlign" 
#> [3] "Callout"
```

[`write_idml()`](https://elipousson.github.io/idmlr/reference/write_idml.md)
writes the result to a new file. It will not overwrite a file unless you
ask it to.

``` r

path <- tempfile(fileext = ".idml")
write_idml(new, path)
tail(idml_get_styles(read_idml(path), type = "paragraph")$name, 3)
#> [1] "TablePar > TableHeader > CenterAlign"
#> [2] "TablePar > TableHeader > RightAlign" 
#> [3] "Callout"
```

| Function | What it does |
|----|----|
| [`idml_update_styles()`](https://elipousson.github.io/idmlr/reference/idml_update_styles.md) | Change style properties from a data frame, like the one [`idml_get_styles()`](https://elipousson.github.io/idmlr/reference/idml_get_styles.md) returns |
| [`idml_add_styles()`](https://elipousson.github.io/idmlr/reference/idml_add_styles.md) | Add new styles |
| [`idml_rename_styles()`](https://elipousson.github.io/idmlr/reference/idml_rename_styles.md) | Rename styles and update references to them |
| [`idml_move_styles()`](https://elipousson.github.io/idmlr/reference/idml_move_styles.md) | Move styles to another style group |
| [`idml_rename_style_groups()`](https://elipousson.github.io/idmlr/reference/idml_rename_style_groups.md) | Rename a style group and the styles in it |
| [`idml_delete_styles()`](https://elipousson.github.io/idmlr/reference/idml_delete_styles.md) | Delete styles, optionally replacing uses of them with another style |
| [`idml_import_styles()`](https://elipousson.github.io/idmlr/reference/idml_import_styles.md) | Copy styles, and the colors and other resources they need, from another file |
| [`write_idml()`](https://elipousson.github.io/idmlr/reference/write_idml.md) | Write an `idml` object to a file |

## Limits

- Only styles can be changed so far. Text, pages, and page items are
  read-only.
- [`idml_import_styles()`](https://elipousson.github.io/idmlr/reference/idml_import_styles.md)
  does not copy fonts, composite fonts, or parent pages. It reports
  fonts the target file lacks.
- Group names that contain a colon are not supported.
