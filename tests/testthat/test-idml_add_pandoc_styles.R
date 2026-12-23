test_that("idml_add_pandoc_styles() adds the styles a template lacks", {
  idml <- bundled_idml()
  result <- suppressMessages(idml_add_pandoc_styles(idml, pandoc_names = "standard"))

  types <- c("paragraph", "character", "table", "cell")
  before <- idml_get_styles(idml, type = types)
  after <- idml_get_styles(result, type = types)
  expect_true(all(before$self %in% after$self))
  expect_true(all(c(
    "ParagraphStyle/Header1", "ParagraphStyle/BulList > first",
    "ParagraphStyle/Footnote > Paragraph", "CharacterStyle/Link"
  ) %in% after$self))
  expect_equal(anyDuplicated(after$self), 0)

  # The template's own styles stay as they are
  explicit <- function(x) {
    x <- idml_get_style_properties(x)
    x[x$self %in% before$self, c("self", "property", "value")]
  }
  expect_equal(explicit(result), explicit(idml))

  # Nothing to add the second time
  expect_equal(idml_get_styles(idml_add_pandoc_styles(result, pandoc_names = "standard")), idml_get_styles(result))
})

test_that("the added styles are based on each other", {
  idml <- suppressMessages(idml_add_pandoc_styles(bundled_idml(), pandoc_names = "standard"))
  styles <- idml_get_styles(idml, type = c("paragraph", "character"))
  based_on <- stats::setNames(styles$based_on, styles$name)

  expect_equal(
    unname(based_on[c(
      "BulList > first", "BulList > first > Paragraph", "BulList > BulList > BulList",
      "NumList > BulList", "BulList > NumList", "Blockquote > Blockquote > Paragraph",
      "BulList > subParagraph > Paragraph", "Footnote > Paragraph",
      "TablePar > TableHeader > Paragraph"
    )]),
    paste0("ParagraphStyle/", c(
      "BulList", "BulList > Paragraph", "BulList > BulList",
      "BulList", "NumList", "Blockquote > Paragraph",
      "Paragraph", "Paragraph", "TablePar > TableHeader"
    ))
  )
  expect_equal(based_on[["Bold Code"]], "CharacterStyle/Code")
  expect_true(all(styles$based_on[!grepl("$ID/", styles$based_on, fixed = TRUE)] %in% c(styles$self, NA)))

  # A change to a list style reaches the nested ones, which keep their indent
  bullets <- styles[styles$style_type == "paragraph" & styles$name == "BulList", ]
  bullets$point_size <- 17
  resolved <- idml_get_style_properties(idml_update_styles(idml, bullets), values = "resolved")
  value <- function(name, property) {
    resolved$value[resolved$self == paste0("ParagraphStyle/", name) & resolved$property == property]
  }
  expect_equal(as.numeric(value("BulList > BulList > first", "point_size")), 17)
  expect_equal(as.numeric(value("NumList > BulList", "point_size")), 17)
  expect_equal(as.numeric(value("BulList > BulList > first", "left_indent")), 10)
})

test_that("a template with the pandoc styles works as a reference document", {
  reference <- suppressMessages(idml_add_pandoc_styles(bundled_idml(), pandoc_names = "standard"))
  heading <- idml_get_styles(reference, type = "paragraph")
  heading <- heading[heading$name == "Header1", ]
  heading$point_size <- 21
  reference <- idml_update_styles(reference, heading)

  file <- withr::local_tempfile(fileext = ".idml")
  write_idml(reference, file)
  reference <- read_idml(file)

  expect_setequal(idml_check_content(reference, icml_file())$status, "defined")
  story <- idml_get_stories(reference)$self[[1]]
  result <- idml_set_story(reference, story, icml_file(), styles = "error")
  styles <- idml_get_styles(result, type = "paragraph")
  expect_equal(styles$point_size[styles$name == "Header1"], 21)
})

