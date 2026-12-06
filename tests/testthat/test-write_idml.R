test_that("write_idml() round trips a file with mimetype first and stored", {
  idml <- bundled_idml()
  out <- withr::local_tempfile(fileext = ".idml")

  expect_equal(write_idml(idml, out), out)
  expect_true(file.exists(out))

  listing <- utils::unzip(out, list = TRUE)
  expect_equal(listing$Name, idml@entries)
  expect_equal(listing$Name[[1]], "mimetype")

  # The mimetype is stored: the first local header says method 0 at byte 8
  header <- readBin(out, "raw", 30)
  expect_equal(header[9:10], as.raw(c(0, 0)))
  expect_equal(rawToChar(readBin(out, "raw", 200)[31:38]), "mimetype")

  again <- read_idml(out)
  expect_equal(again@entries, idml@entries)
  expect_equal(names(again@contents), names(idml@contents))
  expect_identical(again@contents[["mimetype"]], idml@contents[["mimetype"]])
  for (part in c("designmap.xml", "Resources/Styles.xml", "Stories/Story_u2d5.xml")) {
    parts <- strsplit(part, "/")[[1]]
    expect_identical(
      as.character(again@contents[[parts]]),
      as.character(idml@contents[[parts]])
    )
  }
})

test_that("changes to contents are written", {
  idml <- idml_with_styles(styles_xml)
  out <- withr::local_tempfile(fileext = ".idml")
  write_idml(idml, out)

  expect_equal(
    idml_get_styles(read_idml(out), type = "paragraph")$self,
    idml_get_styles(idml, type = "paragraph")$self
  )
})

test_that("files that were not read are copied from path", {
  idml <- bundled_idml()
  dir.create(file.path(idml@path, "Links"), showWarnings = FALSE)
  writeBin(as.raw(1:10), file.path(idml@path, "Links", "image.png"))
  idml@entries <- c(idml@entries, "Links/image.png")

  out <- withr::local_tempfile(fileext = ".idml")
  write_idml(idml, out)

  expect_true("Links/image.png" %in% utils::unzip(out, list = TRUE)$Name)
  again <- read_idml(out)
  expect_equal(readBin(file.path(again@path, "Links", "image.png"), "raw", 20), as.raw(1:10))

  unlink(file.path(idml@path, "Links"), recursive = TRUE)
  expect_error(write_idml(idml, withr::local_tempfile()), "Links/image.png")
})

test_that("removed XML parts are left out and added parts are appended", {
  idml <- bundled_idml()
  removed <- grep("^Stories/", idml@entries, value = TRUE)[[1]]
  idml@contents[["Stories"]][[basename(removed)]] <- NULL
  idml@contents[["Stories"]][["Story_new.xml"]] <- xml2::read_xml("<Story/>")

  out <- withr::local_tempfile(fileext = ".idml")
  write_idml(idml, out)
  names <- utils::unzip(out, list = TRUE)$Name

  expect_false(removed %in% names)
  expect_equal(names[[length(names)]], "Stories/Story_new.xml")
})

test_that("write_idml() checks its arguments", {
  idml <- bundled_idml()
  out <- withr::local_tempfile(fileext = ".idml")
  write_idml(idml, out)

  expect_error(write_idml(idml, out), "already exists")
  expect_no_error(write_idml(idml, out, overwrite = TRUE))
  expect_error(write_idml("a.idml", out), "idml")
  expect_error(write_idml(idml, 1), "string")
})

test_that("write_idml() does not add whitespace to text elements", {
  idml <- bundled_idml()
  idml@contents[["Stories"]][["Story_empty.xml"]] <- xml2::read_xml(
    "<Story><Content></Content><Content> </Content></Story>"
  )

  out <- withr::local_tempfile(fileext = ".idml")
  write_idml(idml, out)

  again <- read_idml(out, options = character())
  content <- xml2::xml_text(xml2::xml_find_all(
    again@contents[["Stories"]][["Story_empty.xml"]], "//Content"
  ))
  expect_equal(content, c("", " "))
})
