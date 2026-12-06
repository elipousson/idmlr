add_idml <- function() idml_with_styles(styles_xml)

test_that("a style is added with properties, group and base style", {
  added <- idml_add_styles(
    add_idml(),
    data.frame(
      style_type = "paragraph",
      name = "Caption",
      group = "Heads",
      based_on = "ParagraphStyle/Body",
      point_size = 8,
      applied_font = "Source Sans"
    )
  )
  styles <- idml_get_styles(added, type = "paragraph")
  row <- styles[styles$name == "Caption", ]

  expect_equal(nrow(styles), nrow(idml_get_styles(add_idml(), type = "paragraph")) + 1)
  expect_equal(row$self, "ParagraphStyle/Heads%3aCaption")
  expect_equal(row$group, "Heads")
  expect_equal(row$based_on, "ParagraphStyle/Body")
  expect_equal(row$point_size, 8)
  expect_equal(row$applied_font, "Source Sans")
  expect_false(row$is_default)
})

test_that("new styles are based on the default style and groups are created", {
  added <- idml_add_styles(
    add_idml(),
    data.frame(
      style_type = c("paragraph", "paragraph"),
      name = c("Note", "Deep"),
      group = c(NA, "New > Inner")
    )
  )
  styles <- idml_get_styles(added, type = "paragraph")

  expect_equal(styles$based_on[styles$name == "Note"], "ParagraphStyle/$ID/[No paragraph style]")
  expect_equal(styles$self[styles$name == "Deep"], "ParagraphStyle/New%3aInner%3aDeep")
  expect_equal(styles$group[styles$name == "Deep"], "New > Inner")
  expect_true(all(idml_get_style_dependencies(added)$target_defined[
    idml_get_style_dependencies(added)$source %in% styles$self[styles$name %in% c("Note", "Deep")]
  ]))
})

test_that("several types can be added at once, with options of object styles", {
  added <- idml_add_styles(
    add_idml(),
    data.frame(
      style_type = c("object", "cell"),
      name = c("Box", "Cell"),
      text_frame_preference_text_column_count = c(2, NA)
    )
  )

  objects <- idml_get_styles(added, type = "object")
  expect_equal(objects$text_frame_preference_text_column_count[objects$name == "Box"], 2)
  expect_true("CellStyle/Cell" %in% idml_get_styles(added, type = "cell")$self)
})

test_that("added styles can be used by other functions and written", {
  added <- idml_add_styles(
    add_idml(),
    data.frame(style_type = "paragraph", name = "Caption", point_size = 8)
  )
  usage <- idml_count_style_usage(added, type = "paragraph")
  expect_equal(usage$count[which(usage$name == "Caption")], 0)

  out <- withr::local_tempfile(fileext = ".idml")
  write_idml(added, out)
  expect_equal(idml_get_styles(read_idml(out)), idml_get_styles(added))

  # The original is unchanged
  expect_false("Caption" %in% idml_get_styles(add_idml())$name)
})

test_that("idml_add_styles() reports problems", {
  idml <- add_idml()
  new <- function(...) data.frame(style_type = "paragraph", name = "X", ...)

  expect_error(idml_add_styles(idml, data.frame(name = "X")), "style_type")
  expect_error(idml_add_styles(idml, data.frame(style_type = "toc", name = "X")), "style_type")
  expect_error(idml_add_styles(idml, data.frame(style_type = "paragraph", name = "A:B")), "name")
  expect_error(idml_add_styles(idml, new(group = "a:b")), "group")
  expect_error(idml_add_styles(idml, data.frame(style_type = "paragraph", name = "Body")), "already exist")
  expect_error(
    idml_add_styles(idml, data.frame(style_type = c("paragraph", "paragraph"), name = c("Y", "Y"))),
    "already exist"
  )
  expect_error(idml_add_styles(idml, new(not_a_property = 1)), "not_a_property")
})
