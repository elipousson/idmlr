# Import styles from another `idml` object

`idml_import_styles()` copies styles from one `idml` object (`from`)
into another (`idml`), together with what they need: styles that they
are based on or refer to (next styles, character styles for bullets and
nested styles, the cell styles of a table style, and so on), and the
colors, tints, gradients, mixed inks, stroke styles and inks that they
use. Parent pages and page items are not imported.

## Usage

``` r
idml_import_styles(
  idml,
  from,
  styles = NULL,
  type = c("paragraph", "character", "object", "table", "cell", "toc"),
  on_conflict = c("skip", "rename", "overwrite"),
  error_call = caller_env()
)
```

## Arguments

- idml:

  An [idml](https://elipousson.github.io/idmlr/reference/idml.md) object
  created with
  [`read_idml()`](https://elipousson.github.io/idmlr/reference/read_idml.md).

- from:

  An `idml` object to import styles from.

- styles:

  The `self` values of the styles to import. The default, `NULL`, is all
  styles of the types in `type` that are not built in.

- type:

  Types of style to import when `styles` is `NULL`.

- on_conflict:

  What to do when `idml` already has a style with the same `self` as one
  to import.

- error_call:

  The execution environment of a currently running function, e.g.
  `caller_env()`. The function will be mentioned in error messages as
  the source of the error. See the `call` argument of
  [`abort()`](https://rlang.r-lib.org/reference/abort.html) for more
  information.

## Value

A new `idml` object.

## Details

Styles, and the things that they need, that already exist in `idml`
(they have the same `self`) are not imported again: the styles that were
imported refer to the ones that are already there. Only the styles you
ask for with `styles` and `type` can conflict, and `on_conflict` says
what to do with them:

- `"skip"`: keep the style in `idml`.

- `"rename"`: import the style with a new name, such as
  `"Body (imported)"`, and refer to the new name from the other imported
  styles.

- `"overwrite"`: replace the style in `idml` with the one from `from`.
  Other styles that refer to it now use the new definition.

Imported styles keep their group, and the groups are created if needed.
TOC styles are imported with the paragraph styles that they list.

Fonts are not imported. A message lists the fonts that imported styles
use that are not in `idml`. Resources are matched by `self`: if a
resource in both documents has the same `self` but a different
definition, the one in `idml` is kept with a warning.

The original `idml` object is not changed.

## Examples

``` r
path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
from <- idml_add_styles(
  read_idml(path),
  data.frame(style_type = "paragraph", name = "Caption", point_size = 8)
)
idml <- read_idml(path)

idml <- idml_import_styles(idml, from)
```
