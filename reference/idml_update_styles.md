# Update styles in an `idml` object

`idml_update_styles()` changes the definitions of existing styles. It
takes a data frame in the form returned by
[`idml_get_styles()`](https://elipousson.github.io/idmlr/reference/idml_get_styles.md):
edit the values you want to change and pass the rows back. Only the
values that differ from the current definition are changed, so you can
pass whole rows or only the `self` column plus the columns you want to
change. Like `dplyr::rows_update()`, styles are matched on `self`.

## Usage

``` r
idml_update_styles(idml, styles, error_call = caller_env())
```

## Arguments

- idml:

  An [idml](https://elipousson.github.io/idmlr/reference/idml.md) object
  created with
  [`read_idml()`](https://elipousson.github.io/idmlr/reference/read_idml.md).

- styles:

  A data frame with a `self` column and the columns to update.

- error_call:

  The execution environment of a currently running function, e.g.
  `caller_env()`. The function will be mentioned in error messages as
  the source of the error. See the `call` argument of
  [`abort()`](https://rlang.r-lib.org/reference/abort.html) for more
  information.

## Value

A new `idml` object.

## Details

`NA` means inherited (see
[`idml_get_styles()`](https://elipousson.github.io/idmlr/reference/idml_get_styles.md)),
so setting a value to `NA` removes the property from the style.

A property that the style does not set yet is added in the same way as
the other styles of that type store it (as an attribute or as an element
in `Properties`). This only works for properties that at least one style
of the type already sets; otherwise it is an error. Only simple values
can be updated: the `properties` list-column is ignored, and tab lists,
nested styles and other values that are lists.

Renaming or moving a style needs the references to it to be updated, so
changing `name`, `group`, `style_type`, `is_default`, or `self` is an
error. Changing `based_on` is allowed, but does not check for loops; see
[`idml_get_style_dependencies()`](https://elipousson.github.io/idmlr/reference/idml_get_style_dependencies.md).

The original `idml` object is not changed.

## Examples

``` r
path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
idml <- read_idml(path)

styles <- idml_get_styles(idml, type = "paragraph")
styles$point_size[styles$name == "Body"] <- 11
updated <- idml_update_styles(idml, styles)
```