test_that("the pandoc styles have the names that pandoc writes", {
  skip_on_cran()
  skip_if(!nzchar(Sys.which("pandoc")), "pandoc is not available")

  md <- withr::local_tempfile(fileext = ".md", lines = c(
    "# One", "", "Some **bold**, *it*, `code`, and a [link](https://example.com).[^1]", "",
    "[^1]: Note.", "", "- a", "- b", "    1. c", "    2. d", "", "> Quote", "",
    "| A | B |", "|--:|---|", "| 1 | 2 |", "", ": Caption", "", "```", "code", "```"
  ))
  icml <- withr::local_tempfile(fileext = ".icml")
  system2("pandoc", shQuote(c("-f", "markdown", "-s", "-t", "icml", md, "-o", icml)))

  reference <- suppressMessages(idml_add_pandoc_styles(bundled_idml(), pandoc_names = "standard"))
  check <- idml_check_content(reference, icml)
  expect_equal(check$name[check$status != "defined"], character())
})

test_that("the simple styles are fewer, with cell styles", {
  idml <- idml_delete_styles(bundled_idml(), "TableStyle/Table")
  simple <- suppressMessages(idml_add_pandoc_styles(idml))
  styles <- idml_get_styles(simple, type = c("paragraph", "cell", "table"))

  added <- setdiff(styles$name, idml_get_styles(idml, type = "paragraph")$name)
  expect_equal(grep("first|Align$|TablePar >", added, value = TRUE), character())
  expect_true(all(c(
    "ParagraphStyle/TableHeader", "CellStyle/TableHeader", "CellStyle/TableFooter"
  ) %in% styles$self))
  based_on <- stats::setNames(styles$based_on, styles$self)
  expect_equal(based_on[["ParagraphStyle/TableHeader"]], "ParagraphStyle/TablePar")
  expect_equal(based_on[["CellStyle/TableHeader"]], "CellStyle/Cell")

  doc <- idml_get_xml(simple, "Resources/Styles.xml")
  header <- xml2::xml_find_first(doc, "//CellStyle[@Name = 'TableHeader']")
  expect_equal(xml2::xml_attr(header, "AppliedParagraphStyle"), "ParagraphStyle/TableHeader")
  table <- xml2::xml_find_first(doc, "//TableStyle[@Name = 'Table']")
  expect_equal(xml2::xml_attr(table, "HeaderRegionCellStyle"), "CellStyle/TableHeader")

  expect_error(idml_add_pandoc_styles(idml, pandoc_names = "other"), class = "rlang_error")
})

test_that("the simple styles fit the writer and simplified ICML", {
  skip_on_cran()
  skip_if(!nzchar(Sys.which("pandoc")), "pandoc is not available")

  md <- withr::local_tempfile(fileext = ".md", lines = c(
    "# One", "", "- a", "- b", "    1. c", "    2. d", "", "text", "", "3. x", "4. y", "",
    "| A | B |", "|--:|---|", "| 1 | 2 |", "", ": Caption"
  ))
  convert <- function(writer) {
    icml <- withr::local_tempfile(fileext = ".icml", .local_envir = parent.frame())
    system2("pandoc", shQuote(c("-f", "markdown", "-s", "-t", writer, md, "-o", icml)))
    icml
  }
  standard <- convert("icml")
  simple <- convert(system.file("pandoc/icml-styles.lua", package = "idmlr"))

  reference <- suppressMessages(idml_add_pandoc_styles(bundled_idml()))
  expect_setequal(idml_check_content(reference, simple)$status, "defined")
  expect_setequal(idml_check_content(reference, standard, pandoc_names = "simple")$status, "defined")
  expect_true("missing" %in% idml_check_content(reference, standard)$status)

  # The two rule sets give the same story
  story <- idml_get_stories(reference)$self[[1]]
  set <- function(content, ...) {
    idml_get_xml(idml_set_story(reference, story, content, styles = "error", ...), "Stories")[[1]]
  }
  expect_identical(
    as.character(set(standard, pandoc_names = "simple")),
    as.character(set(simple))
  )
  expect_identical(as.character(set(simple, pandoc_names = "simple")), as.character(set(simple)))
})
