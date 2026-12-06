update_idml <- function() idml_with_styles(styles_xml)

style_row <- function(idml, self) {
  styles <- idml_get_styles(idml)
  styles[styles$self == self, ]
}

test_that("changed values are written and other styles are unchanged", {
  idml <- update_idml()
  styles <- idml_get_styles(idml, type = "paragraph")
  styles$point_size[styles$name == "Body"] <- 11

  updated <- idml_update_styles(idml, styles)

  expect_equal(style_row(updated, "ParagraphStyle/Body")$point_size, 11)
  expect_equal(style_row(updated, "ParagraphStyle/Heads%3aH1")$point_size, 24)
  # The input is not changed
  expect_equal(style_row(idml, "ParagraphStyle/Body")$point_size, 9.5)
  expect_equal(
    as.character(updated@contents$Resources[["Styles.xml"]]) == as.character(idml@contents$Resources[["Styles.xml"]]),
    FALSE
  )
})

test_that("only the self column and changed columns are needed", {
  updated <- idml_update_styles(
    update_idml(),
    data.frame(self = "ParagraphStyle/Body", leading = 14, applied_font = "Other")
  )
  row <- style_row(updated, "ParagraphStyle/Body")

  expect_equal(row$leading, "14")
  expect_equal(row$applied_font, "Other")

  # Leading was an enumeration ("Auto") only on another style, a number is a unit
  node <- xml2::xml_find_first(
    updated@contents$Resources[["Styles.xml"]],
    "//ParagraphStyle[@Self='ParagraphStyle/Body']/Properties/Leading"
  )
  expect_equal(xml2::xml_attr(node, "type"), "unit")
})

test_that("NA removes a property and properties can be added like their peers", {
  updated <- idml_update_styles(
    update_idml(),
    data.frame(
      self = c("ParagraphStyle/Body", "ParagraphStyle/Heads%3aH1"),
      point_size = c(NA, 24),
      ligatures = c(NA, FALSE),
      leading = c(NA, "Auto")
    )
  )

  expect_true(is.na(style_row(updated, "ParagraphStyle/Body")$point_size))
  h1 <- style_row(updated, "ParagraphStyle/Heads%3aH1")
  expect_false(h1$ligatures)
  expect_equal(h1$leading, "Auto")
})

test_that("options of object styles and based_on can be updated", {
  updated <- idml_update_styles(
    update_idml(),
    data.frame(
      self = c("ObjectStyle/Photo", "ParagraphStyle/Heads%3aH1"),
      text_frame_preference_text_column_count = c(3, NA),
      based_on = c(NA, "ParagraphStyle/$ID/[No paragraph style]")
    )
  )

  expect_equal(style_row(updated, "ObjectStyle/Photo")$text_frame_preference_text_column_count, 3)
  expect_equal(
    style_row(updated, "ParagraphStyle/Heads%3aH1")$based_on,
    "ParagraphStyle/$ID/[No paragraph style]"
  )
})

test_that("round trip through write_idml() keeps the update", {
  updated <- idml_update_styles(
    update_idml(),
    data.frame(self = "ParagraphStyle/Body", point_size = 12)
  )
  out <- withr::local_tempfile(fileext = ".idml")
  write_idml(updated, out)

  expect_equal(style_row(read_idml(out), "ParagraphStyle/Body")$point_size, 12)
})

test_that("idml_update_styles() reports problems", {
  idml <- update_idml()

  expect_error(idml_update_styles(idml, data.frame(x = 1)), "self")
  expect_error(idml_update_styles(idml, data.frame(self = "nope")), "nope")
  expect_error(
    idml_update_styles(idml, data.frame(self = c("ObjectStyle/Photo", "ObjectStyle/Photo"))),
    "one row"
  )
  expect_error(
    idml_update_styles(idml, data.frame(self = "ParagraphStyle/Body", name = "New")),
    "name"
  )
  expect_error(
    idml_update_styles(idml, data.frame(self = "ParagraphStyle/Body", not_a_property = 1)),
    "not_a_property"
  )
  expect_error(
    idml_update_styles(idml, data.frame(self = "ParagraphStyle/Body", tab_list = I(list(1)))),
    "list"
  )
})

test_that("no changes leave the styles the same", {
  idml <- update_idml()
  updated <- idml_update_styles(idml, idml_get_styles(idml))

  expect_equal(idml_get_styles(updated), idml_get_styles(idml))
})
