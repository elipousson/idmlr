test_that("idml_get_styles() returns one row per style in document order", {
  styles <- idml_get_styles(idml_with_styles(styles_xml))

  expect_s3_class(styles, "tbl_df")
  expect_equal(
    styles$self,
    c(
      "ParagraphStyle/$ID/[No paragraph style]", "ParagraphStyle/Body",
      "ParagraphStyle/Heads%3aH1", "ParagraphStyle/Heads%3aSub%3aH2",
      "ObjectStyle/Photo", "CellStyle/Body", "TOCStyle/Contents"
    )
  )
  expect_equal(
    styles$style_type,
    c(rep("paragraph", 4), "object", "cell", "toc")
  )
})

test_that("names are split from group paths, including nested groups", {
  styles <- idml_get_styles(idml_with_styles(styles_xml), type = "paragraph")

  expect_equal(styles$name, c("$ID/[No paragraph style]", "Body", "H1", "H2"))
  expect_equal(styles$group, c(NA, NA, "Heads", "Heads > Sub"))
})

test_that("based_on and is_default are populated", {
  styles <- idml_get_styles(idml_with_styles(styles_xml), type = "paragraph")

  expect_equal(
    styles$based_on,
    c(NA, "ParagraphStyle/$ID/[No paragraph style]", "ParagraphStyle/Body", NA)
  )
  expect_equal(styles$is_default, c(TRUE, FALSE, FALSE, FALSE))
})

test_that("attributes and simple properties become typed columns", {
  styles <- idml_get_styles(idml_with_styles(styles_xml), type = "paragraph")

  expect_equal(styles$point_size, c(12, 9.5, 24, NA))
  expect_equal(styles$ligatures, c(TRUE, NA, NA, NA))
  expect_equal(styles$applied_font, c(NA, "Source Serif", NA, NA))
  expect_equal(styles$leading, c("Auto", NA, NA, NA))
  expect_equal(styles$next_style[[2]], "ParagraphStyle/Body")
  expect_false("based_on" %in% names(styles$properties[[2]]))
})

test_that("list properties are kept in the properties list-column", {
  styles <- idml_get_styles(idml_with_styles(styles_xml), type = "paragraph")

  expect_equal(
    styles$properties[[2]]$tab_list,
    list(list(Alignment = "LeftAlign", Position = 36))
  )
  expect_equal(styles$properties[[1]], list())
})

test_that("option elements in object styles become prefixed columns", {
  styles <- idml_get_styles(idml_with_styles(styles_xml), type = "object")

  expect_equal(styles$text_frame_preference_vertical_justification, "CenterAlign")
  expect_equal(styles$text_frame_preference_text_column_count, 2)
  expect_equal(styles$based_on, "ObjectStyle/$ID/[None]")
})

test_that("repeated child elements are kept in properties", {
  styles <- idml_get_styles(idml_with_styles(styles_xml), type = "toc")

  expect_length(styles$properties[[1]]$toc_style_entry, 2)
  expect_equal(styles$properties[[1]]$toc_style_entry[[2]]$Level, "2")
})

test_that("cell styles keep their applied paragraph style", {
  styles <- idml_get_styles(idml_with_styles(styles_xml), type = "cell")

  expect_equal(styles$applied_paragraph_style, "ParagraphStyle/Body")
})

test_that("idml_get_styles() works on the bundled file", {
  styles <- idml_get_styles(bundled_idml())

  expect_equal(
    as.vector(table(styles$style_type)[c("paragraph", "character", "object", "table", "cell")]),
    c(13, 6, 5, 3, 2)
  )
  expect_true(all(c("style_type", "self", "name", "group", "based_on", "properties") %in% names(styles)))
  expect_false(anyDuplicated(styles$self) > 0)
})

test_that("types with no styles return an empty tibble and type is validated", {
  empty <- idml_with_styles("")

  expect_equal(nrow(idml_get_styles(empty)), 0)
  expect_error(idml_get_styles(bundled_idml(), type = "frame"), "type")
})
