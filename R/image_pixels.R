#' Give images without a resolution their size at `dpi`, in place
#'
#' pandoc uses 72 pixels per inch for files that do not have a resolution, so their
#' frame has one point for each pixel.
#' @param doc The story of the content, after its links are full paths.
#' @noRd
apply_image_dpi <- function(doc, dpi) {
  if (is.null(dpi)) {
    return(invisible(doc))
  }

  for (frame in xml2::xml_find_all(doc, "//Rectangle[@Self = 'uec']")) {
    path <- link_uri_to_path(xml2::xml_attr(xml2::xml_find_first(frame, "./*/Link"), "LinkResourceURI"))
    pixels <- if (!is.na(path) && file.exists(path)) image_pixels(path)
    size <- path_size(frame)
    transform <- item_transform(frame)
    # Images with a size in the Markdown file are scaled
    if (is.null(pixels) || is.null(size) || any(abs(transform[1:4] - c(1, 0, 0, 1)) > 1e-9) ||
      any(abs(size - pixels) > 0.5)) {
      next
    }
    transform[c(1, 4)] <- 72 / dpi
    xml2::xml_set_attr(frame, "ItemTransform", format_numbers(transform))
  }
  invisible(doc)
}

#' The width and height of a PNG or JPEG file in pixels, or `NULL`
#' @noRd
image_pixels <- function(path) {
  bytes <- readBin(path, "raw", n = min(file.size(path), 2^20))
  number <- function(at, n) sum(as.integer(bytes[at + seq_len(n) - 1]) * 256^((n - 1):0))

  if (length(bytes) >= 24 && identical(bytes[1:4], as.raw(c(0x89, 0x50, 0x4e, 0x47)))) {
    return(c(width = number(17, 4), height = number(21, 4)))
  }
  if (length(bytes) < 4 || !identical(bytes[1:2], as.raw(c(0xff, 0xd8)))) {
    return(NULL)
  }

  # The segments of a JPEG file, up to the one with the size
  at <- 3
  while (at + 8 <= length(bytes) && bytes[[at]] == as.raw(0xff)) {
    marker <- as.integer(bytes[[at + 1]])
    if (marker == 0xff) {
      at <- at + 1
    } else if (marker %in% setdiff(0xc0:0xcf, c(0xc4, 0xc8, 0xcc))) {
      return(c(width = number(at + 7, 2), height = number(at + 5, 2)))
    } else {
      at <- at + 2 + number(at + 2, 2)
    }
  }
  NULL
}
