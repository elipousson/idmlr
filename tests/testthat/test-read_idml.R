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

test_that("read_idml() records entries in archive order, including non-XML", {
  idml <- read_idml(idml_path)

  expect_equal(idml@entries[[1]], "mimetype")
  expect_equal(
    sort(idml@entries),
    sort(utils::unzip(idml_path, list = TRUE)$Name)
  )
  expect_false(any(endsWith(idml@entries, "/")))
})

test_that("read_idml() keeps non-XML parts on disk and in entries", {
  dir <- withr::local_tempdir()
  utils::unzip(idml_path, exdir = dir)
  dir.create(file.path(dir, "Resources", "Embedded"), recursive = TRUE)
  writeBin(as.raw(1:10), file.path(dir, "Resources", "Embedded", "image.png"))

  zip_path <- withr::local_tempfile(fileext = ".idml")
  withr::with_dir(dir, {
    # mimetype first, then the rest
    utils::zip(zip_path, "mimetype", flags = "-X0q")
    utils::zip(zip_path, setdiff(list.files(recursive = TRUE), "mimetype"), flags = "-Xq")
  })
  skip_if_not(file.exists(zip_path))

  idml <- read_idml(zip_path)

  expect_true("Resources/Embedded/image.png" %in% idml@entries)
  expect_true(file.exists(file.path(idml@path, "Resources", "Embedded", "image.png")))
  expect_false("image.png" %in% names(idml@contents[["Resources"]]))
})

test_that("the validator requires mimetype to be the first entry", {
  idml <- read_idml(idml_path)

  expect_error(
    {
      idml@entries <- rev(idml@entries)
    },
    "first of @entries"
  )
})
