test_that("idml_get_links() returns no rows when there are no links", {
  links <- idml_get_links(bundled_idml())

  expect_equal(nrow(links), 0)
  expect_named(
    links,
    c(
      "self", "source", "file", "graphic", "graphic_type", "page_item", "uri",
      "file_name", "format", "stored_state", "resource_modified",
      "object_modified", "can_embed", "can_package", "import_time",
      "import_modification_time"
    )
  )
})

test_that("idml_get_links() reads links from spreads, parent pages, and stories", {
  idml <- bundled_idml()
  wrap <- function(xml) {
    xml2::read_xml(paste0(
      '<idPkg:Spread xmlns:idPkg="http://ns.adobe.com/AdobeInDesign/idml/1.0/packaging">',
      xml,
      "</idPkg:Spread>"
    ))
  }
  link <- function(id, uri, extra = "") {
    sprintf(
      '<Link Self="%s" LinkResourceURI="%s" LinkResourceFormat="$ID/JPEG" StoredState="Normal" LinkResourceModified="false" LinkObjectModified="true" CanEmbed="true" CanPackage="true" LinkImportTime="2024-01-01T10:00:00" %s/>',
      id, uri, extra
    )
  }

  idml@contents[["Spreads"]] <- list(
    Spread_a.xml = wrap(paste0(
      '<Spread Self="sa"><Rectangle Self="r1"><Image Self="i1">',
      link("k1", "file:/Users/me/My%20Pictures/photo.jpg"),
      "</Image></Rectangle></Spread>"
    ))
  )
  idml@contents[["MasterSpreads"]] <- list(
    MasterSpread_a.xml = wrap(paste0(
      '<MasterSpread Self="ma"><Group Self="g1"><Rectangle Self="r2"><PDF Self="p1">',
      link("k2", "file:/x/logo.pdf"),
      "</PDF></Rectangle></Group></MasterSpread>"
    ))
  )

  links <- idml_get_links(idml)

  expect_equal(links$self, c("k1", "k2"))
  expect_equal(links$source, c("spread", "parent"))
  expect_equal(links$file, c("Spread_a.xml", "MasterSpread_a.xml"))
  expect_equal(links$graphic, c("i1", "p1"))
  expect_equal(links$graphic_type, c("Image", "PDF"))
  expect_equal(links$page_item, c("r1", "r2"))
  expect_equal(links$uri[[1]], "file:/Users/me/My Pictures/photo.jpg")
  expect_equal(links$file_name, c("photo.jpg", "logo.pdf"))
  expect_equal(links$format, c("JPEG", "JPEG"))
  expect_equal(links$object_modified, c(TRUE, TRUE))
  expect_equal(links$import_modification_time, c(NA_character_, NA_character_))
})
