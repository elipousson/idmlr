# Get text variables from an `idml` object

`idml_get_text_variables()` returns one row per text variable defined in
`designmap.xml`, in the order listed there. Text variables are
placeholders in text that InDesign fills in: running headers (the text
of the first or last paragraph with a given style on a page), page and
chapter numbers, dates, the file name, or custom text. Built-in variable
types are always present in a document.

## Usage

``` r
idml_get_text_variables(idml, error_call = caller_env())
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

A tibble with columns `self`, `order`, `name`, `variable_type` (e.g.
`"CustomTextType"`, `"MatchParagraphStyleType"`, `"FileNameType"`),
`text_before`, `text_after`, `format`, `scope`,
`applied_paragraph_style` and `applied_character_style` (the `self` of
the style), `search_strategy`, `change_case`, `delete_end_punctuation`,
`include_path`, `include_extension`, `contents` (the text of a custom
text variable), and `n_instances` (the number of times the variable is
used in stories).

## Details

The settings that apply depend on `variable_type`, so columns that don't
apply to a variable are `NA`. For example, `applied_paragraph_style` is
only set for `"MatchParagraphStyleType"` (running header) variables. The
text of each use of a variable is stored in the story, as its current
result (see
[`idml_get_paragraphs()`](https://elipousson.github.io/idmlr/reference/idml_get_paragraphs.md)).

## Examples

``` r
path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
idml <- read_idml(path)

idml_get_text_variables(idml)
#> # A tibble: 10 × 17
#>    self            order name  variable_type text_before text_after format scope
#>    <chr>           <int> <chr> <chr>         <chr>       <chr>      <chr>  <chr>
#>  1 dTextVariablen…     1 <?AI… XrefChapterN… NA          NA         NA     NA   
#>  2 dTextVariablen…     2 <?AI… XrefPageNumb… NA          NA         NA     NA   
#>  3 dTextVariablen…     3 Chap… ChapterNumbe… ""          ""         Curre… NA   
#>  4 dTextVariablen…     4 Crea… CreationDate… ""          ""         MM/dd… NA   
#>  5 dTextVariablen…     5 File… FileNameType  ""          ""         NA     NA   
#>  6 dTextVariablen…     6 Imag… LiveCaptionT… ""          ""         NA     NA   
#>  7 dTextVariablen…     7 Last… LastPageNumb… ""          ""         Curre… Sect…
#>  8 dTextVariablen…     8 Modi… Modification… ""          ""         MMMM … NA   
#>  9 dTextVariablen…     9 Outp… OutputDateTy… ""          ""         MM/dd… NA   
#> 10 dTextVariablen…    10 Runn… MatchParagra… ""          ""         NA     NA   
#> # ℹ 9 more variables: applied_paragraph_style <chr>,
#> #   applied_character_style <chr>, search_strategy <chr>, change_case <chr>,
#> #   delete_end_punctuation <lgl>, include_path <lgl>, include_extension <lgl>,
#> #   contents <chr>, n_instances <int>
```
