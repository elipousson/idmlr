test_that("idml_use_quarto() copies the extension", {
  dir <- withr::local_tempdir()
  path <- idml_use_quarto(dir)
  expect_setequal(
    list.files(path),
    c("_extension.yml", "body.icml", "floats.lua", "icml-styles.lua", "writer.lua")
  )

  writeLines("changed", file.path(path, "writer.lua"))
  expect_error(idml_use_quarto(dir), "already in")
  expect_equal(readLines(file.path(path, "writer.lua")), "changed")
  idml_use_quarto(dir, overwrite = TRUE)
  expect_true(length(readLines(file.path(path, "writer.lua"))) > 1)

  expect_error(idml_use_quarto(file.path(dir, "missing")), "existing folder")
})

test_that("the Quarto format keeps captions, attributes, and tables", {
  skip_on_cran()
  skip_if(!nzchar(Sys.which("quarto")), "quarto is not available")

  dir <- withr::local_tempdir()
  idml_use_quarto(dir)
  file.copy(png_file(), file.path(dir, "a.png"))
  writeLines(c(
    "---", "title: 'A & \"B\"'", "format: idml-icml",
    "idml-styles: {paragraph: {Header1: 'Heads:Heading 1'}}", "---", "",
    "# One", "", "See @fig-a and @tbl-a.", "",
    "![Cap *text*](a.png){#fig-a width=50% fig-align='right' fig-alt='Alt'}", "",
    "::: {layout-ncol=2}", "![Left](a.png)", "", "![Right](a.png)", ":::", "",
    "::: {#fig-both layout-ncol=2}", "![A](a.png){#fig-both-1}", "", "![B](a.png){#fig-both-2}", "", "Both", ":::", "",
    "| A | B |", "|--:|---|", "| 1 | 2 |", "", ": Numbers {#tbl-a}", "",
    "- x", "- y"
  ), file.path(dir, "doc.qmd"))
  log <- withr::with_dir(dir, suppressWarnings(
    system2("quarto", c("render", "doc.qmd"), stdout = TRUE, stderr = TRUE)
  ))
  icml <- file.path(dir, "doc.icml")
  expect_true(file.exists(icml), info = paste(log, collapse = "\n"))
  expect_false(any(grepl("does not currently support|No renderer", log)))

  content <- read_icml(icml)
  story <- content@contents$Stories[[1]]
  expect_equal(xml2::xml_attr(xml2::xml_find_first(story, "//Story"), "StoryTitle"), "A & \u201cB\u201d")

  ranges <- xml2::xml_find_all(story, "//ParagraphStyleRange")
  # Text in one string per paragraph
  text <- vapply(ranges, function(x) paste(xml2::xml_text(xml2::xml_find_all(x, ".//Content")), collapse = ""), "")
  style <- sub("ParagraphStyle/", "", xml2::xml_attr(ranges, "AppliedParagraphStyle"))
  space <- function(x) gsub("\u00a0", " ", x)
  expect_equal(
    space(text[style == "Caption"]),
    c("Figure 1: Cap text", "Left", "Right", "(a) A", "(b) B", "Figure 2: Both")
  )
  expect_equal(space(text[style == "TableCaption"]), "Table 1: Numbers")
  expect_true("Heads%3aHeading 1" %in% style)
  expect_equal(sum(style == "BulList"), 2)

  frames <- xml2::xml_find_all(story, "//Rectangle")
  expect_length(frames, 5)
  expect_equal(alt_text(frames[1]), "Alt")
  expect_equal(xml2::xml_attr(xml2::xml_find_first(frames[[1]], ".//KeyValuePair"), "Value"), "50%")
  expect_equal(xml2::xml_attr(ranges[style == "Figure"], "Justification")[[1]], "RightAlign")

  # Each cross-reference has a place to link to, once
  destinations <- xml2::xml_attr(xml2::xml_find_all(story, "//HyperlinkTextDestination"), "Self")
  expect_equal(anyDuplicated(destinations), 0)
  expect_true(all(paste0("HyperlinkTextDestination/#", c("fig-a", "tbl-a", "fig-both")) %in% destinations))

  usage <- idml_count_style_usage(content)
  expect_true(all(usage$defined | usage$is_default))
})
