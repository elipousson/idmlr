test_that("icml_plot_hook() writes Markdown images", {
  skip_if_not_installed("knitr")
  expect_equal(icml_plot_hook("a.pdf", list(fig.align = "default")), "\n\n![](<a.pdf>)\n\n")
  expect_equal(
    icml_plot_hook("a b.pdf", list(
      fig.cap = "A *caption*", fig.alt = "Alt \"text\"", out.width = "50%",
      fig.align = "center", out.extra = "object-style=\"Photo\""
    )),
    "\n\n![A *caption*](<a b.pdf>){width=\"50%\" alt=\"Alt \\\"text\\\"\" fig-align=\"center\" object-style=\"Photo\"}\n\n"
  )
  expect_equal(
    icml_plot_hook("a.pdf", list(fig.align = "default", fig.cap = NA, fig.link = "https://example.com")),
    "\n\n[![](<a.pdf>)](<https://example.com>)\n\n"
  )
})

test_that("icml_document() checks its arguments", {
  skip_if_not_installed("rmarkdown")
  expect_error(icml_document(style_map = "missing.yml"), "existing YAML file")
  expect_error(icml_document(pandoc_names = "other"), class = "rlang_error")
})

render_icml <- function(lines, ..., env = parent.frame()) {
  skip_on_cran()
  skip_if_not_installed("rmarkdown")
  skip_if_not_installed("knitr")
  skip_if(!rmarkdown::pandoc_available("3.0"), "pandoc is not available")
  dir <- withr::local_tempdir(.local_envir = env)
  input <- file.path(dir, "doc.Rmd")
  writeLines(lines, input)
  rmarkdown::render(input, icml_document(...), quiet = TRUE, envir = new.env())
}

test_that("icml_document() keeps the size and the options of plots", {
  icml <- render_icml(c(
    "---", "title: Report", "---", "",
    "```{r first, echo=FALSE, fig.width=4, fig.height=3}", "plot(1)", "```", "",
    "```{r second, echo=FALSE, fig.cap='Caption', fig.alt='Alt', fig.align='right', out.width='50%'}", "plot(1)", "```", "",
    "```{r two, echo=FALSE, fig.cap=c('One', 'Two')}", "plot(1)", "plot(2)", "```"
  ))
  expect_equal(basename(icml), "doc.icml")
  content <- read_icml(icml)
  story <- content@contents$Stories[[1]]
  frames <- xml2::xml_find_all(story, "//Rectangle")

  expect_length(frames, 4)
  expect_equal(path_size(frames[[1]]), c(width = 288, height = 216))
  expect_equal(path_size(frames[[2]]), c(width = 504, height = 360))
  expect_equal(alt_text(frames), c(NA, "Alt", NA, NA))
  expect_equal(xml2::xml_attr(xml2::xml_find_first(frames[[2]], ".//KeyValuePair"), "Value"), "50%")

  ranges <- xml2::xml_find_all(story, "//ParagraphStyleRange")
  aligned <- ranges[!is.na(xml2::xml_attr(ranges, "Justification"))]
  expect_equal(xml2::xml_attr(aligned, "AppliedParagraphStyle"), paste0("ParagraphStyle/", c("Figure", "Caption")))
  expect_equal(unique(xml2::xml_attr(aligned, "Justification")), "RightAlign")

  # The plots are still there, and the story can be used
  links <- link_uri_to_path(xml2::xml_attr(xml2::xml_find_all(story, "//Link"), "LinkResourceURI"))
  expect_true(all(file.exists(file.path(dirname(icml), links))))
  expect_true(all(grepl("[.]pdf$", links)))
  idml <- bundled_idml()
  expect_no_warning(suppressMessages(idml_set_story(idml, idml_get_stories(idml)$self[[1]], icml)))
})

test_that("icml_document() uses a style map and SVG plots", {
  map <- withr::local_tempfile(fileext = ".yml", lines = "idml-styles: {paragraph: {Header1: Title}}")
  icml <- render_icml(
    c("# One", "", "```{r, echo=FALSE, fig.width=3, fig.height=2, dev='svg'}", "plot(1)", "```"),
    style_map = map
  )
  content <- read_icml(icml)
  expect_true("Title" %in% idml_get_styles(content, type = "paragraph")$name)
  frame <- xml2::xml_find_first(content@contents$Stories[[1]], "//Rectangle")
  expect_equal(path_size(frame), c(width = 216, height = 144))
})
