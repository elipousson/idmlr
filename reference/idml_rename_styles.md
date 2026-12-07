# Rename styles in an `idml` object

`idml_rename_styles()` changes the names of styles and updates
everything that refers to them. A style is identified by its `self`
value (see
[`idml_get_styles()`](https://elipousson.github.io/idmlr/reference/idml_get_styles.md)),
which includes its name, so a rename changes `self` too. All references
to the old `self` are replaced:

## Usage

``` r
idml_rename_styles(idml, from, to, error_call = caller_env())
```

## Arguments

- idml:

  An [idml](https://elipousson.github.io/idmlr/reference/idml.md) object
  created with
  [`read_idml()`](https://elipousson.github.io/idmlr/reference/read_idml.md).

- from:

  The `self` values of the styles to rename.

- to:

  The new names, without the group: a character vector the same length
  as `from`. A name can't already be used by a style of the same type in
  the same group.

- error_call:

  The execution environment of a currently running function, e.g.
  `caller_env()`. The function will be mentioned in error messages as
  the source of the error. See the `call` argument of
  [`abort()`](https://rlang.r-lib.org/reference/abort.html) for more
  information.

## Value

A new `idml` object.

## Details

- other styles (`based_on`, `next_style`, nested styles, cell styles of
  a table style and so on),

- the text, tables, and page items in stories, spreads and parent pages,

- TOC styles, text variables in `designmap.xml`, and XML mappings.

For paragraph styles, the entries of TOC styles that name the style are
also updated. See
[`idml_get_style_dependencies()`](https://elipousson.github.io/idmlr/reference/idml_get_style_dependencies.md)
and
[`idml_count_style_usage()`](https://elipousson.github.io/idmlr/reference/idml_count_style_usage.md)
for what a style is used by.

Only the name is changed: a style stays in the same group, and the group
can't be renamed. Built-in styles (`is_default = TRUE`) can't be
renamed. Names can't contain `":"` (InDesign's separator for style
groups) or `"%"`.

The original `idml` object is not changed.

## Examples

``` r
path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
idml <- read_idml(path)

styles <- idml_get_styles(idml, type = "paragraph")
self <- styles$self[!styles$is_default][[1]]
renamed <- idml_rename_styles(idml, from = self, to = "New name")
```
