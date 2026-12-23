#' Add a text frame to a page
#'
#' [idml_add_text_frame()] puts a text frame on a page of the document, so a
#' story shows up on it. This is the step between a template whose text frame
#' is on a parent page (where it can't hold the document's text) and
#' [idml_set_story()], which fills a story with content.
#'
#' With `story = NULL`, a new empty story is added, and it is the last row of
#' [idml_get_stories()]. With the `self` of a story, the frame shows that story.
#'
#' @section Threaded text frames:
#' If the story is already in text frames on document pages, the new frame is
#' threaded after the last of them, so text that does not fit in those continues
#' in the new one. With several pages, each gets a text frame, and the frames are
#' threaded in the order of `page`. Use [idml_add_pages()] first if the document
#' has too few pages. How many pages a text needs is only known when InDesign
#' composes it: it marks text that does not fit as overset.
#'
#' @section Position and style:
#'
#' The frame is a new item of the spread, not an override of a parent page item
#' (an override gets its own copy of the story in InDesign, and a link to the
#' parent item that is not recreated here). Without `bounds` it fills the area
#' inside the margins of the page, and uses the object style of the primary
#' text frame of the page's parent page when it has one.
#'
#' @inheritParams idml_get_xml
#' @param page The `self` of one or more document pages (see
#'   [idml_get_pages()]).
#' @param story `NULL` for a new story, or the `self` of a story. The story can't
#'   be one that is only in a text frame on a parent page or in an anchored one.
#' @param bounds `NULL` for the area inside the margins, or four numbers `c(top,
#'   left, bottom, right)` in points, measured from the top left corner of the
#'   page like `GeometricBounds`.
#' @param object_style The `self` of an object style (see [idml_get_styles()]).
#'   Defaults to the style of the primary text frame of the parent page, or
#'   `"ObjectStyle/$ID/[Normal Text Frame]"`.
#' @param layer The `self` of a layer (see [idml_get_layers()]). Defaults to the
#'   first layer.
#' @returns A new `idml` object.
#' @seealso [idml_add_pages()], [idml_set_story()], [idml_get_page_items()]
#' @examples
#' path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")
#' idml <- read_idml(path)
#'
#' pages <- idml_get_pages(idml)
#' page <- pages$self[pages$source == "document"][[1]]
#' framed <- idml_add_text_frame(idml, page)
#'
#' idml_get_page_items(framed)
#'
#' # Three pages with threaded text frames
#' longer <- idml_add_pages(idml, 2)
#' pages <- idml_get_pages(longer)
#' threaded <- idml_add_text_frame(longer, pages$self[pages$source == "document"])
#' idml_get_page_items(threaded)[c("page_name", "previous_text_frame", "self", "next_text_frame")]
#' @export
idml_add_text_frame <- function(idml,
                                page,
                                story = NULL,
                                bounds = NULL,
                                object_style = NULL,
                                layer = NULL,
                                error_call = caller_env()) {
  validate_idml(idml, error_call = error_call)
  check_character(page, allow_na = FALSE, call = error_call)
  if (length(page) == 0 || anyDuplicated(page) > 0) {
    cli_abort("{.arg page} must be one or more different pages.", call = error_call)
  }
  check_string(story, allow_null = TRUE, call = error_call)
  check_string(object_style, allow_null = TRUE, call = error_call)
  check_string(layer, allow_null = TRUE, call = error_call)
  if (!is.null(bounds)) {
    check_numeric_bounds(bounds, error_call)
  }

  if (length(page) > 1) {
    for (one in page) {
      idml <- idml_add_text_frame(
        idml, one, story,
        bounds = bounds, object_style = object_style, layer = layer, error_call = error_call
      )
      if (is.null(story)) {
        stories <- idml_get_stories(idml, error_call = error_call)
        story <- stories$self[[nrow(stories)]]
      }
    }
    return(idml)
  }

  # The page and its spread
  spread_file <- NULL
  for (file in names(idml@contents[["Spreads"]])) {
    node <- xml2::xml_find_first(
      idml@contents[["Spreads"]][[file]],
      sprintf("//Page[@Self = %s]", xpath_literal(page))
    )
    if (!inherits(node, "xml_missing")) {
      spread_file <- file
      break
    }
  }

  if (is.null(spread_file)) {
    cli_abort(
      "Can't find the document page {.val {page}}. Use a {.field self} from {.code idml_get_pages(idml)} with {.code source = \"document\"}.",
      call = error_call
    )
  }

  spread <- xml2::read_xml(as.character(idml@contents[["Spreads"]][[spread_file]]))
  page_node <- xml2::xml_find_first(spread, sprintf("//Page[@Self = %s]", xpath_literal(page)))

  num <- function(node, attr) as.numeric(xml2::xml_attr(node, attr))
  geometry <- as.numeric(strsplit(xml2::xml_attr(page_node, "GeometricBounds"), " ", fixed = TRUE)[[1]])
  transform <- as.numeric(strsplit(xml2::xml_attr(page_node, "ItemTransform"), " ", fixed = TRUE)[[1]])
  margins <- xml2::xml_find_first(page_node, "./MarginPreference")

  if (is.null(bounds)) {
    bounds <- c(
      geometry[[1]] + num(margins, "Top"),
      geometry[[2]] + num(margins, "Left"),
      geometry[[3]] - num(margins, "Bottom"),
      geometry[[4]] - num(margins, "Right")
    )
  }
  columns <- if (inherits(margins, "xml_missing")) 1 else num(margins, "ColumnCount")

  # Page coordinates to the coordinates of the spread
  left <- transform[[5]] + bounds[[2]]
  right <- transform[[5]] + bounds[[4]]
  top <- transform[[6]] + bounds[[1]]
  bottom <- transform[[6]] + bounds[[3]]

  # Defaults
  object_style <- object_style %||% primary_frame_style(idml, page_node) %||% "ObjectStyle/$ID/[Normal Text Frame]"
  object_styles <- idml_get_styles(idml, type = "object", error_call = error_call)$self
  if (!object_style %in% object_styles) {
    cli_abort("Can't find the object style {.val {object_style}}.", call = error_call)
  }

  layers <- idml_get_layers(idml, error_call = error_call)
  layer <- layer %||% layers$self[1]
  if (is.na(layer) || !layer %in% layers$self) {
    cli_abort("Can't find the layer {.val {layer}}.", call = error_call)
  }

  ids <- new.env()
  ids$used <- unique(unlist(lapply(flatten_parts(idml@contents), function(part) {
    if (inherits(part, "xml_document")) xml2::xml_text(xml2::xml_find_all(part, "//@Self"))
  })))

  previous <- NULL
  if (is.null(story)) {
    idml <- add_empty_story(idml, ids, error_call)
    story <- ids$story
  } else {
    stories <- idml_get_stories(idml, error_call = error_call)
    if (!story %in% stories$self) {
      cli_abort("Can't find the story {.val {story}}.", call = error_call)
    }
    previous <- last_text_frame(idml, story)
    if (is.null(previous) && stories$n_text_frames[stories$self == story] > 0) {
      cli_abort(
        c(
          "The story {.val {story}} is already in a text frame that is not on a document page.",
          "i" = "Text frames can only be threaded with text frames on document pages."
        ),
        call = error_call
      )
    }
  }

  frame_id <- unused_id(ids$used)
  ids$used <- c(ids$used, frame_id)

  corners <- c(paste(left, top), paste(left, bottom), paste(right, bottom), paste(right, top))
  frame_xml <- do.call(sprintf, c(list(
    '<TextFrame Self="%s" ParentStory="%s" PreviousTextFrame="%s" NextTextFrame="n" ContentType="TextType" Visible="true" Name="$ID/" ItemLayer="%s" Locked="false" AppliedObjectStyle="%s" ItemTransform="1 0 0 1 0 0">
  <Properties>
    <PathGeometry>
      <GeometryPathType PathOpen="false">
        <PathPointArray>
          <PathPointType Anchor="%s" LeftDirection="%s" RightDirection="%s"/>
          <PathPointType Anchor="%s" LeftDirection="%s" RightDirection="%s"/>
          <PathPointType Anchor="%s" LeftDirection="%s" RightDirection="%s"/>
          <PathPointType Anchor="%s" LeftDirection="%s" RightDirection="%s"/>
        </PathPointArray>
      </GeometryPathType>
    </PathGeometry>
  </Properties>
  <TextFramePreference TextColumnCount="%s"/>
</TextFrame>',
    frame_id, story, previous$self %||% "n", layer, object_style),
    as.list(rep(corners, each = 3)),
    list(format(columns))
  ))
  frame <- xml2::read_xml(frame_xml, options = "NOBLANKS")

  # After the last page item, or the last page
  siblings <- xml2::xml_find_all(
    spread,
    sprintf("/*/Spread/*[%s]", paste(sprintf("self::%s", c("Page", page_item_elements)), collapse = " or "))
  )
  xml2::xml_add_sibling(siblings[[length(siblings)]], frame, .where = "after")

  idml@contents[["Spreads"]][[spread_file]] <- spread

  # The frame before it can be on the same spread, so change it after that
  if (!is.null(previous)) {
    doc <- xml2::read_xml(as.character(idml@contents[["Spreads"]][[previous$file]]))
    node <- xml2::xml_find_first(doc, sprintf("//TextFrame[@Self = %s]", xpath_literal(previous$self)))
    xml2::xml_set_attr(node, "NextTextFrame", frame_id)
    idml@contents[["Spreads"]][[previous$file]] <- doc
  }

  validate_idml(idml, error_call = error_call)
  idml
}

