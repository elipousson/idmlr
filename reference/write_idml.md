# Write an `idml` object to an IDML file

`write_idml()` saves an `idml` object as a zipped IDML package that can
be opened in InDesign. The archive is built as the IDML specification
requires: the `mimetype` file comes first and is stored without
compression.

## Usage

``` r
write_idml(idml, file, overwrite = FALSE, error_call = caller_env())
```

## Arguments

- idml:

  An `idml` class object.

- file:

  Path of the IDML file to write.

- overwrite:

  Whether to replace `file` if it already exists.

- error_call:

  The execution environment of a currently running function, e.g.
  `caller_env()`. The function will be mentioned in error messages as
  the source of the error. See the `call` argument of
  [`abort()`](https://rlang.r-lib.org/reference/abort.html) for more
  information.

## Value

`file`, invisibly.

## Details

XML parts are written from the (possibly modified) documents in
`idml@contents`. Files that
[`read_idml()`](https://elipousson.github.io/idmlr/reference/read_idml.md)
did not read, such as embedded images, are copied from the directory in
`idml@path`, which must therefore still exist. Files are written in the
order of `idml@entries`, followed by any parts that were added to
`idml@contents`.

An XML part that is listed in `idml@entries` but has been removed from
`idml@contents` is left out of the archive.

A file read and written without changes has the same parts with the same
XML content, but the bytes are not guaranteed to match the original.

## Examples

``` r
path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
idml <- read_idml(path)

out <- tempfile(fileext = ".idml")
write_idml(idml, out)
```
