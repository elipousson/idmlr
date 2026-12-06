#' Get spreads, pages, and parent pages from an `idml` object
#'
#' - [idml_get_spreads()] returns one row per spread in the document.
#' - [idml_get_parent_pages()] returns one row per parent page (called a
#'   "master spread" in IDML files and in InDesign before version CC 2020).
#' - [idml_get_pages()] returns one row per page in document spreads, parent
#'   pages, or both.
#'
#' Spreads and parent pages are returned in the order given by `designmap.xml`,
#' which is the order they appear in the document. In IDML, a spread holds the
#' page items (frames, rectangles, and so on) and its pages hold only
#' attributes such as the applied parent page, margins, and size.
#'
#' @section Parent pages:
#' Pages refer to their parent page by `self` (the `applied_master` column),
#' not by name. The parent page name combines a prefix and a base name (for
#' example prefix `"A"` and base name `"Parent"` give the name `"A-Parent"`).
#' A parent page can itself be based on another parent page: IDML records this
#' as the applied parent of the parent page's own pages, and
#' [idml_get_parent_pages()] returns it as `based_on`.
#'
#' @inheritParams idml_get_xml
#' @returns A tibble.
#'
#'   [idml_get_spreads()] has columns `self`, `file`, `order`, `page_count`,
#'   `binding_location`, `show_master_items`, `allow_page_shuffle`,
#'   `item_transform`.
#'
#'   [idml_get_parent_pages()] has columns `self`, `file`, `order`, `name`,
#'   `name_prefix`, `base_name`, `page_count`, `based_on`,
#'   `show_master_items`.
#'
#'   [idml_get_pages()] has columns `self`, `spread`, `source` (`"document"` or
#'   `"parent"`), `position` (order within the spread), `name` (the page
#'   label), `applied_master`, `applied_master_name`, the page bounds (`top`,
#'   `left`, `bottom`, `right`, `width`, `height`), the margin and column
#'   settings (`margin_top`, `margin_bottom`, `margin_left`, `margin_right`,
#'   `column_count`, `column_gutter`), `override_count`, and a list-column
#'   `overrides` with the `self` ids of the overridden parent page items.
#' @examples
#' path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
#' idml <- read_idml(path)
#'
#' idml_get_spreads(idml)
#' idml_get_parent_pages(idml)
#' idml_get_pages(idml)
#' @name idml_get_spreads
NULL

#' @rdname idml_get_spreads
#' @export
idml_get_spreads <- function(idml, error_call = caller_env()) {
  spreads <- idml_spread_nodes(idml, "document", error_call = error_call)

  tibble::tibble(
    self = spread_attr(spreads, "Self"),
    file = spreads$file,
    order = spreads$order,
    page_count = as.integer(spread_attr(spreads, "PageCount")),
    binding_location = as.integer(spread_attr(spreads, "BindingLocation")),
    show_master_items = spread_attr(spreads, "ShowMasterItems") == "true",
    allow_page_shuffle = spread_attr(spreads, "AllowPageShuffle") == "true",
    item_transform = spread_attr(spreads, "ItemTransform")
  )
}

#' @rdname idml_get_spreads
#' @export
idml_get_parent_pages <- function(idml, error_call = caller_env()) {
  parents <- idml_spread_nodes(idml, "parent", error_call = error_call)

  tibble::tibble(
    self = spread_attr(parents, "Self"),
    file = parents$file,
    order = parents$order,
    name = spread_attr(parents, "Name"),
    name_prefix = spread_attr(parents, "NamePrefix"),
    base_name = spread_attr(parents, "BaseName"),
    page_count = as.integer(spread_attr(parents, "PageCount")),
    based_on = vapply(
      parents$node,
      function(node) {
        applied <- xml2::xml_attr(xml2::xml_find_all(node, "./Page"), "AppliedMaster")
        master_reference(applied[[1]] %||% NA_character_)
      },
      character(1)
    ),
    show_master_items = spread_attr(parents, "ShowMasterItems") == "true"
  )
}

#' @rdname idml_get_spreads
#' @param from Where to get pages from: `"document"` for pages in document
#'   spreads, `"parent"` for pages in parent pages. Both by default.
#' @export
idml_get_pages <- function(idml,
                           from = c("document", "parent"),
                           error_call = caller_env()) {
  from <- arg_match(from, multiple = TRUE, error_call = error_call)

  parent_names <- idml_parent_page_names(idml, error_call = error_call)

  pages <- lapply(from, function(source) {
    spreads <- idml_spread_nodes(idml, source, error_call = error_call)

    purrr::list_rbind(lapply(seq_along(spreads$node), function(i) {
      page_rows(spreads$node[[i]], source, parent_names)
    }))
  })

  pages <- purrr::list_rbind(pages)

  if (nrow(pages) == 0) {
    return(empty_pages())
  }

  tibble::as_tibble(pages)
}

