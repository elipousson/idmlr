rename_idml <- function() {
  idml <- idml_with_styles(styles_xml)
  idml@contents[["Stories"]] <- idml_with_story('
  <Story Self="s1">
    <ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/Heads%3aH1">
      <CharacterStyleRange AppliedCharacterStyle="CharacterStyle/$ID/[No character style]">
        <Content>Title</Content><Br/>
      </CharacterStyleRange>
    </ParagraphStyleRange>
    <ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/Body">
      <CharacterStyleRange AppliedCharacterStyle="CharacterStyle/$ID/[No character style]">
        <Content>Text</Content>
      </CharacterStyleRange>
    </ParagraphStyleRange>
  </Story>')@contents[["Stories"]]
  idml
}

test_that("renaming changes name and self and keeps the group", {
  renamed <- idml_rename_styles(rename_idml(), "ParagraphStyle/Heads%3aH1", "Title")
  styles <- idml_get_styles(renamed, type = "paragraph")
  row <- styles[styles$name == "Title", ]

  expect_equal(row$self, "ParagraphStyle/Heads%3aTitle")
  expect_equal(row$group, "Heads")
  expect_false("ParagraphStyle/Heads%3aH1" %in% styles$self)
  expect_equal(nrow(styles), nrow(idml_get_styles(rename_idml(), type = "paragraph")))
})

test_that("references in styles, stories and TOC entries are updated", {
  renamed <- idml_rename_styles(rename_idml(), "ParagraphStyle/Heads%3aH1", "Title")

  deps <- idml_get_style_dependencies(renamed)
  expect_false("ParagraphStyle/Heads%3aH1" %in% deps$target)
  expect_equal(
    sort(deps$target[!deps$target_defined]),
    sort(idml_get_style_dependencies(rename_idml())$target[!idml_get_style_dependencies(rename_idml())$target_defined])
  )

  paragraphs <- idml_get_paragraphs(renamed)
  expect_true("ParagraphStyle/Heads%3aTitle" %in% paragraphs$paragraph_style)
  expect_false("ParagraphStyle/Heads%3aH1" %in% paragraphs$paragraph_style)

  toc <- idml_get_toc_styles(renamed)
  expect_equal(toc$source_name[1], "Heads:Title")
})

test_that("styles that are the target of references can be renamed", {
  renamed <- idml_rename_styles(rename_idml(), "ParagraphStyle/Body", "Body text")
  styles <- idml_get_styles(renamed, type = "paragraph")

  expect_equal(styles$next_style[styles$name == "Body text"], "ParagraphStyle/Body text")
  expect_equal(styles$based_on[styles$name == "Heads:H1" | styles$self == "ParagraphStyle/Heads%3aH1"], "ParagraphStyle/Body text")
  expect_equal(
    idml_get_style_dependencies(renamed)$target[idml_get_style_dependencies(renamed)$source == "CellStyle/Body"],
    "ParagraphStyle/Body text"
  )
  expect_equal(sum(idml_count_style_usage(renamed, type = "paragraph")$count[
    idml_count_style_usage(renamed, type = "paragraph")$self == "ParagraphStyle/Body text"
  ]), 1)
})

test_that("several styles can be renamed and the original is unchanged", {
  idml <- rename_idml()
  before <- idml_get_styles(idml)
  renamed <- idml_rename_styles(
    idml,
    c("ParagraphStyle/Body", "ObjectStyle/Photo", "CellStyle/Body"),
    c("Copy", "Picture", "Copy cell")
  )

  expect_equal(idml_get_styles(idml), before)
  expect_true(all(c("ParagraphStyle/Copy", "ObjectStyle/Picture", "CellStyle/Copy cell") %in% idml_get_styles(renamed)$self))
  expect_equal(
    sum(!idml_get_style_dependencies(renamed)$target_defined),
    sum(!idml_get_style_dependencies(idml)$target_defined)
  )
})

test_that("a renamed idml can be written and read", {
  renamed <- idml_rename_styles(rename_idml(), "ParagraphStyle/Body", "Copy")
  out <- withr::local_tempfile(fileext = ".idml")
  write_idml(renamed, out)

  expect_equal(idml_get_styles(read_idml(out)), idml_get_styles(renamed))
})

test_that("idml_rename_styles() reports problems", {
  idml <- rename_idml()

  expect_error(idml_rename_styles(idml, "ParagraphStyle/Body", c("a", "b")), "same length")
  expect_error(idml_rename_styles(idml, "ParagraphStyle/Nope", "a"), "Nope")
  expect_error(idml_rename_styles(idml, "ParagraphStyle/$ID/[No paragraph style]", "a"), "built-in")
  expect_error(idml_rename_styles(idml, "ParagraphStyle/Body", "A:B"), "no")
  expect_error(idml_rename_styles(idml, "ParagraphStyle/Body", ""), "non-empty")
  expect_error(idml_rename_styles(idml, c("ParagraphStyle/Body", "ParagraphStyle/Body"), c("a", "b")), "repeat")
  expect_error(idml_rename_styles(idml, "CellStyle/Body", "Photo"), NA)
  expect_error(
    idml_rename_styles(idml, "ParagraphStyle/Heads%3aH1", "Sub%3aH2x"),
    "no"
  )
  expect_error(
    idml_rename_styles(idml, c("ParagraphStyle/Body", "CellStyle/Body"), c("Same", "Same")),
    NA
  )
  two <- idml_with_styles('<RootParagraphStyleGroup Self="u1">
    <ParagraphStyle Self="ParagraphStyle/A" Name="A"/>
    <ParagraphStyle Self="ParagraphStyle/B" Name="B"/>
  </RootParagraphStyleGroup>')
  expect_error(idml_rename_styles(two, "ParagraphStyle/A", "B"), "already used")
  expect_error(
    idml_rename_styles(two, c("ParagraphStyle/A", "ParagraphStyle/B"), c("C", "C")),
    "already used"
  )
})