#' The last text frame of the thread of a story on document pages
#' @returns A list with the `self` and spread `file`, or `NULL` if there is none.
#' @noRd
last_text_frame <- function(idml, story) {
  for (file in names(idml@contents[["Spreads"]])) {
    node <- xml2::xml_find_first(
      idml@contents[["Spreads"]][[file]],
      sprintf(
        "//TextFrame[@ParentStory = %s and (not(@NextTextFrame) or @NextTextFrame = 'n')]",
        xpath_literal(story)
      )
    )
    if (!inherits(node, "xml_missing")) {
      return(list(self = xml2::xml_attr(node, "Self"), file = file))
    }
  }

  NULL
}

check_numeric_bounds <- function(bounds, error_call) {
  if (!is.numeric(bounds) || length(bounds) != 4 || anyNA(bounds) ||
    bounds[[3]] <= bounds[[1]] || bounds[[4]] <= bounds[[2]]) {
    cli_abort(
      "{.arg bounds} must be four numbers: top, left, bottom, right, with bottom below top and right right of left.",
      call = error_call
    )
  }
}

#' The object style of the primary text frame of the parent page of a page
#' @noRd
primary_frame_style <- function(idml, page_node) {
  master <- xml2::xml_attr(page_node, "AppliedMaster")
  if (is.na(master) || master == "n") {
    return(NULL)
  }

  for (doc in idml@contents[["MasterSpreads"]]) {
    node <- xml2::xml_find_first(doc, sprintf("//MasterSpread[@Self = %s]", xpath_literal(master)))
    if (inherits(node, "xml_missing")) {
      next
    }

    primary <- xml2::xml_attr(node, "PrimaryTextFrame")
    if (is.na(primary) || primary == "n") {
      return(NULL)
    }

    frame <- xml2::xml_find_first(node, sprintf("./TextFrame[@Self = %s]", xpath_literal(primary)))
    style <- xml2::xml_attr(frame, "AppliedObjectStyle")
    return(if (is.na(style)) NULL else style)
  }

  NULL
}

