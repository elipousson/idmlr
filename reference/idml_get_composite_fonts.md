# Get composite fonts from an `idml` object

`idml_get_composite_fonts()` returns the composite fonts defined in
`Resources/Fonts.xml`. A composite font combines several fonts, each for
a set of characters (for example Kanji, Kana, punctuation, or digits),
and can be applied to text like a single font. Every document includes
the built-in `"[No composite font]"`.

## Usage

``` r
idml_get_composite_fonts(idml, error_call = caller_env())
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

A tibble with columns:

- `self`, `name`: Composite font identifier and name (without the `$ID/`
  prefix used for built-in names).

- `built_in`: Whether the composite font is built in to InDesign.

- `entry_self`, `entry_name`: Identifier and name of the entry, such as
  `"Kanji"` or `"Numbers"`.

- `applied_font`: The font family used for the entry.

- `font_style`: The font style of the entry (such as `"Regular"` or the
  abbreviation `"R"` that InDesign stores for some built-in entries).

- `custom_characters`: Characters the entry applies to, for entries that
  are defined by a character list (`NA` for the built-in character
  classes).

- `relative_size`, `horizontal_scale`, `vertical_scale`,
  `baseline_shift`: Size and position adjustments for the entry's
  characters.

- `scale_option`, `locked`: Whether scaling is applied, and whether the
  entry is locked.

## Details

The result has one row for each entry of each composite font. Composite
fonts with no entries have a single row with `NA` entry columns. Use
[`idml_get_fonts()`](https://elipousson.github.io/idmlr/reference/idml_get_fonts.md)
for the ordinary fonts that entries refer to.

## Examples

``` r
path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
idml <- read_idml(path)

idml_get_composite_fonts(idml)
#> # A tibble: 6 × 14
#>   self              name  built_in entry_self entry_name applied_font font_style
#>   <chr>             <chr> <lgl>    <chr>      <chr>      <chr>        <chr>     
#> 1 CompositeFont/$I… [No … TRUE     ua9        Kanji      Kozuka Minc… R         
#> 2 CompositeFont/$I… [No … TRUE     uab        Kana       Kozuka Minc… R         
#> 3 CompositeFont/$I… [No … TRUE     uac        Punctuati… Kozuka Minc… R         
#> 4 CompositeFont/$I… [No … TRUE     uad        Symbols    Kozuka Minc… R         
#> 5 CompositeFont/$I… [No … TRUE     uae        Alphabetic Minion Pro   Regular   
#> 6 CompositeFont/$I… [No … TRUE     uaf        Numbers    Minion Pro   Regular   
#> # ℹ 7 more variables: custom_characters <chr>, relative_size <dbl>,
#> #   horizontal_scale <dbl>, vertical_scale <dbl>, baseline_shift <dbl>,
#> #   scale_option <lgl>, locked <lgl>
```
