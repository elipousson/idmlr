# A small ICML file like pandoc writes: styles, headings, a link, a table
icml_file <- function(story_id = "pandoc_story", extra_id = "htss-1", url = "https://example.com") {
  file <- withr::local_tempfile(fileext = ".icml", .local_envir = parent.frame())
  writeLines(sprintf('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Document DOMVersion="8.0" Self="pandoc_doc">
  <RootCharacterStyleGroup Self="pandoc_character_styles">
    <CharacterStyle Self="$ID/NormalCharacterStyle" Name="Default" />
    <CharacterStyle Self="CharacterStyle/" Name="">
      <Properties><BasedOn type="object">$ID/NormalCharacterStyle</BasedOn></Properties>
    </CharacterStyle>
    <CharacterStyle Self="CharacterStyle/Link" Name="Link" FontStyle="Underline">
      <Properties><BasedOn type="object">$ID/NormalCharacterStyle</BasedOn></Properties>
    </CharacterStyle>
  </RootCharacterStyleGroup>
  <RootParagraphStyleGroup Self="pandoc_paragraph_styles">
    <ParagraphStyle Self="$ID/NormalParagraphStyle" Name="$ID/NormalParagraphStyle" SpaceBefore="6"/>
    <ParagraphStyle Self="ParagraphStyle/Header1" Name="Header1" PointSize="36">
      <Properties><BasedOn type="object">$ID/NormalParagraphStyle</BasedOn></Properties>
    </ParagraphStyle>
    <ParagraphStyle Self="ParagraphStyle/Paragraph" Name="Paragraph">
      <Properties><BasedOn type="object">$ID/NormalParagraphStyle</BasedOn></Properties>
    </ParagraphStyle>
  </RootParagraphStyleGroup>
  <Story Self="%s" TrackChanges="false" StoryTitle="" AppliedTOCStyle="n" AppliedNamedGrid="n">
    <StoryPreference OpticalMarginAlignment="true" OpticalMarginSize="12" />
    <ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/Header1">
      <CharacterStyleRange AppliedCharacterStyle="$ID/NormalCharacterStyle">
        <Content>Title</Content>
      </CharacterStyleRange>
    </ParagraphStyleRange>
    <Br />
    <ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/Paragraph">
      <CharacterStyleRange AppliedCharacterStyle="$ID/NormalCharacterStyle">
        <Content>See the </Content>
      </CharacterStyleRange>
      <HyperlinkTextSource Self="%s" Name="" Hidden="false">
        <CharacterStyleRange AppliedCharacterStyle="CharacterStyle/Link">
          <Content>site</Content>
        </CharacterStyleRange>
      </HyperlinkTextSource>
    </ParagraphStyleRange>
    <Br />
    <ParagraphStyleRange AppliedParagraphStyle="Paragraph">
      <CharacterStyleRange AppliedCharacterStyle="CharacterStyle/">
        <Content>Last</Content>
      </CharacterStyleRange>
    </ParagraphStyleRange>
  </Story>
  <HyperlinkURLDestination Self="HyperlinkURLDestination/%s" Name="link" DestinationURL="%s" DestinationUniqueKey="1" />
  <Hyperlink Self="uf-1" Name="%s" Source="%s" Visible="false" DestinationUniqueKey="1">
    <Properties>
      <Destination type="object">HyperlinkURLDestination/%s</Destination>
    </Properties>
  </Hyperlink>
</Document>', story_id, extra_id, url, url, url, extra_id, url), file)
  file
}

test_that("read_icml() reads the story and the styles in IDML form", {
  icml <- read_icml(icml_file())

  expect_s3_class(icml, "idmlr::idml")
  expect_equal(idml_get_stories(icml)$self, "pandoc_story")

  # Default styles are built in
  styles <- idml_get_styles(icml, type = c("paragraph", "character"))
  expect_setequal(
    styles$self[!styles$is_default],
    c("ParagraphStyle/Header1", "ParagraphStyle/Paragraph", "CharacterStyle/Link")
  )
  expect_equal(
    styles$based_on[styles$self == "CharacterStyle/Link"],
    "CharacterStyle/$ID/[No character style]"
  )

  paragraphs <- idml_get_paragraphs(icml, unit = "paragraph")
  expect_equal(paragraphs$text, c("Title", "See the site", "Last"))
  expect_equal(
    paragraphs$paragraph_style,
    c("ParagraphStyle/Header1", "ParagraphStyle/Paragraph", "ParagraphStyle/Paragraph")
  )

  # The hyperlink objects are in the designmap
  expect_equal(
    xml2::xml_name(xml2::xml_children(icml@contents[["designmap.xml"]])),
    c("HyperlinkURLDestination", "Hyperlink")
  )
})

test_that("read_icml() checks the file", {
  expect_error(read_icml("nope.icml"), "existing file")

  file <- withr::local_tempfile(fileext = ".icml")
  writeLines("<Document/>", file)
  expect_error(read_icml(file), "one story")
})

test_that("idml_set_story() replaces the story and imports missing styles", {
  idml <- bundled_idml()
  story <- idml_get_stories(idml)$self[[1]]

  result <- idml_set_story(idml, story, icml_file())

  expect_equal(idml_get_stories(result)$self, story)
  paragraphs <- idml_get_paragraphs(result, unit = "paragraph")
  expect_equal(paragraphs$text, c("Title", "See the site", "Last"))

  # The template's own style is used, the missing ones are imported
  styles <- idml_get_styles(result, type = "paragraph")
  expect_true("ParagraphStyle/Header1" %in% styles$self)
  expect_equal(sum(styles$self == "ParagraphStyle/Paragraph"), 1)
  expect_true("CharacterStyle/Link" %in% idml_get_styles(result, type = "character")$self)

  usage <- idml_count_style_usage(result)
  expect_false(any(!usage$defined))

  # The story keeps its preferences
  preferences <- xml2::xml_find_all(result@contents$Stories[[1]], "//StoryPreference")
  expect_length(preferences, 1)
  expect_equal(xml2::xml_attr(preferences, "OpticalMarginAlignment"), "false")

  # The original is unchanged
  expect_equal(idml_get_paragraphs(idml, unit = "paragraph")$text, "")
})

test_that("idml_set_story() reads a path and writes a valid file", {
  idml <- bundled_idml()
  story <- idml_get_stories(idml)$self[[1]]
  result <- idml_set_story(idml, story, icml_file())

  file <- withr::local_tempfile(fileext = ".idml")
  write_idml(result, file)
  expect_equal(
    idml_get_paragraphs(read_idml(file), unit = "paragraph")$text,
    c("Title", "See the site", "Last")
  )
})

test_that("idml_set_story(styles = 'error') lists the missing styles", {
  idml <- bundled_idml()
  story <- idml_get_stories(idml)$self[[1]]

  expect_error(
    idml_set_story(idml, story, icml_file(), styles = "error"),
    "Header1"
  )
})

test_that("idml_set_story() maps styles of the content to the template", {
  idml <- bundled_idml()
  story <- idml_get_stories(idml)$self[[1]]

  result <- idml_set_story(
    idml, story, icml_file(),
    style_map = c(Header1 = "TableCaption", "CharacterStyle/Link" = "Italic")
  )

  paragraphs <- idml_get_paragraphs(result, unit = "paragraph")
  expect_equal(paragraphs$paragraph_style[[1]], "ParagraphStyle/TableCaption")
  expect_false("ParagraphStyle/Header1" %in% idml_get_styles(result, type = "paragraph")$self)
  expect_false("CharacterStyle/Link" %in% idml_get_styles(result, type = "character")$self)

  expect_error(
    idml_set_story(idml, story, icml_file(), style_map = c(Nope = "Paragraph")),
    "Can't find the style"
  )
  expect_error(
    idml_set_story(idml, story, icml_file(), style_map = c(Header1 = "Nope")),
    "Can't find one"
  )
  expect_error(
    idml_set_story(idml, story, icml_file(), style_map = c("Paragraph")),
    "named"
  )
})

test_that("idml_set_story() checks the story", {
  expect_error(idml_set_story(bundled_idml(), "nope", icml_file()), "Can't find the story")
})

test_that("idml_set_story() adds hyperlinks after the stories, and replaces them", {
  idml <- bundled_idml()
  story <- idml_get_stories(idml)$self[[1]]

  result <- idml_set_story(idml, story, icml_file())
  names <- xml2::xml_name(xml2::xml_children(result@contents[["designmap.xml"]]))
  link_position <- which(names == "Hyperlink")
  expect_length(link_position, 1)
  expect_equal(names[link_position - 1], "HyperlinkURLDestination")
  expect_equal(names[link_position - 2], "Story")

  # Setting the story again replaces the hyperlink
  again <- idml_set_story(result, story, icml_file())
  expect_length(xml2::xml_find_all(again@contents[["designmap.xml"]], "/*/Hyperlink"), 1)

  # Content without links removes them
  content <- read_icml(icml_file())
  xml2::xml_remove(xml2::xml_children(content@contents[["designmap.xml"]]))
  xml2::xml_remove(xml2::xml_find_all(content@contents$Stories[[1]], "//HyperlinkTextSource"))
  plain <- idml_set_story(result, story, content)
  expect_length(xml2::xml_find_all(plain@contents[["designmap.xml"]], "/*/*[starts-with(local-name(), 'Hyperlink')]"), 0)
})

test_that("idml_set_story() gives colliding ids and hyperlink keys new values", {
  idml <- bundled_idml()
  story <- idml_get_stories(idml)$self[[1]]
  used <- xml2::xml_text(xml2::xml_find_all(idml@contents$Spreads[[1]], "//@Self"))[[1]]

  result <- idml_set_story(idml, story, icml_file(extra_id = used))

  link <- xml2::xml_find_first(result@contents[["designmap.xml"]], "/*/Hyperlink")
  source <- xml2::xml_attr(link, "Source")
  expect_false(source == used)
  expect_length(xml2::xml_find_all(result@contents$Stories[[1]], sprintf("//*[@Self = '%s']", source)), 1)

  # Two different links get different keys
  second <- idml_set_story(result, story, icml_file(url = "https://example.org"))
  second <- idml_set_story(second, story, icml_file(url = "https://example.net"))
  keys <- xml2::xml_attr(xml2::xml_find_all(second@contents[["designmap.xml"]], "//*[@DestinationUniqueKey]"), "DestinationUniqueKey")
  expect_equal(anyDuplicated(keys[seq(1, length(keys), by = 2)]), 0)

  ids <- xml2::xml_text(xml2::xml_find_all(result@contents$Stories[[1]], "//@Self"))
  expect_equal(anyDuplicated(ids), 0)
})
