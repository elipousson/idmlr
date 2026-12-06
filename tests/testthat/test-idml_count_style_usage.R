usage_idml <- function() {
  styles <- paste0(styles_xml, '
    <RootCharacterStyleGroup Self="uc">
      <CharacterStyle Self="CharacterStyle/Default" Name="Default"/>
      <CharacterStyle Self="CharacterStyle/Bold" Name="Bold"/>
      <CharacterStyle Self="CharacterStyle/Unused" Name="Unused"/>
    </RootCharacterStyleGroup>
    <RootTableStyleGroup Self="ut">
      <TableStyle Self="TableStyle/Grid" Name="Grid"/>
      <TableStyle Self="TableStyle/Spare" Name="Spare"/>
    </RootTableStyleGroup>')
  story <- '
  <Story Self="s1">
    <ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/Body">
      <CharacterStyleRange AppliedCharacterStyle="CharacterStyle/Default">
        <Content>One </Content>
      </CharacterStyleRange>
      <CharacterStyleRange AppliedCharacterStyle="CharacterStyle/Bold">
        <Content>bold</Content><Br/>
      </CharacterStyleRange>
      <CharacterStyleRange AppliedCharacterStyle="CharacterStyle/Default">
        <Content>Two</Content><Br/>
      </CharacterStyleRange>
    </ParagraphStyleRange>
    <ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/Ghost">
      <CharacterStyleRange AppliedCharacterStyle="CharacterStyle/Default">
        <Content>Ghost text</Content>
      </CharacterStyleRange>
      <CharacterStyleRange AppliedCharacterStyle="CharacterStyle/Default">
        <Table Self="tb1" AppliedTableStyle="TableStyle/Grid">
          <Cell Name="0:0" AppliedCellStyle="CellStyle/Body">
            <ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/Body">
              <CharacterStyleRange AppliedCharacterStyle="CharacterStyle/Default"><Content>Cell</Content></CharacterStyleRange>
            </ParagraphStyleRange>
          </Cell>
          <Cell Name="1:0" AppliedCellStyle="CellStyle/Body"/>
        </Table>
      </CharacterStyleRange>
    </ParagraphStyleRange>
  </Story>'

  idml <- idml_with_styles(styles)
  story_doc <- idml_with_story(story)@contents[["Stories"]]
  idml@contents[["Stories"]] <- story_doc
  idml@contents[["Spreads"]] <- items_idml()@contents[["Spreads"]]
  idml@contents[["MasterSpreads"]] <- items_idml()@contents[["MasterSpreads"]]
  idml@contents[["designmap.xml"]] <- items_idml()@contents[["designmap.xml"]]

  idml
}

usage_row <- function(usage, self) usage[usage$self == self, ]

test_that("paragraph styles count paragraphs, stories, and characters", {
  usage <- idml_count_style_usage(usage_idml(), type = "paragraph")
  body <- usage_row(usage, "ParagraphStyle/Body")

  # Two paragraphs in the story plus one in the table cell
  expect_equal(body$count, 3)
  expect_equal(body$n_stories, 1)
  expect_equal(body$n_characters, nchar("One bold") + nchar("Two") + nchar("Cell"))
  expect_equal(usage_row(usage, "ParagraphStyle/Heads%3aH1")$count, 0)
})

test_that("styles that are applied but not defined are included", {
  usage <- idml_count_style_usage(usage_idml(), type = "paragraph")
  ghost <- usage_row(usage, "ParagraphStyle/Ghost")

  expect_equal(nrow(ghost), 1)
  expect_equal(ghost$count, 1)
  expect_false(ghost$defined)
  expect_true(is.na(ghost$name))
  expect_true(all(usage$defined[usage$self != "ParagraphStyle/Ghost"]))
})

test_that("character styles count text runs", {
  usage <- idml_count_style_usage(usage_idml(), type = "character")

  # Bold is used once; Unused never
  expect_equal(usage_row(usage, "CharacterStyle/Bold")$count, 1)
  expect_equal(usage_row(usage, "CharacterStyle/Bold")$n_characters, nchar("bold"))
  expect_equal(usage_row(usage, "CharacterStyle/Unused")$count, 0)
  expect_equal(usage_row(usage, "CharacterStyle/Unused")$n_stories, 0)
})

test_that("object styles count page items on spreads and parent pages", {
  usage <- idml_count_style_usage(usage_idml(), type = "object")

  # t1 uses ObjectStyle/Body, which is not defined in the styles
  expect_equal(usage_row(usage, "ObjectStyle/Body")$count, 1)
  expect_false(usage_row(usage, "ObjectStyle/Body")$defined)
  expect_equal(usage_row(usage, "ObjectStyle/Photo")$count, 0)
  expect_true(is.na(usage_row(usage, "ObjectStyle/Photo")$n_stories))
  expect_true(is.na(usage_row(usage, "ObjectStyle/Photo")$n_characters))
})

test_that("table and cell styles count tables and cells in stories", {
  usage <- idml_count_style_usage(usage_idml(), type = c("table", "cell"))

  expect_equal(usage_row(usage, "TableStyle/Grid")$count, 1)
  expect_equal(usage_row(usage, "TableStyle/Grid")$n_stories, 1)
  expect_equal(usage_row(usage, "TableStyle/Spare")$count, 0)
  expect_equal(usage_row(usage, "CellStyle/Body")$count, 2)
  expect_true(is.na(usage_row(usage, "CellStyle/Body")$n_characters))
})

test_that("styles other styles depend on are reported", {
  usage <- idml_count_style_usage(usage_idml(), type = "paragraph")

  # H1 is based on Body, and Body's next style is Body
  expect_equal(usage_row(usage, "ParagraphStyle/Body")$n_based_on, 1)
  expect_equal(usage_row(usage, "ParagraphStyle/Body")$n_next_style, 1)
  expect_equal(usage_row(usage, "ParagraphStyle/$ID/[No paragraph style]")$n_based_on, 1)
  expect_equal(usage_row(usage, "ParagraphStyle/Heads%3aH1")$n_based_on, 0)
})

test_that("all types are counted by default, with one row per style", {
  usage <- idml_count_style_usage(usage_idml())

  expect_s3_class(usage, "tbl_df")
  expect_setequal(unique(usage$style_type), c("paragraph", "character", "object", "table", "cell"))
  expect_false(anyDuplicated(usage$self) > 0)
  expect_named(
    usage,
    c(
      "style_type", "self", "name", "group", "is_default", "defined", "count",
      "n_stories", "n_characters", "n_based_on", "n_next_style",
      "n_referenced_by"
    )
  )
})

test_that("idml_count_style_usage() works on the bundled file and validates type", {
  usage <- idml_count_style_usage(bundled_idml())

  expect_equal(sum(usage$count[usage$style_type == "paragraph"]), 1)
  expect_true(all(usage$defined))
  expect_error(idml_count_style_usage(bundled_idml(), type = "toc"), "type")
})

test_that("an idml with no content returns zero counts", {
  idml <- bundled_idml()
  idml@contents[["Stories"]] <- list()
  idml@contents[["Spreads"]] <- list()
  idml@contents[["MasterSpreads"]] <- list()
  usage <- idml_count_style_usage(idml)

  expect_true(all(usage$count == 0))
})
