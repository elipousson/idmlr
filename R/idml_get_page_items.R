page_item_elements <- c(
  "TextFrame", "Rectangle", "Oval", "GraphicLine", "Polygon", "Group",
  "EPSText", "FormField", "Button", "MultiStateObject", "CheckBox",
  "ComboBox", "ListBox", "RadioButton", "TextBox", "SignatureField"
)

#' Get page items from an `idml` object
#'
#' [idml_get_page_items()] returns one row per page item (text frame,
#' rectangle, oval, line, polygon, or group) on document spreads, parent pages,
#' or both. Items inside groups are included, with the group in the `group`
#' column. Items anchored in text (inline or anchored frames and images, which
#' InDesign stores inside the story rather than on a spread) are included with
#' `source = "anchored"`.
#'
#' Use `parent_story` to join text frames to the text returned by
#' [idml_get_paragraphs()] (`story`), and `applied_object_style` to join to the
#' object styles from [idml_get_styles()] (`self`).
#'
#' @section Position:
#' Positions are bounding boxes in the coordinates of the spread, in points. The
#' origin is the center of the spread, so `top` and `left` can be negative. They
#' are calculated from the anchor points of the item's path, after applying the
#' transformations of the item and of any groups it is in. This means that:
#'
#' - Curved paths are approximated by their anchor points, not their curves.
#' - Stroke weight is not included.
#' - Rotated or skewed items are reported with the box that encloses them.
#'
#' An item is assigned to the page it overlaps most. Items that don't overlap
#' any page (for example on the pasteboard) have `NA` for `page`. Groups are
#' placed using the box that encloses all of their items.
#'
#' Anchored items have no position on a spread: their position depends on the
#' text they are anchored in. For them `spread`, `page` and `page_name` are
#' `NA`, `top`, `left`, `bottom` and `right` are `NA`, and `width` and `height`
#' are the size of the item's path. The `story` column gives the story that
#' contains the anchor (use it with [idml_get_paragraphs()] to find the text).
#'
#' @inheritParams idml_get_pages
#' @param from Where to get items from: `"document"` for document spreads,
#'   `"parent"` for parent pages, and `"anchored"` for items anchored in text.
#'   All three by default.
#' @returns A tibble with columns:
#'   - `self`, `spread`, `source`: The item and spread identifiers, and whether
#'     the item is on a `"document"` spread, a `"parent"` page, or `"anchored"`
#'     in text.
#'   - `story`: For anchored items, the `self` of the story they are in
#'     (otherwise `NA`).
#'   - `page`, `page_name`: The `self` and name (label) of the page.
#'   - `group`: The `self` of the group containing the item, or `NA`.
#'   - `item_type`: The element name, e.g. `"TextFrame"`.
#'   - `name`: The item name, if it has one.
#'   - `applied_object_style`: The `self` of the object style.
#'   - `parent_story`, `previous_text_frame`, `next_text_frame`: For text
#'     frames, the story in the frame and the frames before and after it in the
#'     thread (`NA` for none).
#'   - `item_layer`, `locked`, `visible`.
#'   - `top`, `left`, `bottom`, `right`, `width`, `height`: Bounding box.
#'   - `fill_color`, `stroke_color`, `stroke_weight`: Local formatting. Styles
#'     can also set these, so `NA` doesn't mean no fill or stroke.
#'   - `image_link`: For items that contain an image, the location it links to.
#' @examples
#' path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
#' idml <- read_idml(path)
#'
#' idml_get_page_items(idml)
#' @export
idml_get_page_items <- function(idml,
                                from = c("document", "parent", "anchored"),
                                error_call = caller_env()) {
  from <- arg_match(from, multiple = TRUE, error_call = error_call)

  items <- lapply(from, function(source) {
    if (source == "anchored") {
      validate_idml(idml, error_call = error_call)
      stories <- idml@contents[["Stories"]] %||% list()

      return(purrr::list_rbind(lapply(stories, story_items)))
    }

    spreads <- idml_spread_nodes(idml, source, error_call = error_call)

    purrr::list_rbind(lapply(spreads$node, spread_items, source = source))
  })

  items <- purrr::list_rbind(items)

  if (nrow(items) == 0) {
    return(empty_page_items())
  }

  tibble::as_tibble(items)
}

