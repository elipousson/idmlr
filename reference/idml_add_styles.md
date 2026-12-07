# Add styles to an `idml` object

`idml_add_styles()` creates new styles. It takes a data frame in the
form returned by
[`idml_get_styles()`](https://elipousson.github.io/idmlr/reference/idml_get_styles.md):
one row for each new style, with the columns `style_type` and `name`,
and any of the properties to set (such as `point_size` or
`applied_font`).

## Usage

``` r
idml_add_styles(idml, styles, error_call = caller_env())
```

## Arguments

- idml:

  An [idml](https://elipousson.github.io/idmlr/reference/idml.md) object
  created with
  [`read_idml()`](https://elipousson.github.io/idmlr/reference/read_idml.md).

- styles:

  A data frame with a row for each new style and the columns
  `style_type` and `name`, and optionally `group`, `based_on` and the
  properties to set.

- error_call:

  The execution environment of a currently running function, e.g.
  `caller_env()`. The function will be mentioned in error messages as
  the source of the error. See the `call` argument of
  [`abort()`](https://rlang.r-lib.org/reference/abort.html) for more
  information.

## Value

A new `idml` object.

## Details

- `group` puts the style in a style group, written like the `group`
  column of
  [`idml_get_styles()`](https://elipousson.github.io/idmlr/reference/idml_get_styles.md)
  (nested groups are separated by `" > "`). The group is created if it
  does not exist. `NA` or no `group` column means no group.

- `based_on` is the `self` of the style to base the new style on. By
  default, new styles are based on the built-in default style of their
  type (such as `"[No paragraph style]"`), if the document defines it.

- Other columns set properties as in
  [`idml_update_styles()`](https://elipousson.github.io/idmlr/reference/idml_update_styles.md):
  `NA` leaves a property to be inherited, and a property can only be set
  if at least one style of the type already sets it in the document.

The `self` of a new style is made from its group and name, as InDesign
does. A style can't have the same group and name as an existing style of
the same type. Names can't contain `":"` or `"%"`. TOC styles can't be
added.

The original `idml` object is not changed.

## Examples

``` r
path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
idml <- read_idml(path)

new <- data.frame(
  style_type = "paragraph",
  name = "Caption",
  group = "Added",
  point_size = 8
)
idml <- idml_add_styles(idml, new)
```
