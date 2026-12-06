#' Get raw XML parts from an `idml` object
#'
#' [idml_get_xml()] returns the parsed XML for one part of an IDML package. Use
#' it when you need the underlying `xml_document` objects, e.g. to query them
#' with xml2. Tidy data frame summaries are available through the other
#' `idml_get_*()` functions.
#'
#' @param idml An [idml][idml] object created with [read_idml()].
#' @param part Name of a part in the IDML package, using `/` to separate
#'   directories: a file such as `"designmap.xml"` or `"Resources/Styles.xml"`
#'   returns one `xml_document`; a directory such as `"Stories"` returns a named
#'   list of `xml_document` objects. Required: if `NULL` (default), an error
#'   lists the names of all available parts.
#' @inheritParams rlang::args_error_context
#' @returns An `xml_document` or a named list of `xml_document` objects. The
#'   `"mimetype"` part is returned as a string.
#' @examples
#' path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
#' idml <- read_idml(path)
#'
#' idml_get_xml(idml, "Resources/Styles.xml")
#' names(idml_get_xml(idml, "Stories"))
#' @export
idml_get_xml <- function(idml, part = NULL, error_call = caller_env()) {
  validate_idml(idml, error_call = error_call)

  if (!is_string(part)) {
    cli_abort(
      c(
        "{.arg part} must be a string, not {.obj_type_friendly {part}}.",
        "i" = "Available parts: {.val {idml_part_names(idml)}}."
      ),
      call = error_call
    )
  }

  steps <- strsplit(part, "/", fixed = TRUE)[[1]]
  result <- idml@contents

  for (step in steps) {
    if (!is.list(result) || !has_name(result, step)) {
      cli_abort(
        c(
          "Can't find {.val {part}} in {.arg idml}.",
          "i" = "Available parts: {.val {idml_part_names(idml)}}."
        ),
        call = error_call
      )
    }

    result <- result[[step]]
  }

  result
}

#' Names of the parts in an idml object, with directories expanded.
#' @noRd
idml_part_names <- function(idml) {
  contents <- idml@contents

  unlist(
    Map(
      function(nm, value) {
        if (is.list(value) && !inherits(value, "xml_document")) {
          paste0(nm, "/", names(value))
        } else {
          nm
        }
      },
      names(contents),
      contents
    ),
    use.names = FALSE
  )
}
