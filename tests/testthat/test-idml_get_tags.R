wrap_part <- function(xml, root) {
  xml2::read_xml(sprintf(
    '<idPkg:%1$s xmlns:idPkg="http://ns.adobe.com/AdobeInDesign/idml/1.0/packaging">%2$s</idPkg:%1$s>',
    root,
    xml
  ))
}

test_that("idml_get_tags() reads the tag definitions", {
  tags <- idml_get_tags(bundled_idml())

  expect_equal(tags$self, "XMLTag/Root")
  expect_equal(tags$name, "Root")
  expect_equal(tags$tag_color, "LightBlue")
})

test_that("idml_get_tags() handles several tags and no Tags part", {
  idml <- bundled_idml()
  idml@contents[["XML"]][["Tags.xml"]] <- wrap_part('
    <XMLTag Self="XMLTag/a" Name="a"><Properties><TagColor type="enumeration">Red</TagColor></Properties></XMLTag>
    <XMLTag Self="XMLTag/b" Name="b"/>', "Tags")

  tags <- idml_get_tags(idml)

  expect_equal(tags$name, c("a", "b"))
  expect_equal(tags$tag_color, c("Red", NA))

  idml@contents[["XML"]][["Tags.xml"]] <- NULL
  expect_equal(nrow(idml_get_tags(idml)), 0)
  expect_named(idml_get_tags(idml), c("self", "name", "tag_color"))
})

test_that("idml_get_xml_mapping() is empty without Mapping.xml", {
  mapping <- idml_get_xml_mapping(bundled_idml())

  expect_equal(nrow(mapping), 0)
  expect_named(
    mapping,
    c(
      "self", "direction", "markup_tag", "mapped_style",
      "include_master_page_stories", "include_pasteboard_stories",
      "include_empty_stories"
    )
  )
})

test_that("idml_get_xml_mapping() reads import and export maps", {
  idml <- bundled_idml()
  idml@contents[["XML"]][["Mapping.xml"]] <- wrap_part('
    <XMLExportMap Self="e1" MarkupTag="XMLTag/h" MappedStyle="ParagraphStyle/H" IncludeEmptyStories="true"/>
    <XMLImportMap Self="i1" MarkupTag="XMLTag/p" MappedStyle="ParagraphStyle/Body"/>', "Mapping")

  mapping <- idml_get_xml_mapping(idml)

  expect_equal(mapping$direction, c("export", "import"))
  expect_equal(mapping$markup_tag, c("XMLTag/h", "XMLTag/p"))
  expect_equal(mapping$mapped_style, c("ParagraphStyle/H", "ParagraphStyle/Body"))
  expect_equal(mapping$include_empty_stories, c(TRUE, NA))
  expect_equal(mapping$include_pasteboard_stories, c(NA, NA))
})

test_that("idml_get_xml_elements() finds elements in the backing story and stories", {
  elements <- idml_get_xml_elements(bundled_idml())

  expect_named(elements, c("source", "self", "markup_tag", "parent", "xml_content"))
  expect_equal(elements$source[[1]], "BackingStory.xml")
  expect_equal(elements$markup_tag[[1]], "XMLTag/Root")
  expect_true(is.na(elements$parent[[1]]))

  idml <- idml_with_story('
    <XMLElement Self="x1" MarkupTag="XMLTag/Root">
      <XMLElement Self="x2" MarkupTag="XMLTag/a" XMLContent="u9"/>
    </XMLElement>')

  elements <- idml_get_xml_elements(idml)
  story <- elements[elements$source == "Story_test.xml", ]

  expect_equal(story$self, c("x1", "x2"))
  expect_equal(story$parent, c(NA, "x1"))
  expect_equal(story$xml_content, c(NA, "u9"))

  idml@contents[["XML"]] <- NULL
  idml@contents[["Stories"]] <- NULL
  expect_equal(nrow(idml_get_xml_elements(idml)), 0)
})
