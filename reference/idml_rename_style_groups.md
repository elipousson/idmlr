# Rename style groups in an `idml` object

`idml_rename_style_groups()` renames a style group (a folder in
InDesign's styles panels). The group is part of the identity of every
style in it, including the styles in groups nested inside it, so their
`self` values change and all references to them are updated, as in
[`idml_rename_styles()`](https://elipousson.github.io/idmlr/reference/idml_rename_styles.md).

## Usage

``` r
idml_rename_style_groups(
  idml,
  group,
  to,
  type = c("paragraph", "character", "object", "table", "cell"),
  error_call = caller_env()
)
```

## Arguments

- idml:

  An [idml](https://elipousson.github.io/idmlr/reference/idml.md) object
  created with
  [`read_idml()`](https://elipousson.github.io/idmlr/reference/read_idml.md).

- group:

  The group to rename, with nested groups separated by `" > "`.

- to:

  The new name of the group (a single name, not a path).

- type:

  Types of style group to rename. Defaults to all types that have the
  group.

- error_call:

  The execution environment of a currently running function, e.g.
  `caller_env()`. The function will be mentioned in error messages as
  the source of the error. See the `call` argument of
  [`abort()`](https://rlang.r-lib.org/reference/abort.html) for more
  information.

## Value

A new `idml` object.

## Details

A group is given as in the `group` column of
[`idml_get_styles()`](https://elipousson.github.io/idmlr/reference/idml_get_styles.md),
with nested groups separated by `" > "`. `to` is the new name of the
last group in the path: `idml_rename_style_groups(idml, "A > B", "C")`
renames the group `B` inside `A` to `C`. Groups of different types
(paragraph style groups and character style groups, for example) are
separate, so by default every type that has the group is renamed. Use
`type` to limit it.

The new name can't be used by another group at the same level, and can't
contain `":"` or `"%"`. TOC styles are not in groups.

The original `idml` object is not changed.

## Examples

``` r
path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
idml <- read_idml(path)

idml <- idml_add_styles(
  idml,
  data.frame(style_type = "paragraph", name = "Caption", group = "Old")
)
idml <- idml_rename_style_groups(idml, "Old", "New")
```