#' Spread or master spread nodes for one source, ordered as in designmap.xml
#'
#' @param source `"document"` (spreads) or `"parent"` (master spreads).
#' @returns A list with the elements `node` (a list of XML nodes), `file`, and
#'   `order`.
#' @noRd
idml_spread_nodes <- function(idml, source, error_call = caller_env()) {
  validate_idml(idml, error_call = error_call)

  dir <- if (source == "document") "Spreads" else "MasterSpreads"
  element <- if (source == "document") "Spread" else "MasterSpread"
  docs <- idml@contents[[dir]] %||% list()

  nodes <- list()
  files <- character()

  for (file in names(docs)) {
    found <- xml2::xml_find_all(docs[[file]], paste0(".//", element))
    nodes <- c(nodes, as.list(found))
    files <- c(files, rep(file, length(found)))
  }

  # Files not listed in designmap.xml go last
  rank <- unname(designmap_order(idml, element)[files])
  rank[is.na(rank)] <- length(files) + seq_len(sum(is.na(rank)))
  by_rank <- order(rank)

  list(
    node = nodes[by_rank],
    file = unname(files[by_rank]),
    order = seq_along(nodes)
  )
}

#' Position of each spread file in designmap.xml
#' @noRd
designmap_order <- function(idml, element) {
  designmap <- idml@contents[["designmap.xml"]]

  if (is.null(designmap)) {
    return(integer())
  }

  src <- xml2::xml_attr(
    xml2::xml_find_all(designmap, paste0("/*/*[local-name() = '", element, "']")),
    "src"
  )
  files <- basename(src)

  stats::setNames(seq_along(files), files)
}

spread_attr <- function(spreads, attr) {
  vapply(
    spreads$node,
    function(node) xml2::xml_attr(node, attr),
    character(1)
  )
}

#' Parent page references of "n" mean no parent page
#' @noRd
master_reference <- function(x) {
  x[x %in% "n"] <- NA_character_
  x
}

#' A lookup from parent page `Self` to name
#' @noRd
idml_parent_page_names <- function(idml, error_call = caller_env()) {
  parents <- idml_spread_nodes(idml, "parent", error_call = error_call)

  stats::setNames(spread_attr(parents, "Name"), spread_attr(parents, "Self"))
}

#' One row per page of a spread
#' @noRd
page_rows <- function(spread, source, parent_names) {
  pages <- xml2::xml_find_all(spread, "./Page")

  if (length(pages) == 0) {
    return(empty_pages())
  }

  bounds <- lapply(
    strsplit(xml2::xml_attr(pages, "GeometricBounds"), " ", fixed = TRUE),
    as.numeric
  )
  bounds <- do.call(rbind, bounds)
  margin <- lapply(pages, function(page) {
    xml2::xml_attrs(xml2::xml_find_first(page, "./MarginPreference"))
  })
  margin_value <- function(attr) {
    as.numeric(vapply(margin, function(m) m[attr][[1]] %||% NA_character_, character(1)))
  }
  overrides <- strsplit(xml2::xml_attr(pages, "OverrideList"), " ", fixed = TRUE)
  overrides <- lapply(overrides, function(x) x[!is.na(x) & nzchar(x)])
  applied_master <- master_reference(xml2::xml_attr(pages, "AppliedMaster"))

  tibble::tibble(
    self = xml2::xml_attr(pages, "Self"),
    spread = xml2::xml_attr(spread, "Self"),
    source = source,
    position = seq_along(pages),
    name = xml2::xml_attr(pages, "Name"),
    applied_master = applied_master,
    applied_master_name = unname(parent_names[applied_master]),
    top = bounds[, 1],
    left = bounds[, 2],
    bottom = bounds[, 3],
    right = bounds[, 4],
    width = bounds[, 4] - bounds[, 2],
    height = bounds[, 3] - bounds[, 1],
    margin_top = margin_value("Top"),
    margin_bottom = margin_value("Bottom"),
    margin_left = margin_value("Left"),
    margin_right = margin_value("Right"),
    column_count = as.integer(margin_value("ColumnCount")),
    column_gutter = margin_value("ColumnGutter"),
    override_count = lengths(overrides),
    overrides = overrides
  )
}

empty_pages <- function() {
  tibble::tibble(
    self = character(),
    spread = character(),
    source = character(),
    position = integer(),
    name = character(),
    applied_master = character(),
    applied_master_name = character(),
    top = numeric(),
    left = numeric(),
    bottom = numeric(),
    right = numeric(),
    width = numeric(),
    height = numeric(),
    margin_top = numeric(),
    margin_bottom = numeric(),
    margin_left = numeric(),
    margin_right = numeric(),
    column_count = integer(),
    column_gutter = numeric(),
    override_count = integer(),
    overrides = list()
  )
}
