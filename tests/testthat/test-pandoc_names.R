test_that("simplify_style_name() leaves out what InDesign does not need", {
  names <- c(
    "Header1", "BulList > first", "BulList > NumList > first", "BulList > first > Paragraph",
    "NumList > first > beginsWith-5", "NumList > beginsWith-5 > lowerAlpha",
    "TablePar > LeftAlign", "TablePar > TableHeader > RightAlign", "TablePar > TableHeader > Paragraph",
    "TablePar > CenterAlign > BulList > first", "TablePar > RightAlign > TablePar",
    "Box > TablePar > TableHeader", "first > Paragraph", "TableHeader"
  )
  simple <- simplify_style_name(names)
  expect_equal(simple$name, c(
    "Header1", "BulList", "BulList > NumList", "BulList > Paragraph",
    "NumList", "NumList > lowerAlpha",
    "TablePar", "TableHeader", "TableHeader",
    "TablePar > BulList", "TablePar",
    "Box > TableHeader", "first > Paragraph", "TableHeader"
  ))
  expect_equal(simple$alignment[7:11], c("LeftAlign", "RightAlign", NA, "CenterAlign", "RightAlign"))
  expect_equal(simplify_style_name(simple$name)$name, simple$name)
})

test_that("pandoc_names = \"simple\" changes the content before the style_map", {
  icml <- withr::local_tempfile(fileext = ".icml", lines = c(
    '<Document DOMVersion="8.0" Self="doc">',
    '<RootParagraphStyleGroup Self="p">',
    '<ParagraphStyle Self="ParagraphStyle/BulList &gt; first" Name="BulList &gt; first"/>',
    '<ParagraphStyle Self="ParagraphStyle/TablePar &gt; TableHeader &gt; RightAlign" Name="TablePar &gt; TableHeader &gt; RightAlign" FontStyle="Bold" Justification="RightAlign"/>',
    "</RootParagraphStyleGroup>",
    '<RootCellStyleGroup Self="c"><CellStyle Self="CellStyle/Cell" Name="Cell"/></RootCellStyleGroup>',
    '<Story Self="s">',
    '<ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/BulList &gt; first" NumberingContinue="false">',
    "<CharacterStyleRange><Content>one</Content></CharacterStyleRange></ParagraphStyleRange>",
    '<Table HeaderRowCount="1" BodyRowCount="1" ColumnCount="1">',
    '<Cell Name="0:0" AppliedCellStyle="CellStyle/Cell">',
    '<ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/TablePar &gt; TableHeader &gt; RightAlign">',
    "<CharacterStyleRange><Content>A</Content></CharacterStyleRange></ParagraphStyleRange></Cell>",
    '<Cell Name="0:1" AppliedCellStyle="CellStyle/Cell"/>',
    "</Table></Story></Document>"
  ))
  content <- read_icml(icml)
  before <- as.character(content@contents$Stories[[1]])

  idml <- idml_add_styles(bundled_idml(), data.frame(style_type = "paragraph", name = "Bullets"))
  story <- idml_get_stories(idml)$self[[1]]
  result <- suppressMessages(idml_set_story(
    idml, story, content,
    style_map = c(BulList = "Bullets"), pandoc_names = "simple"
  ))

  doc <- result@contents$Stories[[find_story_part(result, story)]]
  ranges <- xml2::xml_find_all(doc, "//ParagraphStyleRange")
  expect_equal(xml2::xml_attr(ranges, "AppliedParagraphStyle"), paste0("ParagraphStyle/", c("Bullets", "TableHeader")))
  expect_equal(xml2::xml_attr(ranges, "Justification"), c(NA, "RightAlign"))
  expect_equal(xml2::xml_attr(ranges, "NumberingContinue"), c("false", NA))
  expect_equal(
    xml2::xml_attr(xml2::xml_find_all(doc, "//Cell"), "AppliedCellStyle"),
    paste0("CellStyle/", c("TableHeader", "Cell"))
  )

  styles <- idml_get_xml(result, "Resources/Styles.xml")
  header <- xml2::xml_find_first(styles, "//ParagraphStyle[@Name = 'TableHeader']")
  expect_equal(xml2::xml_attr(header, "FontStyle"), "Bold")
  expect_identical(xml2::xml_attr(header, "Justification"), NA_character_)

  # The content object is not changed, and the default keeps its names
  expect_identical(as.character(content@contents$Stories[[1]]), before)
  expect_true("ParagraphStyle/BulList > first" %in% idml_check_content(idml, content)$self)
  check <- idml_check_content(idml, content, style_map = c(BulList = "Bullets"), pandoc_names = "simple")
  expect_equal(check$status[check$name == "BulList"], "mapped")
})

