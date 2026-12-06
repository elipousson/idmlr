#' Does x match the pattern of a URL?
#'
#' Vectorised over `x`; non-character input returns `FALSE`.
#' @noRd
is_url <- function(x) {
  if (!is.character(x)) {
    return(rep_len(FALSE, length(x)))
  }

  grepl("^https?://[^[:space:]]+$", x, ignore.case = TRUE)
}

#' Is a file a zip archive (starts with the local file header signature)?
#' @noRd
is_zip_file <- function(file) {
  header <- readBin(file, what = "raw", n = 4L)
  identical(header, as.raw(c(0x50, 0x4b, 0x03, 0x04)))
}

#' Is a file a native InDesign (INDD) document?
#'
#' Checks the extension or the 16-byte master page GUID at the start of the file.
#' @noRd
is_indd_file <- function(file) {
  if (grepl("\\.indd$", file, ignore.case = TRUE)) {
    return(TRUE)
  }

  header <- readBin(file, what = "raw", n = 16L)
  identical(
    header,
    as.raw(c(
      0x06, 0x06, 0xed, 0xf5, 0xd8, 0x1d, 0x46, 0xe5,
      0xbd, 0x31, 0xef, 0xe7, 0xfe, 0x74, 0xb7, 0x1d
    ))
  )
}

#' Convert XML nodes with simple attributes to a tibble
#'
#' Attribute names are converted to snake_case. Columns of logical or numeric
#' strings are converted, except for `keep` columns (identifiers and names that
#' could look like numbers). `front` is a named list of columns to put first.
#' @noRd
nodes_to_tibble <- function(nodes, front = list(), keep = character()) {
  rows <- lapply(nodes, function(node) {
    attrs <- as.list(xml2::xml_attrs(node))
    names(attrs) <- snake_case(names(attrs))
    attrs
  })

  attr_names <- unique(unlist(lapply(rows, names)))
  attr_names <- setdiff(attr_names, names(front))

  columns <- lapply(attr_names, function(nm) {
    values <- unlist(
      lapply(rows, function(row) row[[nm]] %||% NA_character_),
      use.names = FALSE
    )

    if (nm %in% keep) values else convert_style_column(values)
  })
  names(columns) <- attr_names

  tibble::new_tibble(c(front, columns), nrow = length(nodes))
}
