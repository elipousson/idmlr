# Get document metadata from an `idml` object

`idml_get_metadata()` returns the XMP metadata stored in
`META-INF/metadata.xml`: creation, modification and metadata dates, the
creator tool, document title and description, and so on. The file is
optional, so an `idml` object without it returns a zero-row tibble.

## Usage

``` r
idml_get_metadata(idml, error_call = caller_env())
```

## Arguments

- idml:

  An [idml](https://elipousson.github.io/idmlr/reference/idml.md) object
  created with
  [`read_idml()`](https://elipousson.github.io/idmlr/reference/read_idml.md).

- error_call:

  The execution environment of a currently running function, e.g.
  `caller_env()`. The function will be mentioned in error messages as
  the source of the error. See the `call` argument of
  [`abort()`](https://rlang.r-lib.org/reference/abort.html) for more
  information.

## Value

A tibble with columns `property` (name with its XMP namespace prefix,
e.g. `"xmp:CreatorTool"`), `value` (a string), and `index` (the position
within a list property, `NA` for single values).

## Details

Only simple properties are returned: values that are text, or lists of
text values (e.g. `dc:creator`, `dc:title`), which get one row per list
item. Structured properties (such as the embedded thumbnail in
`xmp:PageInfo`, or the `xmpMM:History` log) are skipped. Use
`idml_get_xml(idml, "META-INF/metadata.xml")` for the full XMP packet.

## Examples

``` r
path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
idml <- read_idml(path)

idml_get_metadata(idml)
#> # A tibble: 11 × 3
#>    property                 value                                        index
#>    <chr>                    <chr>                                        <int>
#>  1 dc:format                application/x-indesign                          NA
#>  2 xmp:CreateDate           2023-10-02T18:27:30-04:00                       NA
#>  3 xmp:MetadataDate         2023-10-15T18:09:54-04:00                       NA
#>  4 xmp:ModifyDate           2023-10-15T18:09:54-04:00                       NA
#>  5 xmp:CreatorTool          Adobe InDesign 18.5 (Macintosh)                 NA
#>  6 xmpMM:InstanceID         xmp.iid:a4c15c2e-c3a7-46b6-9fef-10c530843c61    NA
#>  7 xmpMM:DocumentID         xmp.did:ab868297-4187-4143-867f-e09a58479e02    NA
#>  8 xmpMM:OriginalDocumentID xmp.did:ab868297-4187-4143-867f-e09a58479e02    NA
#>  9 xmpMM:RenditionClass     default                                         NA
#> 10 idPriv:DocChangeCount    20                                              NA
#> 11 idPriv:keyStampMp        AAAAAA==                                        NA
```