pandoc_image <- function(attrs = "", style = "Figure", env = parent.frame()) {
  point <- function(x, y) sprintf('<PathPointType Anchor="%1$s %2$s" LeftDirection="%1$s %2$s" RightDirection="%1$s %2$s"/>', x, y)
  withr::local_tempfile(fileext = ".icml", .local_envir = env, lines = c(
    '<Document DOMVersion="8.0" Self="doc">',
    '<RootParagraphStyleGroup Self="p">', sprintf('<ParagraphStyle Self="ParagraphStyle/%1$s" Name="%1$s"/>', style),
    '</RootParagraphStyleGroup><Story Self="s">',
    sprintf('<ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/%s"><CharacterStyleRange>', style),
    sprintf('<Rectangle Self="uec" StrokeWeight="0" ItemTransform="0.5 0 0 0.5 150 -100"%s>', attrs),
    '<Properties><PathGeometry><GeometryPathType PathOpen="false"><PathPointArray>',
    point(-150, -100), point(-150, 100), point(150, 100), point(150, -100),
    "</PathPointArray></GeometryPathType></PathGeometry></Properties>",
    '<Image Self="ue6" ItemTransform="0.5 0 0 0.5 -150 -100"/>',
    "</Rectangle></CharacterStyleRange></ParagraphStyleRange></Story></Document>"
  ))
}

test_that("simple names have object styles for images", {
  idml <- bundled_idml()
  story <- idml_get_stories(idml)$self[[1]]
  style <- function(icml, ...) {
    result <- idml_set_story(idml, story, icml, ...)
    applied <- idml_get_page_items(result, from = "anchored")$applied_object_style
    expect_true(all(is.na(applied) | applied %in% idml_get_styles(result, type = "object")$self))
    applied
  }
  expect_equal(style(pandoc_image(), pandoc_names = "simple"), "ObjectStyle/Figure Image")
  expect_equal(style(pandoc_image(style = "Paragraph"), pandoc_names = "simple"), "ObjectStyle/Inline Image")
  expect_equal(style(pandoc_image()), NA_character_)

  reference <- suppressMessages(idml_add_pandoc_styles(idml))
  expect_true(all(c("Figure Image", "Inline Image") %in% idml_get_styles(reference, type = "object")$name))
  check <- idml_check_content(reference, pandoc_image(), pandoc_names = "simple")
  expect_equal(check$status[check$style_type == "object"], "defined")
})

test_that("object styles of the content need to be defined, and can be mapped", {
  idml <- idml_add_styles(bundled_idml(), data.frame(style_type = "object", name = "Mine"))
  story <- idml_get_stories(idml)$self[[1]]
  icml <- pandoc_image(' AppliedObjectStyle="ObjectStyle/Photo"')

  expect_error(idml_set_story(idml, story, icml), "ObjectStyle/Photo")
  expect_equal(idml_check_content(idml, icml)$status, c("missing", "missing"))
  result <- idml_set_story(idml, story, pandoc_image(), pandoc_names = "simple", style_map = c("Figure Image" = "Mine"))
  expect_equal(idml_get_page_items(result, from = "anchored")$applied_object_style, "ObjectStyle/Mine")
})

test_that("scaled frames of pandoc get their real size", {
  idml <- bundled_idml()
  story <- idml_get_stories(idml)$self[[1]]
  result <- idml_set_story(idml, story, pandoc_image())
  frame <- xml2::xml_find_first(result@contents$Stories[[find_story_part(result, story)]], "//Rectangle")

  expect_equal(path_size(frame), c(width = 150, height = 100))
  expect_equal(item_transform(frame), c(1, 0, 0, 1, 75, -50))
  # The image has the same size on the page as before: 0.5 of 0.5
  expect_equal(item_transform(xml2::xml_find_first(frame, "./Image")), c(0.25, 0, 0, 0.25, -75, -50))
})
