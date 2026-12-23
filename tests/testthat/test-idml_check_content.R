status_of <- function(result, name) result$status[match(name, result$name)]

test_that("idml_check_content() finds styles that the template lacks", {
  result <- idml_check_content(bundled_idml(), icml_file())

  expect_named(result, c("style_type", "name", "status", "count", "self", "target"))
  expect_equal(status_of(result, c("Header1", "Paragraph", "Link")), c("missing", "defined", "missing"))
  expect_equal(result$count[result$name == "Paragraph"], 2)
  expect_equal(result$target[result$name == "Paragraph"], "ParagraphStyle/Paragraph")
  expect_true(is.na(result$target[result$name == "Header1"]))
  expect_false(any(grepl("$ID/", result$self, fixed = TRUE)))
})

test_that("idml_check_content() checks a style_map vector", {
  result <- idml_check_content(bundled_idml(), icml_file(), style_map = c(
    Header1 = "TableCaption", "CharacterStyle/Link" = "Nope",
    Haeder2 = "Paragraph", "ParagraphStyle/Other" = "Paragraph"
  ))

  expect_equal(
    status_of(result, c("Header1", "Paragraph", "Link", "Haeder2", "Other")),
    c("mapped", "defined", "missing_target", "unused", "unused")
  )
  expect_equal(result$target[result$name == "Header1"], "ParagraphStyle/TableCaption")
  expect_equal(result$style_type[result$status == "unused"], c(NA, "paragraph"))
})

test_that("idml_check_content() checks a style_map file", {
  skip_if_not_installed("yaml12")
  idml <- idml_add_styles(bundled_idml(), data.frame(
    style_type = "paragraph", name = "Heading 1", group = "Heads"
  ))
  file <- withr::local_tempfile(fileext = ".yml", lines = c(
    "idml-styles:",
    "  paragraph: {Header1: 'Heads:Heading 1', Pargraph: 'Heads:Heading 1'}",
    "  character: {Link: Nope}"
  ))

  result <- idml_check_content(idml, icml_file(), style_map = file)
  expect_equal(
    status_of(result, c("Header1", "Paragraph", "Link", "Pargraph")),
    c("mapped", "defined", "missing_target", "unused")
  )
  expect_equal(result$target[result$name == "Header1"], "ParagraphStyle/Heads%3aHeading 1")
})

test_that("missing styles are the ones idml_set_story() needs, also in footnotes", {
  file <- withr::local_tempfile(fileext = ".icml")
  footnote <- paste0(
    "<Content>Last</Content></CharacterStyleRange><CharacterStyleRange><Footnote>",
    '<ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/Note">',
    "<CharacterStyleRange><Content>N</Content></CharacterStyleRange></ParagraphStyleRange></Footnote>"
  )
  writeLines(sub("<Content>Last</Content>", footnote, readLines(icml_file()), fixed = TRUE), file)
  idml <- bundled_idml()

  result <- idml_check_content(idml, file)
  missing <- result$self[result$status == "missing"]
  expect_true("ParagraphStyle/Note" %in% missing)

  error <- expect_error(
    idml_set_story(idml, idml_get_stories(idml)$self[[1]], file, styles = "error")
  )
  for (self in missing) {
    expect_match(conditionMessage(error), self, fixed = TRUE)
  }
})

test_that("idml_check_content() checks its arguments", {
  expect_error(idml_check_content(bundled_idml(), "nope.icml"), "existing file")
  expect_error(idml_check_content(bundled_idml(), icml_file(), style_map = "nope.yml"), "existing YAML file")
})
