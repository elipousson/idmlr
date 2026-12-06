dependencies_idml <- function() {
  idml_with_styles(paste0(
    styles_xml,
    '
<RootCharacterStyleGroup Self="u4">
  <CharacterStyle Self="CharacterStyle/Bold" Name="Bold" FillColor="Color/Red"/>
</RootCharacterStyleGroup>
<RootTableStyleGroup Self="u5">
  <TableStyle Self="TableStyle/Grid" Name="Grid" BodyRegionCellStyle="CellStyle/Body" HeaderRegionCellStyle="CellStyle/Missing"/>
</RootTableStyleGroup>'
  ))
}

dependency_row <- function(x, source, relation) {
  x[x$source == source & x$relation == relation, ]
}

test_that("idml_get_style_dependencies() finds references between styles", {
  deps <- idml_get_style_dependencies(dependencies_idml())

  expect_s3_class(deps, "tbl_df")
  expect_named(
    deps,
    c(
      "source_type", "source", "source_name", "relation", "target_type",
      "target", "target_defined"
    )
  )

  row <- dependency_row(deps, "ParagraphStyle/Heads%3aH1", "based_on")
  expect_equal(row$target, "ParagraphStyle/Body")
  expect_equal(row$target_type, "paragraph")
  expect_equal(row$source_name, "Heads:H1")

  # Built-in base styles are stored without the type prefix
  row <- dependency_row(deps, "ParagraphStyle/Body", "based_on")
  expect_equal(row$target, "ParagraphStyle/$ID/[No paragraph style]")
  expect_true(row$target_defined)

  expect_equal(dependency_row(deps, "ParagraphStyle/Body", "next_style")$target, "ParagraphStyle/Body")
  expect_equal(dependency_row(deps, "CellStyle/Body", "applied_paragraph_style")$source_type, "cell")
  expect_equal(dependency_row(deps, "CharacterStyle/Bold", "fill_color")$target_type, "color")
})

test_that("references to resources that are not defined are marked", {
  deps <- idml_get_style_dependencies(dependencies_idml())

  expect_false(dependency_row(deps, "TableStyle/Grid", "header_region_cell_style")$target_defined)
  expect_true(dependency_row(deps, "TableStyle/Grid", "body_region_cell_style")$target_defined)
  expect_false(dependency_row(deps, "CharacterStyle/Bold", "fill_color")$target_defined)
  expect_false(any(grepl("Self", deps$relation)))
})

test_that("type limits the styles whose references are returned", {
  deps <- idml_get_style_dependencies(dependencies_idml(), type = "cell")

  expect_true(all(deps$source_type == "cell"))
  expect_gt(nrow(deps), 0)
  expect_error(idml_get_style_dependencies(dependencies_idml(), type = "nope"))
})

test_that("idml_get_style_dependencies() works on the bundled file", {
  deps <- idml_get_style_dependencies(bundled_idml())

  expect_s3_class(deps, "tbl_df")
  expect_true("based_on" %in% deps$relation)
  expect_true(all(deps$target_defined))
  expect_false(anyDuplicated(deps) > 0)
})

test_that("idml_count_style_usage() counts references from other styles", {
  usage <- idml_count_style_usage(dependencies_idml())
  referenced <- function(self) usage$n_referenced_by[usage$self == self]

  # The cell style Body is used by the table style; paragraph style Body by H1 and the cell style
  expect_equal(referenced("ParagraphStyle/Heads%3aH1"), 0)
  expect_equal(referenced("CellStyle/Body"), 1)
  expect_gte(referenced("ParagraphStyle/Body"), 2)
})
