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