#' One row per page item in a spread
#' @noRd
spread_items <- function(spread, source) {
  rows <- walk_page_items(spread, diag(3), NA_character_)

  if (length(rows) == 0) {
    return(empty_page_items())
  }

  items <- vctrs::vec_rbind(!!!rows)
  items$spread <- rep(xml2::xml_attr(spread, "Self"), nrow(items))
  items$source <- rep(source, nrow(items))
  items$story <- rep(NA_character_, nrow(items))

  pages <- spread_page_rectangles(spread)
  assigned <- assign_pages(items, pages)
  items$page <- pages$self[assigned]
  items$page_name <- pages$name[assigned]

  items[names(empty_page_items())]
}

#' Rows for the page items that are children of `node`, including the items in
#' groups
#' @noRd
walk_page_items <- function(node, parent_affine, group) {
  children <- xml2::xml_children(node)
  children <- children[xml2::xml_name(children) %in% page_item_elements]

  walk_page_item_nodes(children, parent_affine, group)
}

#' Rows for page item `nodes` and the items in any groups they contain
#' @noRd
walk_page_item_nodes <- function(children, parent_affine, group) {
  rows <- list()

  for (child in children) {
    affine <- parent_affine %*% transform_affine(xml2::xml_attr(child, "ItemTransform"))
    row <- page_item_row(child, affine, group)

    if (identical(row$item_type, "Group")) {
      members <- walk_page_items(child, affine, row$self)
      row <- group_bounds(row, members)
      rows <- c(rows, list(row), members)
    } else {
      rows <- c(rows, list(row))
    }
  }

  rows
}

page_item_row <- function(node, affine, group) {
  anchors <- xml2::xml_attr(
    xml2::xml_find_all(node, "./Properties/PathGeometry//PathPointType"),
    "Anchor"
  )
  box <- anchors_bounding_box(anchors, affine)
  attr <- function(name) xml2::xml_attr(node, name)
  frame_reference <- function(name) {
    value <- attr(name)
    if (identical(value, "n")) NA_character_ else value
  }

  data.frame(
    self = attr("Self"),
    group = group,
    item_type = xml2::xml_name(node),
    name = attr("Name"),
    applied_object_style = attr("AppliedObjectStyle"),
    parent_story = attr("ParentStory"),
    previous_text_frame = frame_reference("PreviousTextFrame"),
    next_text_frame = frame_reference("NextTextFrame"),
    item_layer = attr("ItemLayer"),
    locked = attr("Locked") == "true",
    visible = attr("Visible") == "true",
    top = box[["top"]],
    left = box[["left"]],
    bottom = box[["bottom"]],
    right = box[["right"]],
    width = box[["right"]] - box[["left"]],
    height = box[["bottom"]] - box[["top"]],
    fill_color = attr("FillColor"),
    stroke_color = attr("StrokeColor"),
    stroke_weight = as.numeric(attr("StrokeWeight")),
    image_link = xml2::xml_attr(
      xml2::xml_find_first(node, "./Image/Link"),
      "LinkResourceURI"
    ),
    stringsAsFactors = FALSE
  )
}

#' One row per page item anchored in the text of a story document
#'
#' Items are in the coordinates of their anchor, so only their size is kept.
#' @noRd
story_items <- function(story_doc) {
  is_item <- paste0("self::", page_item_elements, collapse = " or ")
  xpath <- sprintf(".//*[%s][not(ancestor::*[%s])]", is_item, is_item)
  stories <- xml2::xml_find_all(story_doc, ".//Story")

  purrr::list_rbind(lapply(as.list(stories), function(story) {
    nodes <- xml2::xml_find_all(story, xpath)
    rows <- walk_page_item_nodes(as.list(nodes), diag(3), NA_character_)

    if (length(rows) == 0) {
      return(empty_page_items())
    }

    items <- vctrs::vec_rbind(!!!rows)
    items$spread <- rep(NA_character_, nrow(items))
    items$source <- rep("anchored", nrow(items))
    items$story <- rep(xml2::xml_attr(story, "Self"), nrow(items))
    items$page <- rep(NA_character_, nrow(items))
    items$page_name <- rep(NA_character_, nrow(items))
    items[c("top", "left", "bottom", "right")] <- NA_real_

    items[names(empty_page_items())]
  }))
}

