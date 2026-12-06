#' @noRd
has_xml_ext <- function(string, ignore.case = TRUE) {
  if (!is_string(string)) {
    return(FALSE)
  }

  grepl("\\.xml$(?!\\.)", string, ignore.case = ignore.case, perl = TRUE)
}

#' Read an InDesign Markup Language (IDML) file to a `idml` object
#'
#' [read_idml()] takes a file path for an `idml` file and returns an `idml`
#' object: a list containing a file name, the directory the file was extracted
#' to, and the contents of the file as a list of `xml_document` objects and
#' character vectors (for the MIMETYPE file only). Files that are not XML
#' (such as embedded images) are not read, but remain in the extraction
#' directory and are listed in the `entries` property.
#'
#' @param file Path or URL to a file ending in a `.idml` file extension.
#' @param exdir Directory to extract files to when using [utils::unzip()].
#'   Default: a new temporary directory created for each call. Only files
#'   extracted from `file` are read, so `exdir` may already contain other files.
#' @param ... Additional parameters passed to [xml2::read_xml()]
#' @inheritParams rlang::args_error_context
#' @section Options:
#' When `file` is a URL, the download timeout in seconds is taken from
#' `getOption("idmlr.timeout")` (default: 60).
#'
#' @returns A `idml` class object.
#' @seealso
#'  [xml2::read_xml()]
#' @rdname read_idml
#' @export
#' @importFrom utils unzip download.file
#' @importFrom cli cli_abort
read_idml <- function(file,
                      ...,
                      exdir = tempfile("idml_"),
                      error_call = caller_env()) {
  check_string(exdir, call = error_call)

  if (is_string(file) && is_url(file)) {
    file <- download_idml(file, error_call = error_call)
  }

  if (!is_string(file) || !file.exists(file)) {
    cli::cli_abort(
      "{.arg file} must be an existing file or valid URL.",
      call = error_call
    )
  }

  if (is_indd_file(file)) {
    cli::cli_abort(
      c(
        "{.file {basename(file)}} is a native InDesign document, not IDML.",
        "i" = "In InDesign, use {.emph File > Save a Copy} and choose
               {.val InDesign CS4 or later (IDML)} to export an IDML file."
      ),
      call = error_call
    )
  }

  if (!is_zip_file(file)) {
    cli::cli_abort(
      c(
        "{.file {basename(file)}} is not a zipped IDML package.",
        "i" = "Single-file formats ({.val .idms}, {.val .icml}) are not
               supported yet."
      ),
      call = error_call
    )
  }

  dir.create(exdir, recursive = TRUE, showWarnings = FALSE)

  entries <- zip_entries(file, error_call = error_call)

  extracted <- try_fetch(
    utils::unzip(
      zipfile = file,
      exdir = exdir
    ),
    warning = function(cnd) {
      cli_abort(
        "Can't extract {.file {file}}.",
        parent = cnd,
        call = error_call
      )
    }
  )

  exdir <- normalizePath(exdir, winslash = "/", mustWork = TRUE)
  extracted <- normalizePath(extracted, winslash = "/", mustWork = TRUE)
  rel_paths <- substring(extracted, nchar(exdir) + 2L)

  contents <- read_idml_parts(extracted, rel_paths, ...)

  new_idml(
    file = basename(file),
    path = exdir,
    contents = contents,
    entries = entries,
    error_call = error_call
  )
}

#' Download an IDML file to a temporary directory
#' @noRd
download_idml <- function(url, error_call = caller_env()) {
  timeout <- getOption("idmlr.timeout", 60)
  check_number_decimal(timeout, min = 0, call = error_call)

  destfile <- file.path(tempfile("idml_download_"), basename(url))
  dir.create(dirname(destfile), recursive = TRUE)

  old_timeout <- getOption("timeout")
  options(timeout = timeout)
  on.exit(options(timeout = old_timeout), add = TRUE)

  try_fetch(
    {
      status <- utils::download.file(url, destfile = destfile, quiet = TRUE)
      if (!identical(status, 0L)) {
        cli_abort("Download failed with status {status}.")
      }
    },
    error = function(cnd) {
      cli_abort(
        "Can't download {.url {url}}.",
        parent = cnd,
        call = error_call
      )
    },
    warning = function(cnd) {
      cli_abort(
        "Can't download {.url {url}}.",
        parent = cnd,
        call = error_call
      )
    }
  )

  destfile
}

#' File entries of a zip archive in archive order
#'
#' Directory entries are dropped.
#' @noRd
zip_entries <- function(file, error_call = caller_env()) {
  listing <- try_fetch(
    utils::unzip(file, list = TRUE),
    error = function(cnd) {
      cli_abort("Can't read {.file {basename(file)}}.", parent = cnd, call = error_call)
    }
  )

  entries <- listing$Name
  entries[!endsWith(entries, "/")]
}

#' Read the extracted parts of an IDML package
#'
#' Top-level XML files and the mimetype file are returned directly. Files in
#' sub-directories (e.g. "Resources/Styles.xml") are returned as a named list
#' for each sub-directory. Non-XML files are skipped.
#'
#' @param files Absolute paths of extracted files.
#' @param rel_paths Paths of `files` relative to the extraction directory.
#' @noRd
#' @importFrom xml2 read_xml
read_idml_parts <- function(files, rel_paths, ...) {
  parts <- strsplit(rel_paths, "/", fixed = TRUE)
  contents <- list()

  for (i in seq_along(files)) {
    part <- parts[[i]]
    file_name <- part[[length(part)]]

    if (identical(rel_paths[[i]], "mimetype")) {
      value <- suppressWarnings(readLines(files[[i]]))
    } else if (has_xml_ext(file_name)) {
      value <- xml2::read_xml(files[[i]], ...)
    } else {
      next
    }

    if (length(part) == 1) {
      contents[[file_name]] <- value
    } else {
      # Only one level of sub-directory is part of the IDML package structure
      dir_name <- part[[1]]
      contents[[dir_name]][[file_name]] <- value
    }
  }

  contents
}
