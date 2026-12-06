delete_idml <- function() {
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

test_that("deleted styles are removed and content gets the replacement", {
  deleted <- idml_delete_styles(delete_idml(), "ParagraphStyle/Heads%3aH1", replace_with = "ParagraphStyle/Body")
  styles <- idml_get_styles(deleted, type = "paragraph")

  expect_false("ParagraphStyle/Heads%3aH1" %in% styles$self)
  expect_equal(nrow(styles), nrow(idml_get_styles(delete_idml(), type = "paragraph")) - 1)
  expect_equal(idml_get_paragraphs(deleted)$paragraph_style, c("ParagraphStyle/Body", "ParagraphStyle/Body"))
  expect_equal(nrow(idml_get_toc_styles(deleted)), nrow(idml_get_toc_styles(delete_idml())) - 1)
  expect_false("Heads:H1" %in% idml_get_toc_styles(deleted)$source_name)
})

test_that("the default replacement is the built-in style of the type", {
  deleted <- idml_delete_styles(delete_idml(), "ParagraphStyle/Body")
  none <- "ParagraphStyle/$ID/[No paragraph style]"

  expect_equal(idml_get_paragraphs(deleted)$paragraph_style[2], none)
  deps <- idml_get_style_dependencies(deleted)
  expect_false("ParagraphStyle/Body" %in% deps$target)
  # Cell styles that applied the style use the replacement
  expect_equal(deps$target[deps$source == "CellStyle/Body" & deps$relation == "applied_paragraph_style"], none)
  # Styles based on the deleted style are based on its parent
  expect_equal(deps$target[deps$source == "ParagraphStyle/Heads%3aH1" & deps$relation == "based_on"], none)
})

test_that("styles based on several deleted styles use the first remaining parent", {
  deleted <- idml_delete_styles(
    delete_idml(),
    c("ParagraphStyle/Body", "ParagraphStyle/Heads%3aH1")
  )
  deps <- idml_get_style_dependencies(deleted)

  expect_false(any(c("ParagraphStyle/Body", "ParagraphStyle/Heads%3aH1") %in% deps$target))
  expect_false(any(c("ParagraphStyle/Body", "ParagraphStyle/Heads%3aH1") %in% idml_get_styles(deleted)$self))
})

test_that("other styles and the original are unchanged, and the result can be written", {
  idml <- idml_with_styles(paste0(styles_xml, '<RootObjectStyleGroup Self="u9">
    <ObjectStyle Self="ObjectStyle/$ID/[None]" Name="$ID/[None]"/>
  </RootObjectStyleGroup>'))
  before <- idml_get_styles(idml)
  deleted <- idml_delete_styles(idml, "ObjectStyle/Photo", replace_with = "ObjectStyle/$ID/[None]")

  expect_equal(idml_get_styles(idml), before)
  expect_equal(
    idml_get_styles(deleted)$self,
    setdiff(before$self, "ObjectStyle/Photo")
  )

  out <- withr::local_tempfile(fileext = ".idml")
  write_idml(deleted, out)
  expect_equal(idml_get_styles(read_idml(out)), idml_get_styles(deleted))
})

test_that("idml_delete_styles() reports problems", {
  idml <- delete_idml()

  expect_error(idml_delete_styles(idml, "ParagraphStyle/Nope"), "Nope")
  expect_error(idml_delete_styles(idml, "ParagraphStyle/$ID/[No paragraph style]"), "built-in")
  expect_error(idml_delete_styles(idml, c("ParagraphStyle/Body", "ParagraphStyle/Body")), "repeat")
  expect_error(idml_delete_styles(idml, "ParagraphStyle/Body", "ParagraphStyle/Nope"), "Nope")
  expect_error(idml_delete_styles(idml, "ParagraphStyle/Body", "ParagraphStyle/Body"), "deleted")
  expect_error(idml_delete_styles(idml, "ParagraphStyle/Body", "ObjectStyle/Photo"), "same type")
  expect_error(idml_delete_styles(idml, "ParagraphStyle/Body", c("a", "b")), "length")
  # No default cell style is defined in the fixture
  expect_error(idml_delete_styles(idml, "CellStyle/Body"), "replace_with")
})
