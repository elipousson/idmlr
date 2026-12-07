# Move styles to a different style group

`idml_move_styles()` moves styles into a style group (a folder in
InDesign's styles panels), creating the group if it does not exist yet.
The group is part of a style's identity, so a move changes `self` and
every reference to the style is updated, as in
[`idml_rename_styles()`](https://elipousson.github.io/idmlr/reference/idml_rename_styles.md).

## Usage

``` r
idml_move_styles(idml, from, group, error_call = caller_env())
```

## Arguments

- idml:

  An [idml](https://elipousson.github.io/idmlr/reference/idml.md) object
  created with
  [`read_idml()`](https://elipousson.github.io/idmlr/reference/read_idml.md).

- from:

  The `self` values of the styles to rename.

- group:

  The group to move the styles to: a single value or one for each style
  in `from`.

- error_call:

  The execution environment of a currently running function, e.g.
  `caller_env()`. The function will be mentioned in error messages as
  the source of the error. See the `call` argument of
  [`abort()`](https://rlang.r-lib.org/reference/abort.html) for more
  information.

## Value

A new `idml` object.

## Details

Nested groups are written as in the `group` column of
[`idml_get_styles()`](https://elipousson.github.io/idmlr/reference/idml_get_styles.md),
separated by `" > "`, for example `"Headings > Numbered"`. Use `NA` to
move a style out of all groups. Groups that become empty are left in
place.

Built-in styles can't be moved, and TOC styles are not in groups. A
style can't be moved to a group that already has a style with the same
name.

The original `idml` object is not changed.

## Examples

``` r
path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
idml <- read_idml(path)

styles <- idml_get_styles(idml, type = "paragraph")
self <- styles$self[!styles$is_default][[1]]
moved <- idml_move_styles(idml, from = self, group = "Archive")
```
