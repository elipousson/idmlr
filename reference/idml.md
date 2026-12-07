# The `idml` class

An `idml` object represents an unzipped IDML package. It is modelled on
the way the officer package represents Word documents: the parts of the
package are parsed once and held in memory as `xml_document` objects.

## Usage

``` r
idml(
  file = character(),
  path = character(),
  contents = list(),
  entries = character()
)

new_idml(
  file,
  path,
  contents,
  entries = character(),
  error_call = caller_env()
)

validate_idml(idml, arg = caller_arg(idml), error_call = caller_env())
```

## Arguments

- file:

  File name for input IDML file.

- path:

  Path to location of unzipped IDML file. This is the directory where
  the XML files are located.

- contents:

  A named list of `xml_document` objects.

- entries:

  A character vector of archive entry paths.

- error_call:

  The execution environment of a currently running function, e.g.
  `caller_env()`. The function will be mentioned in error messages as
  the source of the error. See the `call` argument of
  [`abort()`](https://rlang.r-lib.org/reference/abort.html) for more
  information.

- idml:

  An `idml` class object.

- arg:

  An argument name for `idml` used in error messages.

## Properties

- `file`: File name of the source IDML file (a string).

- `path`: Directory the IDML file was extracted to (a string).

- `contents`: A named list of parts. Top-level XML files (e.g.
  "designmap.xml") are `xml_document` objects, the "mimetype" part is a
  string, and directories (e.g. "Resources", "Spreads", "Stories") are
  named lists of `xml_document` objects.

- `entries`: Paths of all files in the source archive, relative to the
  package root and in the original archive order (directory entries are
  dropped). This includes files that are not held in `contents` (for
  example embedded images or fonts); those stay in `path`.
  [`write_idml()`](https://elipousson.github.io/idmlr/reference/write_idml.md)
  will use `entries` to rebuild the archive with "mimetype" first. Empty
  if the object was not created from a file.

Properties are accessed with `@`, e.g. `idml@contents`. The class
validator checks that `contents` has a "mimetype" part with the value
`"application/vnd.adobe.indesign-idml-package"`, and that "mimetype" is
the first of the `entries` (when there are any). If
"META-INF/container.xml" is present, it must have a `rootfile` with
`full-path="designmap.xml"` and `contents` must have that
"designmap.xml" part.
