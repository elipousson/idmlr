#' Write an `idml` object to an IDML file
#'
#' [write_idml()] saves an `idml` object as a zipped IDML package that can be
#' opened in InDesign. The archive is built as the IDML specification requires:
#' the `mimetype` file comes first and is stored without compression.
#'
#' XML parts are written from the (possibly modified) documents in
#' `idml@contents`. Files that [read_idml()] did not read, such as embedded
#' images, are copied from the directory in `idml@path`, which must therefore
#' still exist. Files are written in the order of `idml@entries`, followed by
#' any parts that were added to `idml@contents`.
#'
#' An XML part that is listed in `idml@entries` but has been removed from
#' `idml@contents` is left out of the archive.
#'
#' A file read and written without changes has the same parts with the same
#' XML content, but the bytes are not guaranteed to match the original.
#'
#' @inheritParams validate_idml
#' @param file Path of the IDML file to write.
#' @param overwrite Whether to replace `file` if it already exists.
#' @returns `file`, invisibly.
#' @examples
#' path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
#' idml <- read_idml(path)
#'
#' out <- tempfile(fileext = ".idml")
#' write_idml(idml, out)
#' @export
write_idml <- function(idml,
                       file,
                       overwrite = FALSE,
                       error_call = caller_env()) {
  validate_idml(idml, error_call = error_call)
  check_string(file, call = error_call)
  check_bool(overwrite, call = error_call)

  if (file.exists(file) && !overwrite) {
    cli_abort(
      c(
        "{.file {file}} already exists.",
        "i" = "Use {.code overwrite = TRUE} to replace it."
      ),
      call = error_call
    )
  }

  parts <- flatten_parts(idml@contents)
  entries <- archive_entries(idml, names(parts))

  staging <- tempfile("idml_write_")
  dir.create(staging)
  on.exit(unlink(staging, recursive = TRUE), add = TRUE)

  for (entry in entries) {
    target <- file.path(staging, entry)
    dir.create(dirname(target), recursive = TRUE, showWarnings = FALSE)

    if (entry %in% names(parts)) {
      write_part(parts[[entry]], target)
    } else {
      source <- file.path(idml@path, entry)
      if (!file.exists(source)) {
        cli_abort(
          c(
            "Can't find {.file {entry}} to add to the archive.",
            "i" = "It is not in {.code idml@contents} and not in
                   {.path {idml@path}}."
          ),
          call = error_call
        )
      }
      file.copy(source, target)
    }
  }

  write_archive(entries, staging, file, error_call = error_call)

  invisible(file)
}

#' Parts as a flat list named by their path in the package
#' @noRd
flatten_parts <- function(contents) {
  parts <- list()

  for (name in names(contents)) {
    part <- contents[[name]]
    if (is.list(part) && !inherits(part, "xml_document")) {
      for (child in names(part)) {
        parts[[paste(name, child, sep = "/")]] <- part[[child]]
      }
    } else {
      parts[[name]] <- part
    }
  }

  parts
}

#' Paths to put in the archive, in order, with mimetype first
#'
#' XML entries that were read but are no longer in `contents` were removed on
#' purpose, so they are dropped. Other entries are copied from `path`.
#' @noRd
archive_entries <- function(idml, part_names) {
  known <- idml@entries
  removed <- known[has_xml_ext_vec(known) & !(known %in% part_names)]
  entries <- unique(c(setdiff(known, removed), part_names))

  c("mimetype", setdiff(entries, "mimetype"))
}

has_xml_ext_vec <- function(x) {
  grepl("\\.xml$", x, ignore.case = TRUE)
}

#' Write one part to a file
#' @noRd
write_part <- function(part, target) {
  if (inherits(part, "xml_document")) {
    # No "format" option: it would add whitespace inside text elements such as
    # an empty <Content/>, changing the text of the story
    xml2::write_xml(part, target, options = character())
  } else {
    # The mimetype file has no trailing newline
    con <- file(target, "wb")
    on.exit(close(con))
    writeChar(paste(part, collapse = "\n"), con, eos = NULL, useBytes = TRUE)
  }
}

#' Zip the staged files, storing the first entry (mimetype) uncompressed
#' @noRd
write_archive <- function(entries, staging, file, error_call) {
  file <- normalizePath(file, winslash = "/", mustWork = FALSE)
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  tmp <- tempfile(fileext = ".zip")
  on.exit(unlink(tmp), add = TRUE)

  try_fetch(
    {
      zip::zip(
        tmp, entries[[1]],
        root = staging, mode = "mirror", compression_level = 0,
        include_directories = FALSE
      )
      if (length(entries) > 1) {
        zip::zip_append(
          tmp, entries[-1],
          root = staging, mode = "mirror",
          include_directories = FALSE
        )
      }
    },
    error = function(cnd) {
      cli_abort("Can't write {.file {file}}.", parent = cnd, call = error_call)
    }
  )

  file.copy(tmp, file, overwrite = TRUE)
}
