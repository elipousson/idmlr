# The pandoc writer and Quarto format in inst/quarto

extension_dir <- function() {
  system.file("quarto/_extensions/idml", package = "idmlr", mustWork = TRUE)
}

skip_if_no_pandoc <- function() {
  skip_on_cran()
  skip_if(!nzchar(Sys.which("pandoc")), "pandoc is not available")
  version <- sub("^pandoc(\\.exe)? ", "", system2("pandoc", "--version", stdout = TRUE)[[1]])
  skip_if(numeric_version(version, strict = FALSE) < "3.0", "pandoc is older than 3.0")
}

styled_icml <- function(lines, env = parent.frame()) {
  md <- withr::local_tempfile(lines = lines, fileext = ".md", .local_envir = env)
  icml <- withr::local_tempfile(fileext = ".icml", .local_envir = env)
  writer <- file.path(extension_dir(), "icml-styles.lua")
  log <- suppressWarnings(system2(
    "pandoc",
    shQuote(c("-f", "markdown", "-s", "-t", writer, md, "-o", icml)),
    stdout = TRUE, stderr = TRUE
  ))
  list(file = icml, log = paste(log, collapse = "\n"), status = attr(log, "status") %||% 0L)
}

style_names <- function(icml, type) {
  idml_get_styles(read_icml(icml), type = type)$name
}

test_that("the writer changes nothing without idml-styles", {
  skip_if_no_pandoc()
  md <- c("# One", "", "Some **bold** text and a [link](https://example.com).")
  source <- withr::local_tempfile(lines = md, fileext = ".md")

  expect_identical(
    readLines(styled_icml(md)$file),
    system2("pandoc", c("-f", "markdown", "-s", "-t", "icml", shQuote(source)), stdout = TRUE)
  )
})

test_that("the writer renames definitions and references", {
  skip_if_no_pandoc()
  icml <- styled_icml(c(
    "---",
    "idml-styles:",
    "  paragraph:",
    "    Header1: 'Heads:Heading 1'",
    "    'Body Text > Paragraph': Body & Text",
    "  character:",
    "    Bold: Strong",
    "  table:",
    "    Table: Grid",
    "  cell:",
    "    Cell: Grid cell",
    "---",
    "",
    "# One",
    "",
    "::: {custom-style='Body Text'}",
    "Some **bold** text.",
    ":::",
    "",
    "| A |",
    "|---|",
    "| 1 |"
  ))$file

  content <- read_icml(icml)
  paragraph <- idml_get_styles(content, type = "paragraph")
  expect_true(all(c("ParagraphStyle/Heads%3aHeading 1", "ParagraphStyle/Body & Text") %in% paragraph$self))
  expect_true(all(c("Heads:Heading 1", "Body & Text") %in% xml2::xml_attr(
    xml2::xml_find_all(idml_get_xml(content, "Resources/Styles.xml"), "//ParagraphStyle"), "Name"
  )))
  expect_false(any(c("Header1", "Body Text > Paragraph") %in% paragraph$name))
  expect_true("Strong" %in% style_names(icml, "character"))
  expect_true("Grid" %in% style_names(icml, "table"))
  expect_true("Grid cell" %in% style_names(icml, "cell"))

  usage <- idml_count_style_usage(content)
  expect_true(all(usage$defined | usage$is_default))
})

test_that("styles that become the same style are defined once", {
  skip_if_no_pandoc()
  icml <- styled_icml(c(
    "---",
    "idml-styles:",
    "  paragraph:",
    "    Header1: Paragraph",
    "    'BulList > first': Bullets",
    "    BulList: Bullets",
    "---",
    "",
    "# One", "", "Text.", "", "- a", "- b"
  ))$file

  styles <- idml_get_xml(read_icml(icml), "Resources/Styles.xml")
  names <- xml2::xml_attr(xml2::xml_find_all(styles, "//ParagraphStyle"), "Name")
  expect_equal(sum(names == "Paragraph"), 1)
  expect_equal(sum(names == "Bullets"), 1)

  # Paragraph keeps its own definition, not that of Header1
  paragraph <- xml2::xml_find_first(styles, "//ParagraphStyle[@Name = 'Paragraph']")
  expect_identical(xml2::xml_attr(paragraph, "PointSize"), NA_character_)
})

test_that("two styles can swap names", {
  skip_if_no_pandoc()
  icml <- styled_icml(c(
    "---",
    "idml-styles: {paragraph: {Header1: Header2, Header2: Header1}}",
    "---",
    "",
    "# One", "", "## Two"
  ))$file

  story <- read_icml(icml)@contents$Stories[[1]]
  expect_equal(
    xml2::xml_attr(xml2::xml_find_all(story, "//ParagraphStyleRange"), "AppliedParagraphStyle"),
    c("ParagraphStyle/Header2", "ParagraphStyle/Header1")
  )
})

