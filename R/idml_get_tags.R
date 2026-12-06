#' Get XML tags, mappings, and elements from an `idml` object
#'
#' InDesign can tag document content with XML. The `XML/` folder of an IDML
#' package holds the tag definitions, the mappings between tags and styles,
#' and the XML elements that are not placed on a page. Most documents only
#' have the default `Root` tag.
#'
#' - [idml_get_tags()] returns one row per XML tag in `XML/Tags.xml`.
#' - [idml_get_xml_mapping()] returns one row per tag-to-style mapping in
#'   `XML/Mapping.xml`. This file only exists when the document has mappings,
#'   so most documents return a zero-row tibble. Mappings refer to styles by
#'   `self` (see [idml_get_styles()]), so renaming or deleting a style also
#'   affects them.
#' - [idml_get_xml_elements()] returns one row per `XMLElement` in
#'   `XML/BackingStory.xml` (unplaced XML content) and in stories.
#'
#' @inheritParams idml_get_xml
#' @returns A tibble.
#'
#'   [idml_get_tags()] has columns `self`, `name`, `tag_color`.
#'
#'   [idml_get_xml_mapping()] has columns `self`, `direction` (`"import"`:
#'   tag applied to a style on XML import, or `"export"`: style exported as a
#'   tag), `markup_tag` (`self` of the tag), `mapped_style` (`self` of the
#'   style), and for exports `include_master_page_stories`,
#'   `include_pasteboard_stories`, `include_empty_stories` (`NA` for imports).
#'
#'   [idml_get_xml_elements()] has columns `source` (the file the element is
#'   in, e.g. `"BackingStory.xml"` or `"Story_u1.xml"`), `self`, `markup_tag`
#'   (`self` of the tag), `parent` (`self` of the parent element, `NA` for the
#'   root), and `xml_content` (`self` of the content item the element is
#'   placed on; `NA` if none).
#' @examples
#' path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
#' idml <- read_idml(path)
#'
#' idml_get_tags(idml)
#' idml_get_xml_mapping(idml)
#' idml_get_xml_elements(idml)
#' @name idml_get_tags
NULL

#' @rdname idml_get_tags
#' @export
idml_get_tags <- function(idml, error_call = caller_env()) {
  validate_idml(idml, error_call = error_call)

  tags <- idml@contents[["XML"]][["Tags.xml"]]
  nodes <- if (is.null(tags)) {
    empty_nodeset()
  } else {
    xml2::xml_find_all(tags, "//XMLTag")
  }

  tibble::tibble(
    self = chr_attr(nodes, "Self"),
    name = chr_attr(nodes, "Name"),
    tag_color = vapply(
      as.list(nodes),
      function(node) {
        xml2::xml_text(xml2::xml_find_first(node, "./Properties/TagColor"))
      },
      character(1)
    ) |>
      na_if_empty()
  )
}

#' @rdname idml_get_tags
#' @export
idml_get_xml_mapping <- function(idml, error_call = caller_env()) {
  validate_idml(idml, error_call = error_call)

  mapping <- idml@contents[["XML"]][["Mapping.xml"]]
  nodes <- if (is.null(mapping)) {
    empty_nodeset()
  } else {
    xml2::xml_find_all(mapping, "//XMLImportMap | //XMLExportMap")
  }

  lgl <- function(attr) {
    value <- chr_attr(nodes, attr)
    ifelse(is.na(value), NA, value == "true")
  }

  tibble::tibble(
    self = chr_attr(nodes, "Self"),
    direction = ifelse(
      xml2::xml_name(nodes) == "XMLImportMap",
      "import",
      "export"
    ) |>
      as.character(),
    markup_tag = chr_attr(nodes, "MarkupTag"),
    mapped_style = chr_attr(nodes, "MappedStyle"),
    include_master_page_stories = as.logical(lgl("IncludeMasterPageStories")),
    include_pasteboard_stories = as.logical(lgl("IncludePasteboardStories")),
    include_empty_stories = as.logical(lgl("IncludeEmptyStories"))
  )
}

#' @rdname idml_get_tags
#' @export
idml_get_xml_elements <- function(idml, error_call = caller_env()) {
  validate_idml(idml, error_call = error_call)

  docs <- c(
    idml@contents[["XML"]][c("BackingStory.xml")],
    idml@contents[["Stories"]]
  )
  docs <- docs[!vapply(docs, is.null, logical(1))]

  rows <- lapply(names(docs), function(file) {
    nodes <- xml2::xml_find_all(docs[[file]], "//XMLElement")

    tibble::tibble(
      source = rep_len(file, length(nodes)),
      self = chr_attr(nodes, "Self"),
      markup_tag = chr_attr(nodes, "MarkupTag"),
      parent = vapply(
        as.list(nodes),
        function(node) {
          xml2::xml_attr(xml2::xml_find_first(node, "parent::XMLElement"), "Self")
        },
        character(1)
      ),
      xml_content = chr_attr(nodes, "XMLContent")
    )
  })

  if (length(rows) == 0) {
    return(empty_xml_elements())
  }

  out <- purrr::list_rbind(rows)

  if (nrow(out) == 0) empty_xml_elements() else out
}

empty_xml_elements <- function() {
  tibble::tibble(
    source = character(),
    self = character(),
    markup_tag = character(),
    parent = character(),
    xml_content = character()
  )
}

#' Attribute values of a node set as a character vector (`NA` if absent)
#' @noRd
chr_attr <- function(nodes, attr) {
  as.character(xml2::xml_attr(nodes, attr))
}

na_if_empty <- function(x) {
  x[!nzchar(x)] <- NA_character_
  x
}

#' A zero-length xml_nodeset
#' @noRd
empty_nodeset <- function() {
  xml2::xml_find_all(xml2::read_xml("<a/>"), "//zzz")
}
