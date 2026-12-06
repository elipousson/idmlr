move_idml <- function() {
  idml <- idml_with_styles(styles_xml)
  idml@contents[["Stories"]] <- idml_with_story('
  <Story Self="s1">
    <ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/Heads%3aH1">
      <CharacterStyleRange AppliedCharacterStyle="CharacterStyle/$ID/[No character style]">
        <Content>Title</Content>
      </CharacterStyleRange>
    </ParagraphStyleRange>
  </Story>')@contents[["Stories"]]
  idml
}

para <- function(idml) idml_get_styles(idml, type = "paragraph")

test_that("a style can be moved into an existing group", {
  moved <- idml_move_styles(move_idml(), "ParagraphStyle/Body", "Heads")
  row <- para(moved)[para(moved)$self == "ParagraphStyle/Heads%3aBody", ]

  expect_equal(nrow(row), 1)
  expect_equal(row$group, "Heads")
  expect_equal(row$name, "Body")
  expect_false("ParagraphStyle/Body" %in% para(moved)$self)
  expect_equal(nrow(para(moved)), nrow(para(move_idml())))
})

test_that("references are updated, including for styles that are referred to", {
  moved <- idml_move_styles(move_idml(), "ParagraphStyle/Body", "Heads")
  styles <- para(moved)

  expect_equal(styles$next_style[styles$name == "Body"], "ParagraphStyle/Heads%3aBody")
  expect_equal(styles$based_on[styles$self == "ParagraphStyle/Heads%3aH1"], "ParagraphStyle/Heads%3aBody")
  deps <- idml_get_style_dependencies(moved)
  before <- idml_get_style_dependencies(move_idml())
  expect_equal(sum(!deps$target_defined), sum(!before$target_defined))

  moved <- idml_move_styles(move_idml(), "ParagraphStyle/Heads%3aH1", NA)
  expect_true("ParagraphStyle/H1" %in% idml_get_paragraphs(moved)$paragraph_style)
  expect_equal(idml_get_toc_styles(moved)$source_name[1], "H1")
})

test_that("new and nested groups are created", {
  moved <- idml_move_styles(
    move_idml(),
    c("ParagraphStyle/Body", "ObjectStyle/Photo"),
    c("Archive > Old", "Pictures")
  )

  paragraphs <- para(moved)
  expect_equal(paragraphs$group[paragraphs$name == "Body"], "Archive > Old")
  expect_equal(paragraphs$self[paragraphs$name == "Body"], "ParagraphStyle/Archive%3aOld%3aBody")

  objects <- idml_get_styles(moved, type = "object")
  expect_equal(objects$group[objects$name == "Photo"], "Pictures")

  doc <- moved@contents$Resources[["Styles.xml"]]
  groups <- xml2::xml_find_all(doc, "//ParagraphStyleGroup")
  expect_true("ParagraphStyleGroup/$ID/Archive" %in% xml2::xml_attr(groups, "Self"))
  expect_true("$ID/Archive:Old" %in% xml2::xml_attr(groups, "Name"))
})

test_that("moving to the same group changes nothing and the original is kept", {
  idml <- move_idml()
  same <- idml_move_styles(idml, "ParagraphStyle/Heads%3aH1", "Heads")
  expect_equal(idml_get_styles(same), idml_get_styles(idml))

  idml_move_styles(idml, "ParagraphStyle/Body", "Heads")
  expect_equal(para(idml)$self, para(move_idml())$self)
})

test_that("a moved idml can be written and read", {
  moved <- idml_move_styles(move_idml(), "ParagraphStyle/Body", "Archive")
  out <- withr::local_tempfile(fileext = ".idml")
  write_idml(moved, out)

  expect_equal(idml_get_styles(read_idml(out)), idml_get_styles(moved))
})

test_that("idml_move_styles() reports problems", {
  idml <- move_idml()

  expect_error(idml_move_styles(idml, "ParagraphStyle/Body", c("a", "b")), "length")
  expect_error(idml_move_styles(idml, "ParagraphStyle/Nope", "a"), "Nope")
  expect_error(idml_move_styles(idml, "ParagraphStyle/$ID/[No paragraph style]", "a"), "built-in")
  expect_error(idml_move_styles(idml, "TOCStyle/Contents", "a"), "TOC")
  expect_error(idml_move_styles(idml, "ParagraphStyle/Body", "a:b"), "group")
  expect_error(idml_move_styles(idml, "ParagraphStyle/Body", " "), "group")

  two <- idml_with_styles('<RootParagraphStyleGroup Self="u1">
    <ParagraphStyle Self="ParagraphStyle/A" Name="A"/>
    <ParagraphStyleGroup Self="ParagraphStyleGroup/$ID/G" Name="$ID/G">
      <ParagraphStyle Self="ParagraphStyle/G%3aA" Name="G:A"/>
    </ParagraphStyleGroup>
  </RootParagraphStyleGroup>')
  expect_error(idml_move_styles(two, "ParagraphStyle/A", "G"), "already used")
})
