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
#' - `entries`: Paths of all files in the source archive, relative to the
#'   package root and in the original archive order (directory entries are
#'   dropped). This includes files that are not held in `contents` (for
#'   example embedded images or fonts); those stay in `path`. `write_idml()`
#'   will use `entries` to rebuild the archive with "mimetype" first. Empty if
#'   the object was not created from a file.
#'
#' Properties are accessed with `@`, e.g. `idml@contents`. The class validator
#' checks that `contents` has a "mimetype" part with the value
#' `"application/vnd.adobe.indesign-idml-package"`, and that "mimetype" is the
#' first of the `entries` (when there are any). If "META-INF/container.xml" is
#' present, it must have a `rootfile` with `full-path="designmap.xml"` and
#' `contents` must have that "designmap.xml" part.
#'
#' @param file File name for input IDML file.
#' @param path Path to location of unzipped IDML file. This is the directory
#'   where the XML files are located.
#' @param contents A named list of `xml_document` objects.
#' @param entries A character vector of archive entry paths.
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
    contents = S7::class_list,
    entries = S7::class_character
  ),
  constructor = function(file = character(),
                         path = character(),
                         contents = list(),
                         entries = character()) {
    S7::new_object(
      S7::S7_object(),
      file = file,
      path = path,
      contents = contents,
      entries = entries
    )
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

    if (length(self@entries) > 0 && !identical(self@entries[[1]], "mimetype")) {
      msgs <- c(msgs, "\"mimetype\" must be the first of @entries")
    }

    msgs <- c(msgs, validate_container(self@contents))

    msgs
  }
)

#' Check META-INF/container.xml, when present, points to designmap.xml
#' @returns A character vector of problems (empty if none).
#' @noRd
validate_container <- function(contents) {
  container <- contents[["META-INF"]][["container.xml"]]

  if (is.null(container)) {
    return(character())
  }

  if (!inherits(container, "xml_document")) {
    return("META-INF/container.xml must be an xml_document")
  }

  rootfiles <- xml2::xml_find_all(
    container,
    "//*[local-name() = 'rootfile']"
  )
  paths <- xml2::xml_attr(rootfiles, "full-path")

  if (length(paths) == 0) {
    return("META-INF/container.xml must have a rootfile")
  }

  if (!"designmap.xml" %in% paths) {
    return("META-INF/container.xml must have a rootfile with full-path \"designmap.xml\"")
  }

  if (is.null(contents[["designmap.xml"]])) {
    return("@contents must have a \"designmap.xml\" part")
  }

  character()
}

#' @rdname idml
#' @name new_idml
#' @export
new_idml <- function(file,
                     path,
                     contents,
                     entries = character(),
                     error_call = caller_env()) {
  try_fetch(
    idml(file = file, path = path, contents = contents, entries = entries),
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
