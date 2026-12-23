test_that("image_pixels() reads PNG and JPEG files", {
  skip_if_not(capabilities("png") && capabilities("jpeg"))
  png <- withr::local_tempfile(fileext = ".png")
  jpeg <- withr::local_tempfile(fileext = ".jpg")
  grDevices::png(png, 600, 400)
  graphics::plot.new()
  grDevices::dev.off()
  grDevices::jpeg(jpeg, 300, 200)
  graphics::plot.new()
  grDevices::dev.off()

  expect_equal(image_pixels(png), c(width = 600, height = 400))
  expect_equal(image_pixels(jpeg), c(width = 300, height = 200))
  other <- withr::local_tempfile(lines = "text")
  expect_null(image_pixels(other))
  expect_null(image_pixels(withr::local_tempfile(lines = character())))
})

test_that("image_dpi sets the size of images without a resolution", {
  skip_if_not(capabilities("png"))
  dir <- withr::local_tempdir()
  grDevices::png(file.path(dir, "a.png"), 300, 200)
  graphics::plot.new()
  grDevices::dev.off()

  icml <- pandoc_image()
  lines <- readLines(icml)
  lines <- sub('(<Image [^>]*)/>', '\\1><Link LinkResourceURI="file:a.png"/></Image>', lines)
  width <- function(lines, ...) {
    writeLines(lines, icml)
    idml <- bundled_idml()
    story <- idml_get_stories(idml)$self[[1]]
    result <- idml_set_story(idml, story, icml, image_dir = dir, ...)
    idml_get_page_items(result, from = "anchored")$width
  }
  natural <- gsub("0.5 0 0 0.5", "1 0 0 1", lines, fixed = TRUE)
  expect_equal(width(natural), 300)
  expect_equal(width(natural, image_dpi = 144), 150)
  # With a size in the content, or another size than the pixels
  expect_equal(width(lines, image_dpi = 144), 150)
  expect_equal(width(gsub("150", "75", natural), image_dpi = 144), 150)
  expect_error(width(natural, image_dpi = 0), class = "rlang_error")
})
