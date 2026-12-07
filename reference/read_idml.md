# Read an InDesign Markup Language (IDML) file to a `idml` object

`read_idml()` takes a file path for an `idml` file and returns an `idml`
object: a list containing a file name, the directory the file was
extracted to, and the contents of the file as a list of `xml_document`
objects and character vectors (for the MIMETYPE file only). Files that
are not XML (such as embedded images) are not read, but remain in the
extraction directory and are listed in the `entries` property.

## Usage

``` r
read_idml(file, ..., exdir = tempfile("idml_"), error_call = caller_env())
```

## Arguments

- file:

  Path or URL to a file ending in a `.idml` file extension.

- ...:

  Additional parameters passed to
  [`xml2::read_xml()`](http://xml2.r-lib.org/reference/read_xml.md)

- exdir:

  Directory to extract files to when using
  [`utils::unzip()`](https://rdrr.io/r/utils/unzip.html). Default: a new
  temporary directory created for each call. Only files extracted from
  `file` are read, so `exdir` may already contain other files.

- error_call:

  The execution environment of a currently running function, e.g.
  `caller_env()`. The function will be mentioned in error messages as
  the source of the error. See the `call` argument of
  [`abort()`](https://rlang.r-lib.org/reference/abort.html) for more
  information.

## Value

A `idml` class object.

## Options

When `file` is a URL, the download timeout in seconds is taken from
`getOption("idmlr.timeout")` (default: 60).

## See also

[`xml2::read_xml()`](http://xml2.r-lib.org/reference/read_xml.md)
