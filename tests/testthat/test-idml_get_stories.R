test_that("idml_get_stories() returns one row per story", {
  stories <- idml_get_stories(bundled_idml())

  expect_named(
    stories,
    c(
      "self", "file", "order", "story_title", "user_text", "is_endnote_story",
      "applied_toc_style", "n_paragraphs", "n_characters", "n_text_frames",
      "n_pages"
    )
  )
  expect_equal(nrow(stories), length(bundled_idml()@contents[["Stories"]]))
  expect_equal(stories$order, seq_len(nrow(stories)))
  expect_true(is.na(stories$story_title[[1]]))
  expect_true(is.na(stories$applied_toc_style[[1]]))
  items <- idml_get_page_items(bundled_idml())
  expect_equal(stories$n_text_frames, sum(items$parent_story %in% stories$self))
})

test_that("idml_get_stories() counts text and placed frames", {
  idml <- items_idml()
  story <- function(id, text) {
    xml2::read_xml(sprintf(
      '<idPkg:Story xmlns:idPkg="http://ns.adobe.com/AdobeInDesign/idml/1.0/packaging">
        <Story Self="%s" UserText="true" IsEndnoteStory="false" AppliedTOCStyle="n" StoryTitle="Title %s">
          <ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/P">
            <CharacterStyleRange AppliedCharacterStyle="CharacterStyle/C"><Content>%s</Content><Br/><Content>b</Content></CharacterStyleRange>
          </ParagraphStyleRange>
        </Story></idPkg:Story>',
      id, id, text
    ))
  }
  idml@contents[["Stories"]] <- list(
    Story_s2.xml = story("s9", "unplaced"),
    Story_s1.xml = story("s1", "hello")
  )

  stories <- idml_get_stories(idml)
  items <- idml_get_page_items(idml)

  expect_setequal(stories$self, c("s1", "s9"))
  s1 <- stories[stories$self == "s1", ]
  s2 <- stories[stories$self == "s9", ]

  expect_equal(s1$story_title, "Title s1")
  expect_equal(s1$n_paragraphs, 2L)
  expect_equal(s1$n_characters, 6L)
  expect_equal(s1$n_text_frames, sum(items$parent_story %in% "s1"))
  expect_gt(s1$n_text_frames, 0)
  expect_lte(s1$n_pages, s1$n_text_frames)
  expect_equal(s2$n_text_frames, 0L)
  expect_equal(s2$n_pages, 0L)
})

test_that("idml_get_stories() follows designmap.xml order", {
  idml <- bundled_idml()
  story <- idml@contents[["Stories"]][[1]]
  idml@contents[["Stories"]] <- list(Story_a.xml = story, Story_b.xml = story)
  idml@contents[["designmap.xml"]] <- xml2::read_xml('
    <Document xmlns:idPkg="http://ns.adobe.com/AdobeInDesign/idml/1.0/packaging">
      <idPkg:Story src="Stories/Story_b.xml"/>
      <idPkg:Story src="Stories/Story_a.xml"/>
    </Document>')

  expect_equal(idml_get_stories(idml)$file, c("Story_b.xml", "Story_a.xml"))
})

test_that("idml_get_stories() returns no rows without stories", {
  idml <- bundled_idml()
  idml@contents[["Stories"]] <- NULL

  expect_equal(nrow(idml_get_stories(idml)), 0)
})
