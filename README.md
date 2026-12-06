
<!-- README.md is generated from README.Rmd. Please edit that file -->

# idmlr

<!-- badges: start -->

[![Lifecycle:
experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
[![License:
MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
<!-- badges: end -->

The goal of idmlr is to read and (eventually) modify and write InDesign
Markup Language (IDML) files.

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
#> Extracted to: '/private/var/folders/3f/50m42dx1333_dfqb5772j6_40000gn/T/RtmpcmjMTF/idml_26971bf93749'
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

Use `idml_get_xml()` to get the underlying XML for any part of the file:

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
