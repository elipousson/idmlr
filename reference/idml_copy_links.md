# Copy linked files to a folder and link to the copies

`idml_copy_links()` copies the files that a document links to (images,
PDFs, and other graphics, see
[`idml_get_links()`](https://elipousson.github.io/idmlr/reference/idml_get_links.md))
to a folder, and returns an `idml` object that links to the copies. This
keeps the images of a document together with it, like the Links folder
that InDesign makes for a package.

## Usage

``` r
idml_copy_links(
  idml,
  dir,
  paths = c("relative", "full"),
  error_call = caller_env()
)
```

## Arguments

- idml:

  An [idml](https://elipousson.github.io/idmlr/reference/idml.md) object
  created with
  [`read_idml()`](https://elipousson.github.io/idmlr/reference/read_idml.md).

- dir:

  The folder to copy the files to. It is created if it does not exist.
  Links that are already relative are looked up from the folder that
  contains `dir`.

- paths:

  How to write the links:

  - `"relative"` (default): from the folder that contains `dir`, for
    example `file:Links/photo.jpg`. The document has to be saved in that
    folder.

  - `"full"`: full paths, for a document that is saved somewhere else.

- error_call:

  The execution environment of a currently running function, e.g.
  `caller_env()`. The function will be mentioned in error messages as
  the source of the error. See the `call` argument of
  [`abort()`](https://rlang.r-lib.org/reference/abort.html) for more
  information.

## Value

A new `idml` object. Use
[`write_idml()`](https://elipousson.github.io/idmlr/reference/write_idml.md)
to save it.

## Details

A file that several links use is copied once. Files in `dir` are never
overwritten: if there is already a different file with the same name,
the copy gets a number (`"photo-1.jpg"`), and if it is the same file it
is used as it is.

Links to files that do not exist, and links that are not to files, such
as web addresses, are not changed, with a warning.

## Moving a document to another computer

Use a folder named `Links` and save the document next to it, then move
the two together. InDesign finds the files there, with relative links
and also with full paths that are no longer right (checked by opening
such files). InDesign itself writes full paths, also in the IDML file of
a package.

## See also

[`idml_get_links()`](https://elipousson.github.io/idmlr/reference/idml_get_links.md),
[`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md)

## Examples

``` r
idml <- read_idml(system.file("idml/letter_portrait_standard.idml", package = "idmlr"))

# This template has no links, so there is nothing to copy
idml_copy_links(idml, file.path(tempdir(), "Links")) |>
  write_idml(file.path(tempdir(), "document.idml"))
```