test_that("idml-styles that can't be used are errors", {
  skip_if_no_pandoc()
  bad_type <- styled_icml(c("---", "idml-styles: {paragraphs: {Header1: A}}", "---", "", "x"))
  expect_true(bad_type$status != 0)
  expect_match(bad_type$log, '"paragraphs" is not a type of style', fixed = TRUE)

  bad_name <- styled_icml(c("---", "idml-styles: {paragraph: {Header1: [A, B]}}", "---", "", "x"))
  expect_true(bad_name$status != 0)
  expect_match(bad_name$log, "must be a style name", fixed = TRUE)
})

test_that("backticks keep Markdown characters in a style name", {
  skip_if_no_pandoc()
  icml <- styled_icml(c("---", "idml-styles: {paragraph: {Header1: '`Note -- *small*`'}}", "---", "", "# x"))$file
  expect_true("Note -- *small*" %in% style_names(icml, "paragraph"))
})

test_that("renamed content fits a template without a style_map", {
  skip_if_no_pandoc()
  idml <- idml_add_styles(bundled_idml(), data.frame(
    style_type = "paragraph", name = "Heading 1", group = "Heads"
  ))
  icml <- styled_icml(c(
    "---",
    "idml-styles: {paragraph: {Header1: 'Heads:Heading 1'}}",
    "---",
    "",
    "# One", "", "Text."
  ))$file

  story <- idml_get_stories(idml)$self[[1]]
  new <- idml_set_story(idml, story, icml, styles = "error")
  expect_equal(
    idml_get_styles(new, type = "paragraph")$self,
    idml_get_styles(idml, type = "paragraph")$self
  )
  used <- idml_get_paragraphs(new)
  expect_true("ParagraphStyle/Heads%3aHeading 1" %in% unlist(used))
})

test_that("the writer and style_map give the same result from one file", {
  skip_if_no_pandoc()
  skip_if_not_installed("yaml12")
  idml <- idml_add_styles(bundled_idml(), data.frame(
    style_type = c("paragraph", "paragraph", "character"),
    name = c("Heading 1", "Body Text", "Strong"), group = c("Heads", NA, NA)
  ))
  story <- idml_get_stories(idml)$self[[1]]
  yaml <- c(
    "idml-styles:",
    "  paragraph:",
    "    Header1: 'Heads:Heading 1'",
    "    'Body Text > Paragraph': '`Body Text`'",
    "  character: {Bold: Strong}"
  )
  md <- c("# One", "", "::: {custom-style='Body Text'}", "Some **bold** text.", ":::")

  file <- withr::local_tempfile(lines = yaml, fileext = ".yml")
  mapped <- idml_set_story(idml, story, styled_icml(md)$file, style_map = file, styles = "error")
  written <- idml_set_story(
    idml, story, styled_icml(c("---", yaml, "---", "", md))$file, styles = "error"
  )
  expect_equal(idml_get_paragraphs(mapped), idml_get_paragraphs(written))
})

test_that("the Quarto format renders a complete ICML file", {
  skip_on_cran()
  skip_if(!nzchar(Sys.which("quarto")), "quarto is not available")

  dir <- withr::local_tempdir()
  dir.create(file.path(dir, "_extensions"))
  file.copy(extension_dir(), file.path(dir, "_extensions"), recursive = TRUE)
  writeLines(
    c(
      "---",
      "format:",
      "  idml-icml:",
      "    idml-styles: {paragraph: {Header1: 'Heads:Heading 1'}}",
      "---",
      "",
      "# One", "", "A [link](https://example.com) and `a_b*c*`."
    ),
    file.path(dir, "doc.qmd")
  )
  withr::with_dir(dir, system2("quarto", c("render", "doc.qmd"), stdout = TRUE, stderr = TRUE))

  content <- read_icml(file.path(dir, "doc.icml"))
  expect_true("ParagraphStyle/Heads%3aHeading 1" %in% idml_get_styles(content, type = "paragraph")$self)
  usage <- idml_count_style_usage(content)
  expect_true(all(usage$defined | usage$is_default))
  expect_length(xml2::xml_find_all(idml_get_xml(content, "designmap.xml"), "//Hyperlink"), 1)
  expect_match(
    paste(xml2::xml_text(xml2::xml_find_all(content@contents$Stories[[1]], "//Content")), collapse = ""),
    "a_b*c*", fixed = TRUE
  )
})
