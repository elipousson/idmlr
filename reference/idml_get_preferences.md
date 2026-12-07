# Get document preferences from an `idml` object

`idml_get_preferences()` returns the document preferences stored in
`Resources/Preferences.xml` (text defaults, grid and guide settings,
margins, text frame and story settings, export options, and so on) in
long format: one row per preference property. The long format is used
because the preference elements have different properties.

## Usage

``` r
idml_get_preferences(idml, preference = NULL, error_call = caller_env())
```

## Arguments

- idml:

  An [idml](https://elipousson.github.io/idmlr/reference/idml.md) object
  created with
  [`read_idml()`](https://elipousson.github.io/idmlr/reference/read_idml.md).

- preference:

  Names of preference elements to return (e.g. `"GridPreference"`,
  `"TextDefault"`). Names are matched exactly as written in the file.
  Default `NULL` returns all preferences.

- error_call:

  The execution environment of a currently running function, e.g.
  `caller_env()`. The function will be mentioned in error messages as
  the source of the error. See the `call` argument of
  [`abort()`](https://rlang.r-lib.org/reference/abort.html) for more
  information.

## Value

A tibble with columns `preference` (the element name, e.g.
`"GridPreference"`), `property` (snake_case, e.g.
`"document_grid_shown"`), `value` (always a string), and `type` (the
IDML type, such as `"enumeration"` or `"unit"`, for properties stored as
child elements; `NA` for attributes).

## Details

Properties stored as attributes (most simple values) and properties
stored as child elements of `Properties` (for example colours, e.g.
`GridColor`) are both returned. Properties made of nested elements
(lists and records, such as some tab or font settings) are skipped; use
`idml_get_xml(idml, "Resources/Preferences.xml")` for the full XML.

## Examples

``` r
path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
idml <- read_idml(path)

idml_get_preferences(idml, preference = "GridPreference")
#> # A tibble: 14 × 4
#>    preference     property                      value                      type 
#>    <chr>          <chr>                         <chr>                      <chr>
#>  1 GridPreference document_grid_shown           false                      NA   
#>  2 GridPreference document_grid_snapto          false                      NA   
#>  3 GridPreference horizontal_gridline_division  72                         NA   
#>  4 GridPreference vertical_gridline_division    72                         NA   
#>  5 GridPreference horizontal_grid_subdivision   8                          NA   
#>  6 GridPreference vertical_grid_subdivision     8                          NA   
#>  7 GridPreference grids_in_back                 true                       NA   
#>  8 GridPreference baseline_grid_shown           false                      NA   
#>  9 GridPreference baseline_start                36                         NA   
#> 10 GridPreference baseline_division             12                         NA   
#> 11 GridPreference baseline_view_threshold       75                         NA   
#> 12 GridPreference baseline_grid_relative_option TopOfPageOfBaselineGridRe… NA   
#> 13 GridPreference grid_color                    LightGray                  enum…
#> 14 GridPreference baseline_color                LightBlue                  enum…
```