#' Add a story with no text, and put its `self` in `ids$story`
#' @noRd
add_empty_story <- function(idml, ids, error_call) {
  designmap <- idml@contents[["designmap.xml"]]
  if (is.null(designmap)) {
    cli_abort("{.arg idml} has no {.file designmap.xml}.", call = error_call)
  }

  id <- unused_id(ids$used)
  ids$used <- c(ids$used, id)
  ids$story <- id

  doc <- xml2::read_xml(sprintf(
    '<idPkg:Story xmlns:idPkg="http://ns.adobe.com/AdobeInDesign/idml/1.0/packaging" DOMVersion="%s">
  <Story Self="%s" UserText="true" IsEndnoteStory="false" AppliedTOCStyle="n" TrackChanges="false" StoryTitle="$ID/" AppliedNamedGrid="n">
    <StoryPreference OpticalMarginAlignment="false" OpticalMarginSize="12" FrameType="TextFrameType" StoryOrientation="Horizontal" StoryDirection="LeftToRightDirection"/>
    <InCopyExportOption IncludeGraphicProxies="true" IncludeAllResources="false"/>
    <ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/$ID/NormalParagraphStyle">
      <CharacterStyleRange AppliedCharacterStyle="CharacterStyle/$ID/[No character style]"/>
    </ParagraphStyleRange>
  </Story>
</idPkg:Story>',
    xml2::xml_attr(designmap, "DOMVersion") %||% "18.5", id
  ), options = "NOBLANKS")

  file <- sprintf("Story_%s.xml", id)
  idml@contents[["Stories"]][[file]] <- doc

  designmap <- xml2::read_xml(as.character(designmap))
  entries <- xml2::xml_find_all(designmap, "/*/*[local-name() = 'Story']")
  if (length(entries) > 0) {
    last <- entries[[length(entries)]]
    # Not a copy of `last`: that repeats the namespace declaration, and InDesign
    # then does not find the story
    prefix <- sub(":.*$", "", xml2::xml_name(last, ns = xml2::xml_ns(designmap)))
    xml2::xml_add_sibling(
      last, paste0(prefix, ":Story"),
      src = paste0("Stories/", file), .where = "after"
    )
  } else {
    cli_abort("{.file designmap.xml} has no story entries to copy.", call = error_call)
  }

  story_list <- xml2::xml_attr(xml2::xml_root(designmap), "StoryList")
  if (!is.na(story_list)) {
    xml2::xml_set_attr(xml2::xml_root(designmap), "StoryList", paste(story_list, id))
  }
  idml@contents[["designmap.xml"]] <- designmap

  idml
}
