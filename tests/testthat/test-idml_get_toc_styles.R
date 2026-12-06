toc_idml <- function() {
  idml <- idml_with_styles('
    <RootParagraphStyleGroup Self="rpg">
      <ParagraphStyle Self="ParagraphStyle/Primary text%3aHeading 1" Name="Heading 1"/>
      <ParagraphStyle Self="ParagraphStyle/TOC" Name="TOC"/>
    </RootParagraphStyleGroup>
    <TOCStyle Self="TOCStyle/$ID/DefaultTOCStyleName" Title="Contents" Name="$ID/DefaultTOCStyleName" RunIn="false" CreateBookmarks="true"/>
    <TOCStyle Self="TOCStyle/Main" TitleStyle="ParagraphStyle/TOC" Title="Contents" Name="Main" RunIn="true" IncludeHidden="false" NumberedParagraphs="IncludeFullParagraph">
      <TOCStyleEntry Self="e0" Name="Primary text:Heading 1" Level="1" PageNumberPosition="AfterEntry" Separator="$ID/^y" SortAlphabet="false">
        <Properties>
          <FormatStyle type="object">ParagraphStyle/TOC</FormatStyle>
          <PageNumberStyle type="string">$ID/[Same Style]</PageNumberStyle>
          <SeparatorStyle type="string">$ID/[Same Style]</SeparatorStyle>
        </Properties>
      </TOCStyleEntry>
      <TOCStyleEntry Self="e1" Name="Missing:Style" Level="2" SortAlphabet="true"/>
    </TOCStyle>')
  idml
}

test_that("idml_get_toc_styles() has one row per entry", {
  toc <- idml_get_toc_styles(toc_idml())

  expect_equal(nrow(toc), 3)
  expect_equal(toc$self, c("TOCStyle/$ID/DefaultTOCStyleName", "TOCStyle/Main", "TOCStyle/Main"))
  expect_equal(toc$name, c("DefaultTOCStyleName", "Main", "Main"))
  expect_equal(toc$title_style, c(NA, "ParagraphStyle/TOC", "ParagraphStyle/TOC"))
  expect_equal(toc$run_in, c(FALSE, TRUE, TRUE))
  expect_equal(toc$create_bookmarks, c(TRUE, NA, NA))
})

test_that("idml_get_toc_styles() resolves collected styles and formats", {
  toc <- idml_get_toc_styles(toc_idml())

  expect_equal(toc$entry, c(NA, "e0", "e1"))
  expect_equal(toc$source_name, c(NA, "Primary text:Heading 1", "Missing:Style"))
  expect_equal(
    toc$source_style,
    c(NA, "ParagraphStyle/Primary text%3aHeading 1", NA)
  )
  expect_equal(toc$level, c(NA, 1L, 2L))
  expect_equal(toc$format_style, c(NA, "ParagraphStyle/TOC", NA))
  expect_equal(toc$page_number_style, c(NA, "[Same Style]", NA))
  expect_equal(toc$separator, c(NA, "^y", NA))
  expect_equal(toc$sort_alphabetically, c(NA, FALSE, TRUE))
  expect_equal(toc$page_number_position, c(NA, "AfterEntry", NA))
})

test_that("idml_get_toc_styles() returns no rows without TOC styles", {
  toc <- idml_get_toc_styles(idml_with_styles("<RootParagraphStyleGroup Self='r'/>"))

  expect_equal(nrow(toc), 0)
  expect_named(toc, names(idmlr:::empty_toc_styles()))
})