#' Groups have no path of their own; use the box around their members
#' @noRd
group_bounds <- function(row, members) {
  if (length(members) == 0) {
    return(row)
  }

  members <- vctrs::vec_rbind(!!!members)
  row$top <- suppressWarnings(min(members$top, na.rm = TRUE))
  row$left <- suppressWarnings(min(members$left, na.rm = TRUE))
  row$bottom <- suppressWarnings(max(members$bottom, na.rm = TRUE))
  row$right <- suppressWarnings(max(members$right, na.rm = TRUE))
  row$width <- row$right - row$left
  row$height <- row$bottom - row$top

  row[is.infinite(unlist(row[c("top", "left", "bottom", "right", "width", "height")]))] <- NA

  row
}

#' Convert an `ItemTransform` ("a b c d tx ty") to a 3x3 affine matrix for
#' column vectors `(x, y, 1)`
#' @noRd
transform_affine <- function(transform) {
  m <- if (is.na(transform)) c(1, 0, 0, 1, 0, 0) else as.numeric(strsplit(transform, " ", fixed = TRUE)[[1]])

  rbind(
    c(m[[1]], m[[3]], m[[5]]),
    c(m[[2]], m[[4]], m[[6]]),
    c(0, 0, 1)
  )
}

#' Bounding box of path anchors ("x y" strings) after a transformation
#' @noRd
anchors_bounding_box <- function(anchors, affine) {
  if (length(anchors) == 0) {
    return(c(top = NA_real_, left = NA_real_, bottom = NA_real_, right = NA_real_))
  }

  points <- do.call(rbind, lapply(strsplit(anchors, " ", fixed = TRUE), as.numeric))
  transformed <- affine %*% rbind(points[, 1], points[, 2], 1)

  c(
    top = min(transformed[2, ]),
    left = min(transformed[1, ]),
    bottom = max(transformed[2, ]),
    right = max(transformed[1, ])
  )
}

#' Page rectangles in spread coordinates
#' @noRd
spread_page_rectangles <- function(spread) {
  pages <- xml2::xml_find_all(spread, "./Page")

  boxes <- lapply(pages, function(page) {
    bounds <- as.numeric(strsplit(xml2::xml_attr(page, "GeometricBounds"), " ", fixed = TRUE)[[1]])
    anchors <- c(
      paste(bounds[[2]], bounds[[1]]),
      paste(bounds[[4]], bounds[[3]])
    )

    anchors_bounding_box(anchors, transform_affine(xml2::xml_attr(page, "ItemTransform")))
  })

  data.frame(
    self = xml2::xml_attr(pages, "Self"),
    name = xml2::xml_attr(pages, "Name"),
    top = vapply(boxes, `[[`, numeric(1), "top"),
    left = vapply(boxes, `[[`, numeric(1), "left"),
    bottom = vapply(boxes, `[[`, numeric(1), "bottom"),
    right = vapply(boxes, `[[`, numeric(1), "right"),
    stringsAsFactors = FALSE
  )
}

#' Index of the page each item overlaps most, `NA` if none
#' @noRd
assign_pages <- function(items, pages) {
  vapply(seq_len(nrow(items)), function(i) {
    overlap <- pmax(0, pmin(items$right[[i]], pages$right) - pmax(items$left[[i]], pages$left)) *
      pmax(0, pmin(items$bottom[[i]], pages$bottom) - pmax(items$top[[i]], pages$top))

    # Zero-width or zero-height items (e.g. lines) overlap in one direction only
    if (all(is.na(overlap)) || all(overlap == 0, na.rm = TRUE)) {
      return(page_containing_center(items[i, ], pages))
    }

    which.max(overlap)
  }, integer(1))
}

page_containing_center <- function(item, pages) {
  x <- (item$left + item$right) / 2
  y <- (item$top + item$bottom) / 2
  inside <- !is.na(x) & !is.na(y) &
    x >= pages$left & x <= pages$right & y >= pages$top & y <= pages$bottom

  if (any(inside)) which(inside)[[1]] else NA_integer_
}

empty_page_items <- function() {
  tibble::tibble(
    self = character(),
    spread = character(),
    source = character(),
    story = character(),
    page = character(),
    page_name = character(),
    group = character(),
    item_type = character(),
    name = character(),
    applied_object_style = character(),
    parent_story = character(),
    previous_text_frame = character(),
    next_text_frame = character(),
    item_layer = character(),
    locked = logical(),
    visible = logical(),
    top = numeric(),
    left = numeric(),
    bottom = numeric(),
    right = numeric(),
    width = numeric(),
    height = numeric(),
    fill_color = character(),
    stroke_color = character(),
    stroke_weight = numeric(),
    image_link = character()
  )
}
