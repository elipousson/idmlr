# Get placed file links from an `idml` object

`idml_get_links()` returns one row per link to a placed file (images,
PDFs, and other graphics) in spreads, parent pages, and stories. IDML
files normally store links by file path rather than embedding the files,
so this is a way to check what a document needs when it is opened
elsewhere.

## Usage

``` r
idml_get_links(idml, error_call = caller_env())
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

A tibble with columns:

- `self`: Link identifier.

- `source`: `"spread"`, `"parent"` (parent page), or `"story"`, and
  `file`: the part it was found in (e.g. `"Spread_u1.xml"`).

- `graphic`, `graphic_type`: Identifier and element type of the placed
  graphic (e.g. `"Image"`, `"PDF"`, `"EPS"`).

- `page_item`: Identifier of the page item (frame) that holds the
  graphic; join to `self` in
  [`idml_get_page_items()`](https://elipousson.github.io/idmlr/reference/idml_get_page_items.md).

- `uri`: The linked file location (`file:` URI, percent-decoded) and
  `file_name`: its last path component.

- `format`: The file format (e.g. `"JPEG"`).

- `stored_state`: Link state stored in the file (e.g. `"Normal"`).

- `resource_modified`, `object_modified`: Whether the file or the placed
  object was changed since placing.

- `can_embed`, `can_package`: Whether InDesign can embed the file or
  collect it when packaging.

- `import_time`, `import_modification_time`: When the file was placed
  and when it was last modified, as strings (`NA` if missing).

## Details

The `uri` column holds the path of the linked file as recorded in the
document, which usually includes local folder names of the person who
made it. Take care before sharing the results.

## Examples

``` r
path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
idml <- read_idml(path)

idml_get_links(idml)
#> # A tibble: 0 × 16
#> # ℹ 16 variables: self <chr>, source <chr>, file <chr>, graphic <chr>,
#> #   graphic_type <chr>, page_item <chr>, uri <chr>, file_name <chr>,
#> #   format <chr>, stored_state <chr>, resource_modified <lgl>,
#> #   object_modified <lgl>, can_embed <lgl>, can_package <lgl>,
#> #   import_time <chr>, import_modification_time <chr>
```
