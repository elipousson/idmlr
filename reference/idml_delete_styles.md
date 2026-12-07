# Delete styles from an `idml` object

`idml_delete_styles()` removes styles from `Resources/Styles.xml` and
replaces every reference to them, so the document stays valid. Use
[`idml_count_style_usage()`](https://elipousson.github.io/idmlr/reference/idml_count_style_usage.md)
and
[`idml_get_style_dependencies()`](https://elipousson.github.io/idmlr/reference/idml_get_style_dependencies.md)
first to see what a style is used by.

## Usage

``` r
idml_delete_styles(
  idml,
  styles,
  replace_with = NULL,
  error_call = caller_env()
)
```

## Arguments

- idml:

  An [idml](https://elipousson.github.io/idmlr/reference/idml.md) object
  created with
  [`read_idml()`](https://elipousson.github.io/idmlr/reference/read_idml.md).

- styles:

  The `self` values of the styles to delete.

- replace_with:

  The `self` of the style that takes the place of the deleted styles:
  one value, or one for each of `styles`. It must be a style of the same
  type that is not deleted. The default is `NULL`, the built-in default
  style of the type (such as `"[No paragraph style]"`).

- error_call:

  The execution environment of a currently running function, e.g.
  `caller_env()`. The function will be mentioned in error messages as
  the source of the error. See the `call` argument of
  [`abort()`](https://rlang.r-lib.org/reference/abort.html) for more
  information.

## Value

A new `idml` object.

## Details

What happens to the references to a deleted style:

- Text, tables, and page items that have the style applied get
  `replace_with` instead. So do other references to it, such as the next
  style, character styles used for bullets, or the cell styles of a
  table style.

- Styles that are based on the deleted style are based on the style it
  was based on (the first one that is not also deleted), or on
  `replace_with` if there is none. They stop inheriting the properties
  that the deleted style set, so their formatting can change: compare
  the result with `idml_get_style_properties(values = "resolved")` if it
  matters.

- Entries of TOC styles for a deleted paragraph style are removed.

Built-in styles can't be deleted.

The original `idml` object is not changed.

## Examples

``` r
path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
idml <- read_idml(path)

styles <- idml_count_style_usage(idml, type = "character")
unused <- styles$self[styles$count == 0 & !styles$is_default & styles$defined]
if (length(unused) > 0) {
  idml <- idml_delete_styles(idml, unused)
}
```
