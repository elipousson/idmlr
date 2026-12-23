image_icml <- function(transform = "1 0 0 1 0 0", label = "", size = c(300, 200), env = parent.frame()) {
  x <- size[[1]] / 2
  y <- size[[2]] / 2
  anchors <- sprintf('<PathPointType Anchor="%s %s"/>', c(-x, -x, x, x), c(-y, y, y, -y))
  withr::local_tempfile(fileext = ".icml", .local_envir = env, lines = c(
    '<Document DOMVersion="8.0" Self="doc"><Story Self="s">',
    '<ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/$ID/NormalParagraphStyle"><CharacterStyleRange>',
    sprintf('<Rectangle Self="r" ItemTransform="%s"><Properties><PathGeometry><GeometryPathType PathOpen="false"><PathPointArray>', transform),
    anchors, "</PathPointArray></GeometryPathType></PathGeometry>", label, "</Properties>",
    '<Image Self="i"/></Rectangle></CharacterStyleRange></ParagraphStyleRange></Story></Document>'
  ))
}
percent_label <- function(x) {
  sprintf('<Label><KeyValuePair Key="idmlr-width" Value="%s"/></Label>', x)
}

# A document with a frame of 400 x 300 and its story
framed_idml <- function(...) {
  idml <- bundled_idml()
  page <- idml_get_pages(idml, from = "document")$self[[1]]
  idml <- idml_add_text_frame(idml, page, bounds = c(36, 36, 336, 436), ...)
  list(idml = idml, story = utils::tail(idml_get_stories(idml)$self, 1))
}

frame_scale <- function(icml, doc = framed_idml(), ...) {
  result <- idml_set_story(doc$idml, doc$story, icml, ...)
  node <- xml2::xml_find_first(
    result@contents$Stories[[find_story_part(result, doc$story)]], "//Rectangle"
  )
  expect_length(xml2::xml_find_all(node, ".//Label"), 0)
  item_transform(node)
}

test_that("images that are larger than the text frame are made smaller", {
  expect_equal(frame_scale(image_icml())[c(1, 4)], c(1, 1))
  expect_equal(frame_scale(image_icml(size = c(800, 200)))[c(1, 4)], c(0.5, 0.5))
  expect_equal(frame_scale(image_icml(size = c(200, 600)))[c(1, 4)], c(0.5, 0.5))
  # An image that has a scale already
  expect_equal(frame_scale(image_icml("0.5 0 0 0.5 150 -100", size = c(1600, 200))), c(0.25, 0, 0, 0.25, 150, -100))

  expect_equal(frame_scale(image_icml(size = c(800, 200)), fit_images = FALSE)[[1]], 1)
  # Rotated frames are not changed
  expect_equal(frame_scale(image_icml("0 1 -1 0 0 0", size = c(800, 200))), c(0, 1, -1, 0, 0, 0))
  expect_error(frame_scale(image_icml(), fit_images = "yes"), class = "rlang_error")
})

test_that("a width in percent is part of the width of the text frame", {
  expect_equal(frame_scale(image_icml(label = percent_label("50%")))[c(1, 4)], c(2 / 3, 2 / 3))
  expect_equal(frame_scale(image_icml(label = percent_label("50%")), fit_images = FALSE)[[1]], 2 / 3)
  expect_equal(frame_scale(image_icml(label = percent_label("200%")))[[1]], 4 / 3)
  expect_equal(frame_scale(image_icml(label = percent_label("150%"), size = c(300, 30)), fit_images = FALSE)[[1]], 2)
})

test_that("a width in percent without a text frame is a warning", {
  doc <- framed_idml()
  spreads <- doc$idml@contents$Spreads
  doc$idml@contents$Spreads <- lapply(spreads, function(x) {
    x <- xml2::read_xml(as.character(x))
    xml2::xml_remove(xml2::xml_find_all(x, "//TextFrame"))
    x
  })
  expect_null(story_text_size(doc$idml, doc$story))
  expect_warning(
    fit_content_images(read_icml(image_icml(label = percent_label("50%")))@contents$Stories[[1]], NULL, TRUE),
    "no text frame"
  )
})

test_that("story_text_size() uses columns, insets, and all frames", {
  doc <- framed_idml()
  expect_equal(story_text_size(doc$idml, doc$story), c(width = 400, height = 300))

  change <- function(xml, attrs = character()) {
    idml <- doc$idml
    for (part in names(idml@contents$Spreads)) {
      spread <- xml2::read_xml(as.character(idml@contents$Spreads[[part]]))
      frame <- xml2::xml_find_first(spread, sprintf("//TextFrame[@ParentStory = '%s']", doc$story))
      if (inherits(frame, "xml_missing")) next
      xml2::xml_remove(xml2::xml_find_all(frame, "./TextFramePreference"))
      xml2::xml_add_child(frame, xml2::read_xml(xml))
      idml@contents$Spreads[[part]] <- spread
    }
    story_text_size(idml, doc$story)
  }
  expect_equal(change('<TextFramePreference TextColumnCount="2" TextColumnGutter="20"/>')[["width"]], 190)
  expect_equal(
    change(paste0(
      '<TextFramePreference TextColumnCount="1"><Properties><InsetSpacing type="list">',
      paste0('<ListItem type="unit">', c(1, 2, 3, 4), "</ListItem>", collapse = ""),
      "</InsetSpacing></Properties></TextFramePreference>"
    )),
    c(width = 394, height = 296)
  )
  expect_equal(
    change('<TextFramePreference UseFixedColumnWidth="true" TextColumnFixedWidth="120" TextColumnCount="3"/>')[["width"]],
    120
  )

  # The narrowest and the highest frame of a thread
  page <- idml_get_pages(doc$idml, from = "document")$self[[1]]
  idml <- idml_add_text_frame(doc$idml, page, story = doc$story, bounds = c(350, 36, 700, 136))
  expect_equal(story_text_size(idml, doc$story), c(width = 100, height = 350))
})
