group_idml <- function() {
  idml <- idml_with_styles(styles_xml)
  idml@contents[["Stories"]] <- idml_with_story('
  <Story Self="s1">
    <ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/Heads%3aSub%3aH2">
      <CharacterStyleRange AppliedCharacterStyle="CharacterStyle/$ID/[No character style]">
        <Content>Title</Content>
      </CharacterStyleRange>
    </ParagraphStyleRange>
  </Story>')@contents[["Stories"]]
  idml
}

test_that("renaming a group renames the styles in it and in nested groups", {
  renamed <- idml_rename_style_groups(group_idml(), "Heads", "Headings")
  styles <- idml_get_styles(renamed, type = "paragraph")

  expect_equal(
    sort(styles$self[!styles$is_default & styles$name != "Body"]),
    c("ParagraphStyle/Headings%3aH1", "ParagraphStyle/Headings%3aSub%3aH2")
  )
  expect_equal(styles$group[styles$name == "H2"], "Headings > Sub")
  expect_equal(idml_get_paragraphs(renamed)$paragraph_style, "ParagraphStyle/Headings%3aSub%3aH2")
  expect_equal(idml_get_toc_styles(renamed)$source_name[1], "Headings:H1")

  deps <- idml_get_style_dependencies(renamed)
  expect_false(any(grepl("Heads%3a", deps$target)))
  expect_equal(styles$based_on[styles$name == "H1"], "ParagraphStyle/Body")
})

test_that("a nested group can be renamed on its own", {
  renamed <- idml_rename_style_groups(group_idml(), "Heads > Sub", "Deep")
  styles <- idml_get_styles(renamed, type = "paragraph")

  expect_equal(styles$self[styles$name == "H2"], "ParagraphStyle/Heads%3aDeep%3aH2")
  expect_equal(styles$self[styles$name == "H1"], "ParagraphStyle/Heads%3aH1")

  doc <- renamed@contents$Resources[["Styles.xml"]]
  expect_true("$ID/Heads:Deep" %in% xml2::xml_attr(xml2::xml_find_all(doc, "//ParagraphStyleGroup"), "Name"))
})

test_that("the original is unchanged and the result can be written", {
  idml <- group_idml()
  before <- idml_get_styles(idml)
  renamed <- idml_rename_style_groups(idml, "Heads", "Headings")
  expect_equal(idml_get_styles(idml), before)

  out <- withr::local_tempfile(fileext = ".idml")
  write_idml(renamed, out)
  expect_equal(idml_get_styles(read_idml(out)), idml_get_styles(renamed))
})

test_that("idml_rename_style_groups() reports problems", {
  idml <- group_idml()

  expect_error(idml_rename_style_groups(idml, "Nope", "x"), "Nope")
  expect_error(idml_rename_style_groups(idml, "Heads", "a:b"), "to")
  expect_error(idml_rename_style_groups(idml, "Heads", ""), "to")
  expect_error(idml_rename_style_groups(idml, "Heads", "Heads"), "already exists")
  expect_error(idml_rename_style_groups(idml, "Heads", "x", type = "character"), "Heads")
})
