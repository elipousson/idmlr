idml_mimetype <- "application/vnd.adobe.indesign-idml-package"

#' The `idml` class
#'
#' An `idml` object represents an unzipped IDML package. It is modelled on the
#' way the officer package represents Word documents: the parts of the package
#' are parsed once and held in memory as `xml_document` objects.
#'
#' @section Properties:
#' - `file`: File name of the source IDML file (a string).
#' - `path`: Directory the IDML file was extracted to (a string).
#' - `contents`: A named list of parts. Top-level XML files (e.g.
#'   "designmap.xml") are `xml_document` objects, the "mimetype" part is a
#'   string, and directories (e.g. "Resources", "Spreads", "Stories") are named
#'   lists of `xml_document` objects.
#'
#' Properties are accessed with `@`, e.g. `idml@contents`. The class validator
#' checks that `contents` has a "mimetype" part with the value
#' `"application/vnd.adobe.indesign-idml-package"`.
#'
#' @param file File name for input IDML file.
#' @param path Path to location of unzipped IDML file. This is the directory
#'   where the XML files are located.
#' @param contents A named list of `xml_document` objects.
#' @inheritParams rlang::args_error_context
#' @name idml
#' @aliases idml-class
NULL

#' @rdname idml
#' @export
idml <- S7::new_class(
  "idml",
  package = "idmlr",
  properties = list(
    file = S7::class_character,
    path = S7::class_character,
    contents = S7::class_list
  ),
  constructor = function(file = character(),
                         path = character(),
                         contents = list()) {
    S7::new_object(S7::S7_object(), file = file, path = path, contents = contents)
  },
  validator = function(self) {
    msgs <- character()

    if (length(self@file) != 1) {
      msgs <- c(msgs, "@file must be a string")
    }

    if (length(self@path) != 1) {
      msgs <- c(msgs, "@path must be a string")
    }

    mimetype <- self@contents[["mimetype"]]

    if (!is_string(mimetype)) {
      msgs <- c(msgs, "@contents must have a \"mimetype\" part that is a string")
    } else if (mimetype != idml_mimetype) {
      msgs <- c(
        msgs,
        sprintf("the \"mimetype\" part must be \"%s\"", idml_mimetype)
      )
    }

    msgs
  }
)

#' @rdname idml
#' @name new_idml
#' @export
new_idml <- function(file,
                     path,
                     contents,
                     error_call = caller_env()) {
  try_fetch(
    idml(file = file, path = path, contents = contents),
    error = function(cnd) {
      cli_abort(
        "Can't create an {.cls idml} object.",
        parent = cnd,
        call = error_call
      )
    }
  )
}

#' @rdname idml
#' @name validate_idml
#' @param idml An `idml` class object.
#' @param arg An argument name for `idml` used in error messages.
#' @export
validate_idml <- function(idml,
                          arg = caller_arg(idml),
                          error_call = caller_env()) {
  if (is_string(idml) && file.exists(idml)) {
    cli_abort(
      c(
        "{.arg {arg}} must be an {.cls idml} object, not a file path.",
        "i" = "Use {.fn read_idml} to create an {.cls idml} object from a file."
      ),
      call = error_call
    )
  }

  if (!inherits(idml, "idmlr::idml")) {
    cli_abort(
      "{.arg {arg}} must be an {.cls idml} object, not {.obj_type_friendly {idml}}.",
      call = error_call
    )
  }

  try_fetch(
    S7::validate(idml),
    error = function(cnd) {
      cli_abort(
        "{.arg {arg}} is not a valid {.cls idml} object.",
        parent = cnd,
        call = error_call
      )
    }
  )

  invisible(idml)
}

S7::method(print, idml) <- function(x, ...) {
  contents <- x@contents
  n_parts <- function(nm) length(contents[[nm]])

  cli::cat_line(cli::format_inline("{.cls idml}: {.file {x@file}}"))
  cli::cat_line(cli::format_inline("Extracted to: {.path {x@path}}"))
  cli::cat_line(cli::format_inline(
    "Spreads: {n_parts('Spreads')}, master spreads: {n_parts('MasterSpreads')}, stories: {n_parts('Stories')}"
  ))

  invisible(x)
}
