# Get layers from an `idml` object

`idml_get_layers()` returns one row per layer defined in
`designmap.xml`, in the order they are listed there. Page items refer to
their layer by `self` (the `item_layer` column of
[`idml_get_page_items()`](https://elipousson.github.io/idmlr/reference/idml_get_page_items.md)).

## Usage

``` r
idml_get_layers(idml, error_call = caller_env())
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

A tibble with columns `self`, `order`, `name`, `visible`, `locked`,
`printable`, `ignore_wrap` (text wrap is ignored for objects on the
layer), `show_guides`, `lock_guides`, `layer_color` (the colour used to
mark the layer in InDesign, e.g. `"LightBlue"`), and `n_items`, the
number of page items on the layer (document spreads, parent pages and
anchored objects; see
[`idml_get_page_items()`](https://elipousson.github.io/idmlr/reference/idml_get_page_items.md)).

## Examples

``` r
path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
idml <- read_idml(path)

idml_get_layers(idml)
#> # A tibble: 1 × 11
#>   self  order name  visible locked printable ignore_wrap show_guides lock_guides
#>   <chr> <int> <chr> <lgl>   <lgl>  <lgl>     <lgl>       <lgl>       <lgl>      
#> 1 ucb       1 Laye… TRUE    FALSE  TRUE      FALSE       TRUE        FALSE      
#> # ℹ 2 more variables: layer_color <chr>, n_items <int>
```
