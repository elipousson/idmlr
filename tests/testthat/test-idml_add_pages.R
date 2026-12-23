test_that("idml_add_pages() adds pages like the last one", {
  idml <- idml_add_text_frame(bundled_idml(), idml_get_pages(bundled_idml(), from = "document")$self)
  result <- idml_add_pages(idml, 2)

  pages <- idml_get_pages(result, from = "document")
  expect_equal(pages$name, c("1", "2", "3"))
  same <- c(
    "applied_master", "top", "left", "width", "height", "margin_top", "margin_left",
    "column_count", "override_count"
  )
  expect_equal(pages[2, same], pages[1, same])
  expect_equal(pages[3, same], pages[1, same])
  expect_length(unique(pages$spread), 3)

  # No items are copied, and spreads are 180 points apart
  expect_equal(nrow(idml_get_page_items(result, from = "document")), 1)
  expect_equal(
    idml_get_spreads(result)$item_transform,
    c("1 0 0 1 0 0", "1 0 0 1 0 972", "1 0 0 1 0 1944")
  )

  section <- xml2::xml_find_first(result@contents$designmap.xml, "//Section")
  expect_equal(xml2::xml_attr(section, "Length"), "3")
  expect_equal(xml2::xml_attr(section, "AlternateLayoutLength"), "3")

  ids <- unlist(lapply(flatten_parts(result@contents), function(part) {
    if (inherits(part, "xml_document")) xml2::xml_text(xml2::xml_find_all(part, "//@Self"))
  }))
  expect_equal(anyDuplicated(ids), 0)
  expect_equal(nrow(idml_get_pages(idml, from = "document")), 1)
})

test_that("added pages are written to the file in order", {
  file <- withr::local_tempfile(fileext = ".idml")
  result <- idml_add_pages(idml_add_pages(bundled_idml()), 2)
  write_idml(result, file)

  expect_equal(idml_get_pages(read_idml(file), from = "document")$name, as.character(1:4))
  dir <- withr::local_tempdir()
  utils::unzip(file, "designmap.xml", exdir = dir)
  lines <- paste(readLines(file.path(dir, "designmap.xml"), warn = FALSE), collapse = "")
  entries <- regmatches(lines, gregexpr("<idPkg:Spread [^>]*>", lines))[[1]]
  expect_length(entries, 4)
  expect_false(any(grepl("xmlns", entries)))
})

test_that("a page from a spread with several pages is centered", {
  idml <- bundled_idml()
  doc <- xml2::read_xml(as.character(idml@contents$Spreads[[1]]))
  spread <- xml2::xml_find_first(doc, "//Spread")
  page <- xml2::xml_find_first(spread, "./Page")
  xml2::xml_add_sibling(page, page, .where = "after")
  second <- xml2::xml_find_all(spread, "./Page")[[2]]
  xml2::xml_set_attr(second, "Self", "second")
  xml2::xml_set_attr(second, "Name", "ii")
  xml2::xml_set_attr(second, "ItemTransform", "1 0 0 1 306 -396")
  xml2::xml_set_attr(spread, "PageCount", "2")
  idml@contents$Spreads[[1]] <- doc

  result <- idml_add_pages(idml)
  expect_equal(idml_get_spreads(result)$page_count, c(2, 1))
  expect_equal(idml_get_pages(result, from = "document")$name, c("1", "ii", "3"))
  new <- xml2::xml_find_first(result@contents$Spreads[[2]], "//Page")
  expect_equal(xml2::xml_attr(new, "ItemTransform"), "1 0 0 1 -306 -396")
})

test_that("idml_add_pages() checks its arguments and the document", {
  idml <- bundled_idml()
  expect_error(idml_add_pages(idml, 0), "whole number")
  expect_error(idml_add_pages(idml, 1.5), "whole number")

  doc <- xml2::read_xml(as.character(idml@contents$Resources$Preferences.xml))
  xml2::xml_set_attr(xml2::xml_find_first(doc, "//DocumentPreference"), "FacingPages", "true")
  idml@contents$Resources$Preferences.xml <- doc
  expect_error(idml_add_pages(idml), "facing pages")
})
