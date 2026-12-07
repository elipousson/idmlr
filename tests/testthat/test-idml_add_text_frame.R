document_page <- function(idml) {
  pages <- idml_get_pages(idml)
  pages$self[pages$source == "document"][[1]]
}

test_that("idml_add_text_frame() adds a frame inside the margins and a new story", {
  idml <- bundled_idml()
  result <- idml_add_text_frame(idml, document_page(idml))

  items <- idml_get_page_items(result)
  frame <- items[items$source == "document", ]
  expect_equal(frame$item_type, "TextFrame")
  expect_equal(frame$page, document_page(idml))
  # 612 x 792 page with 36 pt margins
  expect_equal(c(frame$width, frame$height), c(540, 720))
  expect_equal(c(frame$left, frame$top), c(-270, -360))
  # The style of the parent page's primary text frame
  expect_equal(frame$applied_object_style, "ObjectStyle/Primary Text Frame")

  stories <- idml_get_stories(result)
  expect_equal(nrow(stories), nrow(idml_get_stories(idml)) + 1)
  new <- stories[nrow(stories), ]
  expect_equal(new$self, frame$parent_story)
  expect_equal(new$n_text_frames, 1)
  expect_equal(new$n_pages, 1)

  # Registered in the designmap
  designmap <- result@contents[["designmap.xml"]]
  expect_match(xml2::xml_attr(designmap, "StoryList"), new$self, fixed = TRUE)
  src <- xml2::xml_attr(xml2::xml_find_all(designmap, "/*/*[local-name() = 'Story']"), "src")
  expect_true(paste0("Stories/", new$file) %in% src)

  # The entry is written like InDesign's: no repeated namespace declaration
  # (InDesign did not find the story when it was there)
  file <- withr::local_tempfile(fileext = ".idml")
  write_idml(result, file)
  dir <- withr::local_tempdir()
  utils::unzip(file, "designmap.xml", exdir = dir)
  lines <- paste(readLines(file.path(dir, "designmap.xml"), warn = FALSE), collapse = "")
  entries <- regmatches(lines, gregexpr("<idPkg:Story [^>]*>", lines))[[1]]
  expect_length(entries, nrow(stories))
  expect_false(any(grepl("xmlns", entries)))

  # Ids stay unique, and the original is unchanged
  ids <- unlist(lapply(flatten_parts(result@contents), function(part) {
    if (inherits(part, "xml_document")) xml2::xml_text(xml2::xml_find_all(part, "//@Self"))
  }))
  expect_equal(anyDuplicated(ids), 0)
  expect_equal(nrow(idml_get_stories(idml)), nrow(stories) - 1)
})

test_that("idml_add_text_frame() takes bounds, style, and an unplaced story", {
  idml <- bundled_idml()
  page <- document_page(idml)

  result <- idml_add_text_frame(
    idml, page,
    bounds = c(100, 50, 300, 250),
    object_style = "ObjectStyle/$ID/[None]"
  )
  frame <- idml_get_page_items(result)
  frame <- frame[frame$source == "document", ]
  expect_equal(c(frame$width, frame$height), c(200, 200))
  expect_equal(c(frame$left, frame$top), c(-306 + 50, -396 + 100))
  expect_equal(frame$applied_object_style, "ObjectStyle/$ID/[None]")

  # A story that is not placed
  story <- frame$parent_story
  xml2::xml_remove(xml2::xml_find_all(result@contents$Spreads[[1]], "//TextFrame"))
  expect_equal(idml_get_stories(result)$n_text_frames[idml_get_stories(result)$self == story], 0)

  placed <- idml_add_text_frame(result, page, story = story)
  expect_equal(idml_get_page_items(placed)$parent_story[idml_get_page_items(placed)$source == "document"], story)
  expect_equal(nrow(idml_get_stories(placed)), nrow(idml_get_stories(result)))

  # A story that is already in a frame
  expect_error(
    idml_add_text_frame(bundled_idml(), page, story = idml_get_stories(bundled_idml())$self[[1]]),
    "already in a text frame"
  )
})

test_that("idml_add_text_frame() checks its arguments", {
  idml <- bundled_idml()
  page <- document_page(idml)
  parent <- idml_get_pages(idml)$self[idml_get_pages(idml)$source == "parent"][[1]]

  expect_error(idml_add_text_frame(idml, "nope"), "Can't find the document page")
  expect_error(idml_add_text_frame(idml, parent), "Can't find the document page")
  expect_error(idml_add_text_frame(idml, page, bounds = c(10, 10, 5, 50)), "four numbers")
  expect_error(idml_add_text_frame(idml, page, bounds = 1:3), "four numbers")
  expect_error(idml_add_text_frame(idml, page, object_style = "ObjectStyle/Nope"), "object style")
  expect_error(idml_add_text_frame(idml, page, layer = "nope"), "layer")
  expect_error(idml_add_text_frame(idml, page, story = "nope"), "Can't find the story")
})

test_that("a new frame can be filled with idml_set_story() and written", {
  idml <- bundled_idml()
  result <- idml_add_text_frame(idml, document_page(idml))
  story <- idml_get_stories(result)$self[[nrow(idml_get_stories(result))]]
  result <- idml_set_story(result, story, icml_file())

  file <- withr::local_tempfile(fileext = ".idml")
  write_idml(result, file)
  reread <- read_idml(file)

  items <- idml_get_page_items(reread)
  expect_equal(items$page[items$source == "document"], document_page(idml))
  paragraphs <- idml_get_paragraphs(reread, unit = "paragraph")
  expect_true("Title" %in% paragraphs$text[paragraphs$story == story])
})
