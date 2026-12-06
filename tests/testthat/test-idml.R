idml_path <- system.file("idml/letter_portrait_standard.idml", package = "idmlr")

test_that("validate_idml() accepts a valid object and returns it invisibly", {
  idml <- read_idml(idml_path)
  expect_invisible(out <- validate_idml(idml))
  expect_identical(out, idml)
})

test_that("validate_idml() rejects non-idml input", {
  expect_error(validate_idml(list()), "must be an")
  expect_error(validate_idml(idml_path), "read_idml")
})

test_that("the class validator requires the IDML mimetype", {
  expect_error(
    idmlr::idml(file = "a.idml", path = "x", contents = list()),
    "mimetype"
  )
  expect_error(
    idmlr::idml(file = "a.idml", path = "x", contents = list(mimetype = "text/plain")),
    "must be"
  )
})

test_that("new_idml() reports errors from the caller's perspective", {
  expect_error(new_idml("a.idml", "x", list()), "Can't create")
})

test_that("modifying an idml object re-validates it", {
  idml <- read_idml(idml_path)
  expect_error(idml@contents <- list(), "mimetype")
})

test_that("idml objects print a short summary", {
  expect_snapshot(print(read_idml(idml_path)), transform = function(x) {
    gsub("Extracted to: .*", "Extracted to: <path>", x)
  })
})

test_that("validator checks container.xml points to designmap.xml", {
  idml <- bundled_idml()
  expect_no_error(validate_idml(idml))

  container <- function(path) {
    xml2::read_xml(sprintf(
      '<container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container"><rootfiles><rootfile full-path="%s" media-type="text/xml"/></rootfiles></container>',
      path
    ))
  }

  bad <- idml
  expect_error(
    {
      bad@contents[["META-INF"]][["container.xml"]] <- container("other.xml")
    },
    "full-path"
  )

  empty <- idml
  expect_error(
    {
      empty@contents[["META-INF"]][["container.xml"]] <- xml2::read_xml(
        "<container><rootfiles/></container>"
      )
    },
    "must have a rootfile"
  )

  missing <- idml
  expect_error(
    {
      missing@contents[["designmap.xml"]] <- NULL
    },
    "designmap.xml"
  )

  none <- idml
  none@contents[["META-INF"]] <- NULL
  expect_no_error(validate_idml(none))
})
