#' Get layers from an `idml` object
#'
#' [idml_get_layers()] returns one row per layer defined in `designmap.xml`,
#' in the order they are listed there. Page items refer to their layer by
#' `self` (the `item_layer` column of [idml_get_page_items()]).
#'
#' @inheritParams idml_get_xml
#' @returns A tibble with columns `self`, `order`, `name`, `visible`, `locked`,
#'   `printable`, `ignore_wrap` (text wrap is ignored for objects on the
#'   layer), `show_guides`, `lock_guides`, `layer_color` (the colour used to
#'   mark the layer in InDesign, e.g. `"LightBlue"`), and `n_items`, the number
#'   of page items on the layer (document spreads, parent pages and anchored
#'   objects; see [idml_get_page_items()]).
#' @examples
#' path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
#' idml <- read_idml(path)
#'
#' idml_get_layers(idml)
#' @export
idml_get_layers <- function(idml, error_call = caller_env()) {
  validate_idml(idml, error_call = error_call)

  designmap <- idml@contents[["designmap.xml"]]
  nodes <- if (is.null(designmap)) {
    empty_nodeset()
  } else {
    xml2::xml_find_all(designmap, "/*/*[local-name() = 'Layer']")
  }

  flag <- function(attr) {
    value <- chr_attr(nodes, attr)
    as.logical(ifelse(is.na(value), NA, value == "true"))
  }

  self <- chr_attr(nodes, "Self")
  items <- idml_get_page_items(idml, error_call = error_call)

  tibble::tibble(
    self = self,
    order = seq_along(self),
    name = chr_attr(nodes, "Name"),
    visible = flag("Visible"),
    locked = flag("Locked"),
    printable = flag("Printable"),
    ignore_wrap = flag("IgnoreWrap"),
    show_guides = flag("ShowGuides"),
    lock_guides = flag("LockGuides"),
    layer_color = na_if_empty(vapply(
      as.list(nodes),
      function(node) {
        xml2::xml_text(xml2::xml_find_first(node, "./Properties/LayerColor"))
      },
      character(1)
    )),
    n_items = as.integer(vapply(
      self,
      function(id) sum(items$item_layer == id, na.rm = TRUE),
      numeric(1),
      USE.NAMES = FALSE
    ))
  )
}
