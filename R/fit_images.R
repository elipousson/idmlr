#' Size the images of content for the text frames of a story, in place
#'
#' The pandoc writer of this package puts a width in percent in a script label
#' (`idmlr-width`), because the ICML does not say how wide the text is.
#' @param doc The story of the content.
#' @param size The size of the text area from `story_text_size()`, or `NULL`.
#' @param fit Whether to shrink images that are larger than the text area.
#' @noRd
fit_content_images <- function(doc, size, fit) {
  graphics <- c("Image", "PDF", "EPS", "SVG", "WMF", "PICT", "ImportedPage")
  frames <- xml2::xml_find_all(doc, sprintf("//Rectangle[%s]", paste(graphics, collapse = " or ")))
  unsized <- 0

  for (frame in frames) {
    label <- xml2::xml_find_first(frame, "./Properties/Label/KeyValuePair[@Key = 'idmlr-width']")
    percent <- NA_real_
    if (!inherits(label, "xml_missing")) {
      percent <- as.numeric(sub("%$", "", xml2::xml_attr(label, "Value")))
      parent <- xml2::xml_parent(label)
      xml2::xml_remove(label)
      if (length(xml2::xml_children(parent)) == 0) {
        xml2::xml_remove(parent)
      }
    }
    if (is.null(size)) {
      unsized <- unsized + !is.na(percent)
      next
    }

    # Only frames that are scaled, not rotated or sheared
    transform <- item_transform(frame)
    path <- path_size(frame)
    if (is.null(path) || transform[[2]] != 0 || transform[[3]] != 0) {
      next
    }
    width <- path[["width"]] * abs(transform[[1]])
    height <- path[["height"]] * abs(transform[[4]])
    if (width <= 0 || height <= 0) {
      next
    }

    scale <- if (is.na(percent)) 1 else size[["width"]] * percent / 100 / width
    if (fit) {
      scale <- min(scale, size[["width"]] / width, size[["height"]] / height)
    }
    if (abs(scale - 1) > 1e-6) {
      transform[c(1, 4)] <- transform[c(1, 4)] * scale
      xml2::xml_set_attr(
        frame, "ItemTransform",
        format_numbers(transform)
      )
    }
    if (xml2::xml_attr(frame, "Self") %in% "uec") {
      apply_frame_scale(frame)
    }
  }

  if (unsized > 0) {
    cli_warn(c(
      "Can't set the width of {unsized} image{?s} in percent, because the story has no text frame.",
      "i" = "Add one with {.fn idml_add_text_frame} first."
    ))
  }
  invisible(doc)
}

#' Change a scaled image frame of pandoc to a frame of that size, in place
#'
#' A scaled frame also scales its stroke, so the stroke of an object style would be
#' different for each image. The scale of the image in the frame changes instead.
#' @noRd
apply_frame_scale <- function(frame) {
  transform <- item_transform(frame)
  scale <- transform[c(1, 4)]
  if (any(scale <= 0) || all(abs(scale - 1) < 1e-9)) {
    return(invisible(frame))
  }

  for (point in xml2::xml_find_all(frame, "./Properties/PathGeometry//PathPointType")) {
    for (attr in c("Anchor", "LeftDirection", "RightDirection")) {
      value <- xml2::xml_attr(point, attr)
      if (!is.na(value)) {
        xy <- as.numeric(strsplit(value, " ", fixed = TRUE)[[1]])
        xml2::xml_set_attr(point, attr, format_numbers(xy * scale))
      }
    }
  }
  for (graphic in xml2::xml_find_all(frame, "./*[@ItemTransform]")) {
    xml2::xml_set_attr(graphic, "ItemTransform", format_numbers(item_transform(graphic) * scale))
  }

  # pandoc puts the lower left corner of the frame at the position in the text
  size <- path_size(frame)
  xml2::xml_set_attr(
    frame, "ItemTransform",
    format_numbers(c(1, 0, 0, 1, size[["width"]] / 2, -size[["height"]] / 2))
  )
  invisible(frame)
}

#' @noRd
format_numbers <- function(x) {
  paste(
    vapply(x, format, character(1), digits = 12, scientific = FALSE, drop0trailing = TRUE),
    collapse = " "
  )
}

