story_xml <- '
<Story Self="u1">
  <ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/Heading">
    <CharacterStyleRange AppliedCharacterStyle="CharacterStyle/Default">
      <Content>Title</Content><Br/>
    </CharacterStyleRange>
  </ParagraphStyleRange>
  <ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/Body">
    <CharacterStyleRange AppliedCharacterStyle="CharacterStyle/Default">
      <Content>One plain, </Content>
    </CharacterStyleRange>
    <CharacterStyleRange AppliedCharacterStyle="CharacterStyle/Bold">
      <Content>one bold.</Content><Br/>
    </CharacterStyleRange>
    <CharacterStyleRange AppliedCharacterStyle="CharacterStyle/Default">
      <Br/>
      <Content>After an empty paragraph.</Content>
    </CharacterStyleRange>
  </ParagraphStyleRange>
  <ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/Body">
    <CharacterStyleRange AppliedCharacterStyle="CharacterStyle/Default">
      <Table Self="t1">
        <Cell Name="0:0" AppliedCellStyle="CellStyle/Cell">
          <ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/TableHeader">
            <CharacterStyleRange AppliedCharacterStyle="CharacterStyle/Default">
              <Content>Head</Content>
            </CharacterStyleRange>
          </ParagraphStyleRange>
        </Cell>
        <Cell Name="0:1" AppliedCellStyle="CellStyle/Cell">
          <ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/TableBody">
            <CharacterStyleRange AppliedCharacterStyle="CharacterStyle/Default">
              <Content>Cell</Content>
            </CharacterStyleRange>
          </ParagraphStyleRange>
        </Cell>
      </Table>
    </CharacterStyleRange>
  </ParagraphStyleRange>
</Story>'

test_that("idml_get_paragraphs() returns one row per character run", {
  runs <- idml_get_paragraphs(idml_with_story(story_xml))

  expect_named(
    runs,
    c("story", "table", "cell", "paragraph", "paragraph_style", "character_style", "text")
  )
  body <- runs[is.na(runs$table), ]
  expect_equal(
    body$text,
    c("Title", "One plain, ", "one bold.", "", "After an empty paragraph.")
  )
  expect_equal(body$paragraph, c(1, 2, 2, 3, 4))
  expect_equal(
    body$character_style,
    paste0("CharacterStyle/", c("Default", "Default", "Bold", "Default", "Default"))
  )
})

test_that("Br elements, not style ranges, define paragraphs", {
  paras <- idml_get_paragraphs(idml_with_story(story_xml), unit = "paragraph")
  body <- paras[is.na(paras$table), ]

  expect_equal(
    body$text,
    c("Title", "One plain, one bold.", "", "After an empty paragraph.")
  )
  expect_equal(
    body$paragraph_style,
    paste0("ParagraphStyle/", c("Heading", "Body", "Body", "Body"))
  )
  expect_false("character_style" %in% names(paras))
})

test_that("table text is labelled with its table and cell", {
  runs <- idml_get_paragraphs(idml_with_story(story_xml))
  cells <- runs[!is.na(runs$table), ]

  expect_equal(cells$table, c("t1", "t1"))
  expect_equal(cells$cell, c("0:0", "0:1"))
  expect_equal(cells$text, c("Head", "Cell"))
  expect_equal(cells$paragraph, c(1, 1))
  expect_equal(cells$paragraph_style, c("ParagraphStyle/TableHeader", "ParagraphStyle/TableBody"))
})

test_that("empty ranges are kept as empty paragraphs", {
  runs <- idml_get_paragraphs(bundled_idml())

  expect_equal(nrow(runs), 1)
  expect_equal(runs$text, "")
  expect_equal(runs$paragraph_style, "ParagraphStyle/$ID/NormalParagraphStyle")
})

test_that("idml_get_paragraphs() handles an idml with no stories", {
  idml <- bundled_idml()
  idml@contents[["Stories"]] <- list()

  expect_equal(nrow(idml_get_paragraphs(idml)), 0)
  expect_equal(nrow(idml_get_paragraphs(idml, unit = "paragraph")), 0)
})

test_that("idml_get_paragraphs() validates unit", {
  expect_error(idml_get_paragraphs(bundled_idml(), unit = "word"), "unit")
})

test_that("page number markers and text variables produce runs", {
  xml <- '
  <Story Self="u2">
    <ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/Page Numbers">
      <CharacterStyleRange AppliedCharacterStyle="CharacterStyle/Default">
        <Content><?ACE 18?></Content>
      </CharacterStyleRange>
    </ParagraphStyleRange>
    <ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/Header">
      <CharacterStyleRange AppliedCharacterStyle="CharacterStyle/Default">
        <TextVariableInstance Self="v1" Name="Running Header" ResultText="Chapter One"/>
      </CharacterStyleRange>
    </ParagraphStyleRange>
  </Story>'
  runs <- idml_get_paragraphs(idml_with_story(xml))

  expect_equal(runs$paragraph_style, c("ParagraphStyle/Page Numbers", "ParagraphStyle/Header"))
  expect_equal(runs$text, c("", "Chapter One"))
})

test_that("content followed by a Br does not add an extra run", {
  xml <- '
  <Story Self="u3">
    <ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/Body">
      <CharacterStyleRange AppliedCharacterStyle="CharacterStyle/Default">
        <Content>One</Content><Br/>
      </CharacterStyleRange>
    </ParagraphStyleRange>
  </Story>'
  runs <- idml_get_paragraphs(idml_with_story(xml))

  expect_equal(runs$text, "One")
})

test_that("a range with only formatting properties is an empty paragraph", {
  xml <- '
  <Story Self="u4">
    <ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/Body">
      <CharacterStyleRange AppliedCharacterStyle="CharacterStyle/Default">
        <Properties><AppliedFont type="string">Caslon</AppliedFont></Properties>
      </CharacterStyleRange>
    </ParagraphStyleRange>
  </Story>'
  runs <- idml_get_paragraphs(idml_with_story(xml))

  expect_equal(nrow(runs), 1)
  expect_equal(runs$text, "")
})
