# Get raw XML parts from an `idml` object

`idml_get_xml()` returns the parsed XML for one part of an IDML package.
Use it when you need the underlying `xml_document` objects, e.g. to
query them with xml2. Tidy data frame summaries are available through
the other `idml_get_*()` functions.

## Usage

``` r
idml_get_xml(idml, part = NULL, error_call = caller_env())
```

## Arguments

- idml:

  An [idml](https://elipousson.github.io/idmlr/reference/idml.md) object
  created with
  [`read_idml()`](https://elipousson.github.io/idmlr/reference/read_idml.md).

- part:

  Name of a part in the IDML package, using `/` to separate directories:
  a file such as `"designmap.xml"` or `"Resources/Styles.xml"` returns
  one `xml_document`; a directory such as `"Stories"` returns a named
  list of `xml_document` objects. Required: if `NULL` (default), an
  error lists the names of all available parts.

- error_call:

  The execution environment of a currently running function, e.g.
  `caller_env()`. The function will be mentioned in error messages as
  the source of the error. See the `call` argument of
  [`abort()`](https://rlang.r-lib.org/reference/abort.html) for more
  information.

## Value

An `xml_document` or a named list of `xml_document` objects. The
`"mimetype"` part is returned as a string.

## Examples

``` r
path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
idml <- read_idml(path)

idml_get_xml(idml, "Resources/Styles.xml")
#> {xml_document}
#> <Styles DOMVersion="18.5" xmlns:idPkg="http://ns.adobe.com/AdobeInDesign/idml/1.0/packaging">
#> [1] <RootCharacterStyleGroup Self="u7f">\n  <CharacterStyle Self="CharacterSt ...
#> [2] <RootParagraphStyleGroup Self="u7e">\n  <ParagraphStyle Self="ParagraphSt ...
#> [3] <TOCStyle Self="TOCStyle/$ID/DefaultTOCStyleName" TitleStyle="ParagraphSt ...
#> [4] <RootCellStyleGroup Self="u8e">\n  <CellStyle Self="CellStyle/$ID/[None]" ...
#> [5] <RootTableStyleGroup Self="u90">\n  <TableStyle Self="TableStyle/$ID/[No  ...
#> [6] <RootObjectStyleGroup Self="u99">\n  <ObjectStyle Self="ObjectStyle/$ID/[ ...
#> [7] <TrapPreset Self="TrapPreset/$ID/k[No Trap Preset]" Name="$ID/k[No Trap P ...
#> [8] <TrapPreset Self="TrapPreset/$ID/kDefaultTrapStyleName" Name="$ID/kDefaul ...
names(idml_get_xml(idml, "Stories"))
#> [1] "Story_u2d5.xml"
```