#' The size of the text area of a story, in points
#'
#' Text can flow to a taller frame, but an image has to fit the narrowest column.
#' @returns A vector with `width` and `height`, or `NULL` without text frames.
#' @noRd
story_text_size <- function(idml, story) {
  xpath <- sprintf("//TextFrame[@ParentStory = %s]", xpath_literal(story))
  frames <- unlist(lapply(flatten_parts(idml@contents), function(part) {
    if (inherits(part, "xml_document")) as.list(xml2::xml_find_all(part, xpath))
  }), recursive = FALSE)

  sizes <- lapply(frames, function(frame) {
    path <- path_size(frame)
    if (is.null(path)) {
      return(NULL)
    }
    transform <- item_transform(frame)
    options <- text_frame_options(idml, frame)

    width <- path[["width"]] * sqrt(transform[[1]]^2 + transform[[2]]^2) -
      options$inset[[2]] - options$inset[[4]]
    height <- path[["height"]] * sqrt(transform[[3]]^2 + transform[[4]]^2) -
      options$inset[[1]] - options$inset[[3]]
    column <- (width - (options$columns - 1) * options$gutter) / options$columns
    if (options$fixed) {
      column <- min(width, options$fixed_width)
    }
    c(width = column, height = height)
  })

  sizes <- Filter(function(size) !is.null(size) && all(is.finite(size)) && all(size > 0), sizes)
  if (length(sizes) == 0) {
    return(NULL)
  }
  c(
    width = min(vapply(sizes, `[[`, numeric(1), "width")),
    height = max(vapply(sizes, `[[`, numeric(1), "height"))
  )
}

#' Columns and insets of a text frame, from the frame or its object styles
#' @noRd
text_frame_options <- function(idml, frame) {
  nodes <- list(xml2::xml_find_first(frame, "./TextFramePreference"))

  styles <- idml@contents[["Resources"]][["Styles.xml"]]
  style <- xml2::xml_attr(frame, "AppliedObjectStyle")
  seen <- character()
  while (!is.null(styles) && !is.na(style) && !style %in% seen) {
    seen <- c(seen, style)
    node <- xml2::xml_find_first(styles, sprintf("//ObjectStyle[@Self = %s]", xpath_literal(style)))
    if (inherits(node, "xml_missing")) {
      break
    }
    nodes <- c(nodes, list(xml2::xml_find_first(node, "./TextFramePreference")))
    style <- xml2::xml_text(xml2::xml_find_first(node, "./Properties/BasedOn"))
    if (!is.na(style) && !startsWith(style, "ObjectStyle/")) {
      style <- paste0("ObjectStyle/", style)
    }
  }
  nodes <- Filter(function(node) !inherits(node, "xml_missing"), nodes)

  value <- function(name, default) {
    values <- vapply(nodes, xml2::xml_attr, character(1), attr = name)
    values <- values[!is.na(values)]
    if (length(values) > 0) values[[1]] else default
  }

  inset <- rep(0, 4)
  for (node in nodes) {
    spacing <- xml2::xml_find_first(node, "./Properties/InsetSpacing")
    if (!inherits(spacing, "xml_missing")) {
      items <- xml2::xml_find_all(spacing, "./ListItem")
      values <- as.numeric(xml2::xml_text(if (length(items) > 0) items else spacing))
      inset <- rep_len(values, 4)
      break
    }
  }

  list(
    columns = max(1, as.numeric(value("TextColumnCount", "1"))),
    gutter = as.numeric(value("TextColumnGutter", "12")),
    fixed = value("UseFixedColumnWidth", "false") == "true",
    fixed_width = as.numeric(value("TextColumnFixedWidth", "144")),
    inset = inset
  )
}

#' @noRd
item_transform <- function(node) {
  transform <- xml2::xml_attr(node, "ItemTransform")
  if (is.na(transform)) {
    return(c(1, 0, 0, 1, 0, 0))
  }
  as.numeric(strsplit(trimws(transform), "\\s+")[[1]])
}

#' The size of the path of a page item, before its transform
#' @noRd
path_size <- function(node) {
  anchors <- xml2::xml_attr(xml2::xml_find_all(node, "./Properties/PathGeometry//PathPointType"), "Anchor")
  if (length(anchors) == 0) {
    return(NULL)
  }
  points <- vapply(strsplit(anchors, " ", fixed = TRUE), as.numeric, numeric(2))
  c(width = diff(range(points[1, ])), height = diff(range(points[2, ])))
}
