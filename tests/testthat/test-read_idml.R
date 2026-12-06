idml_path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")

test_that("read_idml() reads the expected parts", {
  idml <- read_idml(idml_path)

  expect_s3_class(idml, "idmlr::idml")
  expect_setequal(
    names(idml@contents),
    c(
      "META-INF", "MasterSpreads", "Resources", "Spreads", "Stories", "XML",
      "designmap.xml", "mimetype"
    )
  )
  expect_named(
    idml@contents[["Resources"]],
    c("Fonts.xml", "Graphic.xml", "Preferences.xml", "Styles.xml"),
    ignore.order = TRUE
  )
})

test_that("read_idml() stores the real extraction directory", {
  idml <- read_idml(idml_path)

  expect_true(dir.exists(idml@path))
  expect_true(file.exists(file.path(idml@path, "designmap.xml")))
})

test_that("read_idml() ignores unrelated files already in exdir", {
  exdir <- withr::local_tempdir()
  writeLines("<stale/>", file.path(exdir, "stale.xml"))
  dir.create(file.path(exdir, "Spreads"))
  writeLines("<Stale/>", file.path(exdir, "Spreads", "Stale.xml"))

  idml <- read_idml(idml_path, exdir = exdir)

  expect_false("stale.xml" %in% names(idml@contents))
  expect_false("Stale.xml" %in% names(idml@contents[["Spreads"]]))
})

test_that("read_idml() calls do not leak into each other", {
  first <- read_idml(idml_path)
  second <- read_idml(idml_path)

  expect_false(identical(first@path, second@path))
  expect_equal(names(first@contents), names(second@contents))
})

test_that("read_idml() errors for a missing file", {
  expect_error(read_idml("does-not-exist.idml"), "existing file")
})

test_that("read_idml() errors clearly for single-file IDML", {
  file <- withr::local_tempfile(fileext = ".idms")
  writeLines("<Table/>", file)

  expect_error(read_idml(file), "not a zipped IDML package")
})

test_that("is_url() is vectorised and strict", {
  expect_equal(
    is_url(c("https://a.org/x.idml", "http://a.org", "a.idml", "ftp://a.org")),
    c(TRUE, TRUE, FALSE, FALSE)
  )
  expect_equal(is_url(NULL), logical())
  expect_false(is_url(1))
})

test_that("read_idml() validates exdir", {
  expect_error(read_idml(idml_path, exdir = 1), "exdir")
})

test_that("download_idml() validates the idmlr.timeout option", {
  withr::local_options(idmlr.timeout = "a")
  expect_error(download_idml("https://example.org/a.idml"), "timeout")
})

test_that("read_idml() points INDD users to the IDML export", {
  file <- withr::local_tempfile(fileext = ".indd")
  writeBin(as.raw(c(0x06, 0x06, 0xed, 0xf5, rep(0, 20))), file)
  expect_error(read_idml(file), "native InDesign document")

  header <- withr::local_tempfile()
  writeBin(
    as.raw(c(
      0x06, 0x06, 0xed, 0xf5, 0xd8, 0x1d, 0x46, 0xe5,
      0xbd, 0x31, 0xef, 0xe7, 0xfe, 0x74, 0xb7, 0x1d
    )),
    header
  )
  expect_error(read_idml(header), "native InDesign document")
})
