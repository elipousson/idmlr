test_that("idml_get_xml() returns files and directories", {
  idml <- bundled_idml()

  expect_s3_class(idml_get_xml(idml, "designmap.xml"), "xml_document")
  expect_s3_class(idml_get_xml(idml, "Resources/Styles.xml"), "xml_document")
  expect_type(idml_get_xml(idml, "Stories"), "list")
  expect_type(idml_get_xml(idml, "mimetype"), "character")
})

test_that("idml_get_xml() lists available parts on error", {
  idml <- bundled_idml()

  expect_error(idml_get_xml(idml, "Nope.xml"), "Resources/Styles.xml")
  expect_error(idml_get_xml(idml, "Resources/Nope.xml"), "Can't find")
  expect_error(idml_get_xml(idml), "must be a string")
  expect_error(idml_get_xml(list(), "mimetype"), "must be an")
})

test_that("idml_get_metadata() returns simple XMP properties", {
  metadata <- idml_get_metadata(bundled_idml())

  expect_named(metadata, c("property", "value", "index"))
  expect_true("xmp:CreatorTool" %in% metadata$property)
  expect_match(
    metadata$value[metadata$property == "xmp:CreatorTool"],
    "InDesign"
  )
  # The embedded thumbnail is skipped
  expect_false("xmp:PageInfo" %in% metadata$property)
  expect_false(any(nchar(metadata$value) > 1000))
})

test_that("idml_get_metadata() handles lists, attributes, and missing metadata", {
  idml <- bundled_idml()
  idml@contents[["META-INF"]][["metadata.xml"]] <- xml2::read_xml('
    <x:xmpmeta xmlns:x="adobe:ns:meta/">
      <rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">
        <rdf:Description xmlns:dc="http://purl.org/dc/elements/1.1/"
          xmlns:xmp="http://ns.adobe.com/xap/1.0/" rdf:about="" xmp:Label="Draft">
          <dc:creator><rdf:Seq><rdf:li>Ann</rdf:li><rdf:li>Bo</rdf:li></rdf:Seq></dc:creator>
          <dc:title><rdf:Alt><rdf:li xml:lang="x-default">Title</rdf:li></rdf:Alt></dc:title>
          <xmp:Rating>3</xmp:Rating>
        </rdf:Description>
      </rdf:RDF>
    </x:xmpmeta>')

  metadata <- idml_get_metadata(idml)

  expect_equal(
    metadata$property,
    c("xmp:Label", "dc:creator", "dc:creator", "dc:title", "xmp:Rating")
  )
  expect_equal(metadata$value, c("Draft", "Ann", "Bo", "Title", "3"))
  expect_equal(metadata$index, c(NA, 1L, 2L, 1L, NA))

  idml@contents[["META-INF"]][["metadata.xml"]] <- NULL
  expect_equal(nrow(idml_get_metadata(idml)), 0)
})
