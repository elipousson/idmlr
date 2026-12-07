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
