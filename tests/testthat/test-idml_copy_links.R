# ICML with images as pandoc writes them: all of them have the same ids
image_icml <- function(uris, dir, env = parent.frame()) {
  file <- withr::local_tempfile(fileext = ".icml", tmpdir = dir, .local_envir = env)
  images <- sprintf(
    '<CharacterStyleRange><Rectangle Self="uec"><Image Self="ue6"><Link Self="ueb" LinkResourceURI="%s"/></Image></Rectangle></CharacterStyleRange>',
    uris
  )
  writeLines(c(
    '<Document DOMVersion="8.0" Self="doc"><Story Self="story">',
    '<ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/Paragraph">',
    images, "</ParagraphStyleRange></Story></Document>"
  ), file)
  file
}

local_dir <- function(env = parent.frame()) {
  normalizePath(withr::local_tempdir(.local_envir = env), winslash = "/")
}

set_images <- function(uris, dir, ...) {
  idml <- bundled_idml()
  icml <- image_icml(uris, dir)
  idml_set_story(idml, idml_get_stories(idml)$self[[1]], icml, ...)
}

test_that("idml_set_story() makes relative links full paths with unique ids", {
  dir <- local_dir()
  dir.create(file.path(dir, "sub dir"))
  writeLines("a", file.path(dir, "a.png"))
  writeLines("b", file.path(dir, "sub dir", "b #1.png"))

  uris <- c(
    "file:a.png", "file:./sub%20dir/b%20%231.png",
    path_to_link_uri(file.path(dir, "a.png")), "https://example.com/c.png"
  )
  expect_no_warning(result <- set_images(uris, dir))

  links <- idml_get_links(result)
  expect_equal(links$uri[1:3], paste0("file:", dir, c("/a.png", "/sub dir/b #1.png", "/a.png")))
  expect_equal(links$uri[[4]], "https://example.com/c.png")
  expect_false(anyDuplicated(c(links$self, links$graphic, links$page_item)) > 0)
})

test_that("idml_set_story() uses image_dir and warns about missing images", {
  icml_dir <- local_dir()
  image_dir <- local_dir()
  writeLines("a", file.path(image_dir, "a.png"))

  expect_warning(set_images("file:a.png", icml_dir), "image_dir")
  expect_no_warning(result <- set_images("file:a.png", icml_dir, image_dir = image_dir))
  expect_equal(idml_get_links(result)$uri, paste0("file:", image_dir, "/a.png"))
  expect_error(set_images("file:a.png", icml_dir, image_dir = "nope"), "existing folder")
})

test_that("idml_copy_links() copies files and links to the copies", {
  dir <- local_dir()
  dir.create(file.path(dir, "other"))
  writeLines("a", file.path(dir, "a.png"))
  writeLines("another a", file.path(dir, "other", "a.png"))
  idml <- set_images(c("file:a.png", "file:other/a.png", "file:a.png"), dir)

  links <- file.path(local_dir(), "new", "Links")
  result <- idml_copy_links(idml, links)

  expect_setequal(list.files(links), c("a.png", "a-1.png"))
  expect_equal(idml_get_links(result)$file_name, c("a.png", "a-1.png", "a.png"))
  expect_equal(readLines(file.path(links, "a-1.png")), "another a")
  expect_equal(idml_get_links(result)$uri, paste0("file:Links/", c("a.png", "a-1.png", "a.png")))

  full <- idml_copy_links(idml, links, paths = "full")
  expect_true(all(file.exists(sub("^file:", "", idml_get_links(full)$uri))))
  expect_equal(basename(dirname(idml_get_links(full)$uri)), rep("Links", 3))

  # The object that was given is not changed, and the files are not copied again
  expect_equal(unique(dirname(idml_get_links(idml)$uri))[[1]], paste0("file:", dir))
  again <- idml_copy_links(result, links)
  expect_length(list.files(links), 2)
  expect_equal(idml_get_links(again), idml_get_links(result))
})

test_that("idml_copy_links() never overwrites a file", {
  dir <- local_dir()
  links <- local_dir()
  writeLines("new", file.path(dir, "a.png"))
  writeLines("mine", file.path(links, "a.png"))

  result <- idml_copy_links(set_images("file:a.png", dir), links)
  expect_equal(readLines(file.path(links, "a.png")), "mine")
  expect_equal(idml_get_links(result)$file_name, "a-1.png")
})

test_that("idml_copy_links() keeps links it can't copy, with a warning", {
  dir <- local_dir()
  idml <- suppressWarnings(set_images(c("file:{nope}.png", "https://example.com/c.png"), dir))

  expect_warning(result <- idml_copy_links(idml, file.path(dir, "Links")), "2 links are not changed")
  expect_equal(idml_get_links(result), idml_get_links(idml))
  expect_false(dir.exists(file.path(dir, "Links")))
  expect_no_warning(idml_copy_links(bundled_idml(), file.path(dir, "Links")))
})

test_that("link URIs and paths convert both ways", {
  paths <- c("/a b/c%20d/\u00e9 #1?.png", "C:/x/y&z.png")
  uris <- vapply(paths, path_to_link_uri, character(1), USE.NAMES = FALSE)

  expect_equal(uris[[2]], "file:C:/x/y%26z.png")
  expect_equal(link_uri_to_path(uris), paths)
  expect_equal(
    link_uri_to_path(c("file:///a/b.png", "file:///C:/a.png", "file:b.png", "http://x.org/a.png", NA)),
    c("/a/b.png", "C:/a.png", "b.png", NA, NA)
  )
})
