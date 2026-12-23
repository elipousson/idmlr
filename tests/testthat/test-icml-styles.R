# The pandoc writer in inst/pandoc

skip_if_no_pandoc <- function() {
  skip_on_cran()
  skip_if(!nzchar(Sys.which("pandoc")), "pandoc is not available")
  version <- sub("^pandoc(\\.exe)? ", "", system2("pandoc", "--version", stdout = TRUE)[[1]])
  skip_if(numeric_version(version, strict = FALSE) < "3.0", "pandoc is older than 3.0")
}

styled_icml <- function(lines, from = "markdown", env = parent.frame()) {
  md <- withr::local_tempfile(lines = lines, fileext = ".md", .local_envir = env)
  icml <- withr::local_tempfile(fileext = ".icml", .local_envir = env)
  writer <- system.file("pandoc/icml-styles.lua", package = "idmlr", mustWork = TRUE)
  log <- suppressWarnings(system2(
    "pandoc",
    shQuote(c("-f", from, "-s", "-t", writer, md, "-o", icml)),
    stdout = TRUE, stderr = TRUE
  ))
  list(file = icml, log = paste(log, collapse = "\n"), status = attr(log, "status") %||% 0L)
}

style_names <- function(icml, type) {
  idml_get_styles(read_icml(icml), type = type)$name
}

test_that("the writer can give the same ICML as pandoc", {
  skip_if_no_pandoc()
  md <- c(
    "---", "idml-pandoc-names: standard", "---", "",
    "# One", "", "Some **bold** text and a [link](https://example.com).", "",
    "- a", "- b", "", "| A | B |", "|--:|---|", "| 1 | 2 |"
  )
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
    "    'NumList': Bullets",
    "    BulList: Bullets",
    "---",
    "",
    "# One", "", "Text.", "", "- a", "- b", "", "1. a"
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

test_that("an idml-pandoc-names that is not known is an error", {
  skip_if_no_pandoc()
  result <- styled_icml(c("---", "idml-pandoc-names: other", "---", "", "x"))
  expect_true(result$status != 0)
  expect_match(result$log, 'must be "simple" or "standard"', fixed = TRUE)
})

table_story <- function(html) {
  story <- read_icml(styled_icml(html, from = "html")$file)@contents$Stories[[1]]
  xml2::xml_find_all(story, "//Table")
}
cell_values <- function(table, attr) {
  cells <- xml2::xml_find_all(table, "./Cell")
  stats::setNames(xml2::xml_attr(cells, attr), xml2::xml_attr(cells, "Name"))
}

test_that("the writer keeps merged cells and header and footer rows", {
  skip_if_no_pandoc()
  table <- table_story(c(
    "<table><thead><tr><th rowspan='2'>H1</th><th colspan='2'>H2</th></tr>",
    "<tr><th>H3</th><th>H4</th></tr></thead>",
    "<tbody><tr><td rowspan='2'>a</td><td>b</td><td>c</td></tr><tr><td>d</td><td>e</td></tr></tbody>",
    "<tbody><tr><td colspan='3'>wide</td></tr></tbody>",
    "<tfoot><tr><td>f</td><td>g</td><td>h</td></tr></tfoot></table>"
  ))[[1]]

  expect_equal(
    xml2::xml_attrs(table)[c("HeaderRowCount", "BodyRowCount", "FooterRowCount", "ColumnCount")],
    c(HeaderRowCount = "2", BodyRowCount = "3", FooterRowCount = "1", ColumnCount = "3")
  )
  expect_equal(
    names(cell_values(table, "Name")),
    c("0:0", "1:0", "1:1", "2:1", "0:2", "1:2", "2:2", "1:3", "2:3", "0:4", "0:5", "1:5", "2:5")
  )
  expect_equal(cell_values(table, "RowSpan")[c("0:0", "0:2", "1:2")], c("0:0" = "2", "0:2" = "2", "1:2" = NA))
  expect_equal(cell_values(table, "ColumnSpan")[c("1:0", "0:4")], c("1:0" = "2", "0:4" = "3"))
  expect_equal(
    unname(cell_values(table, "AppliedCellStyle")[c("0:0", "2:1", "0:2", "0:5")]),
    paste0("CellStyle/", c("TableHeader", "TableHeader", "Cell", "TableFooter"))
  )

  # No text is lost, and both header rows have the header style
  text <- xml2::xml_find_all(table, ".//Content")
  expect_equal(xml2::xml_text(text), c("H1", "H2", "H3", "H4", "a", "b", "c", "d", "e", "wide", "f", "g", "h"))
  header <- xml2::xml_find_all(table, "./Cell[@AppliedCellStyle = 'CellStyle/TableHeader']/ParagraphStyleRange")
  expect_equal(unique(xml2::xml_attr(header, "AppliedParagraphStyle")), "ParagraphStyle/TableHeader")
})

test_that("the writer keeps tables in cells and custom styles of cells", {
  skip_if_no_pandoc()
  tables <- table_story(c(
    "<table custom-style='Budget'><tr><td colspan='2'><table><tr><td colspan='2'>x</td></tr><tr><td>y</td><td>z</td></tr></table></td></tr>",
    "<tr><td>a</td><td custom-style='Sums:Total'>b</td></tr></table>"
  ))
  expect_equal(
    xml2::xml_attr(tables, "AppliedTableStyle"),
    c("TableStyle/Budget", "TableStyle/Table")
  )
  expect_equal(names(cell_values(tables[[1]], "Name")), c("0:0", "0:1", "1:1"))
  expect_equal(names(cell_values(tables[[2]], "Name")), c("0:0", "0:1", "1:1"))
  expect_equal(cell_values(tables[[1]], "AppliedCellStyle")[["1:1"]], "CellStyle/Sums%3aTotal")
})

test_that("a first header row without text does not move the cells", {
  skip_if_no_pandoc()
  table <- table_story(c(
    "<table><thead><tr><th></th><th></th></tr></thead>",
    "<tbody><tr><td>a</td><td>b</td></tr><tr><td colspan='2'>c</td></tr></tbody></table>"
  ))[[1]]
  cells <- cell_values(table, "ColumnSpan")
  wide <- names(cells)[!is.na(cells)]
  expect_equal(xml2::xml_text(xml2::xml_find_first(table, sprintf("./Cell[@Name = '%s']//Content", wide))), "c")
})

test_that("all styles that the writer uses are defined", {
  skip_if_no_pandoc()
  icml <- styled_icml(c(
    "<table custom-style='Budget'><thead><tr><th>A</th></tr></thead>",
    "<tbody><tr><td custom-style='Total'>1</td></tr></tbody><tfoot><tr><td>2</td></tr></tfoot></table>",
    "<ul><li>a</li><li>b</li></ul>"
  ), from = "html")$file
  usage <- idml_count_style_usage(read_icml(icml))
  expect_true(all(usage$defined | usage$is_default))

  idml <- bundled_idml()
  story <- idml_get_stories(idml)$self[[1]]
  result <- suppressMessages(idml_set_story(idml, story, icml))
  expect_true(all(c("Budget", "Total", "TableFooter") %in% idml_get_styles(result, type = c("table", "cell"))$name))
})
