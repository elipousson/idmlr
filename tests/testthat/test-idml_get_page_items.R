items_for <- function(...) {
  items <- idml_get_page_items(items_idml(), ...)
  items[match(c("t1", "t2", "g1", "r1", "o1", "t3", "t4", "mt1"), items$self), ]
}

test_that("page items include groups and the items inside them", {
  items <- idml_get_page_items(items_idml(), from = "document")

  expect_s3_class(items, "tbl_df")
  expect_equal(items$self, c("t1", "t2", "g1", "r1", "o1", "t3", "t4"))
  expect_equal(
    items$item_type,
    c("TextFrame", "TextFrame", "Group", "Rectangle", "Oval", "TextFrame", "TextFrame")
  )
  expect_equal(items$group, c(NA, NA, NA, "g1", "g1", NA, NA))
  expect_equal(unique(items$source), "document")
  expect_equal(unique(items$spread), "sb")
})

test_that("positions are bounding boxes in spread coordinates", {
  items <- idml_get_page_items(items_idml(), from = "document")
  box <- function(self) as.list(items[items$self == self, c("top", "left", "bottom", "right", "width", "height")])

  expect_equal(box("t1"), list(top = -300, left = -500, bottom = -250, right = -400, width = 100, height = 50))
  # Group transform (10, 20) is applied after the rectangle's 2x scale
  expect_equal(box("r1")$left, 10)
  expect_equal(box("r1")$right, 30)
  expect_equal(box("r1")$top, 20)
  expect_equal(box("r1")$bottom, 40)
  expect_equal(box("o1")$left, 110)
  expect_equal(box("o1")$bottom, 150)
})

test_that("a group's position is the box around its items", {
  items <- idml_get_page_items(items_idml(), from = "document")
  group <- items[items$self == "g1", ]

  expect_equal(c(group$left, group$top, group$right, group$bottom), c(10, 20, 130, 150))
  expect_equal(c(group$width, group$height), c(120, 130))
})

test_that("items are assigned to the page they overlap most", {
  items <- idml_get_page_items(items_idml(), from = "document")
  page <- function(self) items$page[items$self == self]

  expect_equal(page("t1"), "p2")
  expect_equal(page("t2"), "p3")
  expect_equal(page("r1"), "p3")
  expect_equal(items$page_name[items$self == "t1"], "1")
  # t3 spans x from -50 to 50: half on each page, the first page wins the tie
  expect_equal(page("t3"), "p2")
  # t4 is on the pasteboard
  expect_true(is.na(page("t4")))
})

test_that("text frames have story and thread information", {
  items <- idml_get_page_items(items_idml(), from = "document")
  t1 <- items[items$self == "t1", ]
  t2 <- items[items$self == "t2", ]

  expect_equal(t1$parent_story, "s1")
  expect_true(is.na(t1$previous_text_frame))
  expect_equal(t1$next_text_frame, "t2")
  expect_equal(t2$previous_text_frame, "t1")
  expect_true(is.na(t2$next_text_frame))
  expect_true(is.na(items$parent_story[items$self == "r1"]))
})

test_that("item attributes are returned with types", {
  items <- idml_get_page_items(items_idml(), from = "document")
  t1 <- items[items$self == "t1", ]
  t2 <- items[items$self == "t2", ]

  expect_equal(t1$name, "Main")
  expect_equal(t1$applied_object_style, "ObjectStyle/Body")
  expect_equal(t1$fill_color, "Color/Black")
  expect_equal(t1$stroke_weight, 2)
  expect_equal(c(t1$locked, t2$locked), c(FALSE, TRUE))
  expect_equal(c(t1$visible, t2$visible), c(TRUE, FALSE))
  expect_equal(items$image_link[items$self == "r1"], "file:logo.png")
  expect_true(is.na(items$image_link[items$self == "t1"]))
})

test_that("items can come from parent pages, document spreads, or both", {
  idml <- items_idml()

  parent <- idml_get_page_items(idml, from = "parent")
  both <- idml_get_page_items(idml)

  expect_equal(parent$self, "mt1")
  expect_equal(parent$source, "parent")
  expect_equal(parent$page, "pa")
  expect_equal(nrow(both), 8)
  expect_error(idml_get_page_items(idml, from = "master"), "from")
})

test_that("text frames join to story text", {
  idml <- idml_with_story('<Story Self="s1"><ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/Body"><CharacterStyleRange AppliedCharacterStyle="CharacterStyle/Default"><Content>Hi</Content></CharacterStyleRange></ParagraphStyleRange></Story>')
  idml@contents[["Spreads"]] <- items_idml()@contents[["Spreads"]]
  idml@contents[["MasterSpreads"]] <- items_idml()@contents[["MasterSpreads"]]
  idml@contents[["designmap.xml"]] <- items_idml()@contents[["designmap.xml"]]

  items <- idml_get_page_items(idml, from = "document")
  text <- idml_get_paragraphs(idml)
  joined <- merge(items[items$item_type == "TextFrame", ], text, by.x = "parent_story", by.y = "story")

  expect_equal(joined$self, c("t1", "t2"))
  expect_equal(unique(joined$page_name), c("1", "2"))
  expect_equal(unique(joined$text), "Hi")
})

test_that("spreads with no items return an empty tibble", {
  idml <- bundled_idml()
  idml@contents[["Spreads"]] <- list()
  idml@contents[["MasterSpreads"]] <- list()

  expect_equal(nrow(idml_get_page_items(idml)), 0)
  expect_named(idml_get_page_items(idml), names(idmlr:::empty_page_items()))
})
