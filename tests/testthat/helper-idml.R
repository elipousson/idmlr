bundled_idml <- function() {
  read_idml(system.file("idml/letter_portrait_standard.idml", package = "idmlr"))
}

# Replace the stories in the bundled idml with a story built from `xml`
idml_with_story <- function(xml) {
  idml <- bundled_idml()
  doc <- xml2::read_xml(paste0(
    '<idPkg:Story xmlns:idPkg="http://ns.adobe.com/AdobeInDesign/idml/1.0/packaging">',
    xml,
    "</idPkg:Story>"
  ))
  idml@contents[["Stories"]] <- list(Story_test.xml = doc)
  idml
}

# Replace the styles in the bundled idml with `xml` (the contents of the
# <idPkg:Styles> element)
idml_with_styles <- function(xml) {
  idml <- bundled_idml()
  doc <- xml2::read_xml(paste0(
    '<idPkg:Styles xmlns:idPkg="http://ns.adobe.com/AdobeInDesign/idml/1.0/packaging">',
    xml,
    "</idPkg:Styles>"
  ))
  idml@contents[["Resources"]][["Styles.xml"]] <- doc
  idml
}

# A small set of styles with nested groups, inheritance, list properties,
# object style options, a cell style, and a TOC style
styles_xml <- '
<RootParagraphStyleGroup Self="u1">
  <ParagraphStyle Self="ParagraphStyle/$ID/[No paragraph style]" Name="$ID/[No paragraph style]" PointSize="12" Ligatures="true">
    <Properties><Leading type="enumeration">Auto</Leading></Properties>
  </ParagraphStyle>
  <ParagraphStyle Self="ParagraphStyle/Body" Name="Body" NextStyle="ParagraphStyle/Body" PointSize="9.5">
    <Properties>
      <BasedOn type="string">$ID/[No paragraph style]</BasedOn>
      <AppliedFont type="string">Source Serif</AppliedFont>
      <TabList type="list">
        <ListItem type="record">
          <Alignment type="enumeration">LeftAlign</Alignment>
          <Position type="unit">36</Position>
        </ListItem>
      </TabList>
    </Properties>
  </ParagraphStyle>
  <ParagraphStyleGroup Self="ParagraphStyleGroup/$ID/Heads" Name="$ID/Heads">
    <ParagraphStyle Self="ParagraphStyle/Heads%3aH1" Name="Heads:H1" PointSize="24">
      <Properties><BasedOn type="object">ParagraphStyle/Body</BasedOn></Properties>
    </ParagraphStyle>
    <ParagraphStyleGroup Self="ParagraphStyleGroup/Heads%3aSub" Name="Heads:Sub">
      <ParagraphStyle Self="ParagraphStyle/Heads%3aSub%3aH2" Name="Heads:Sub:H2"/>
    </ParagraphStyleGroup>
  </ParagraphStyleGroup>
</RootParagraphStyleGroup>
<RootObjectStyleGroup Self="u2">
  <ObjectStyle Self="ObjectStyle/Photo" Name="Photo" EmitCss="true">
    <Properties><BasedOn type="object">ObjectStyle/$ID/[None]</BasedOn></Properties>
    <TextFramePreference VerticalJustification="CenterAlign" TextColumnCount="2"/>
  </ObjectStyle>
</RootObjectStyleGroup>
<RootCellStyleGroup Self="u3">
  <CellStyle Self="CellStyle/Body" Name="Body" AppliedParagraphStyle="ParagraphStyle/Body"/>
</RootCellStyleGroup>
<TOCStyle Self="TOCStyle/Contents" Name="Contents" Title="Contents">
  <TOCStyleEntry Self="e1" Name="Heads:H1" Level="1"/>
  <TOCStyleEntry Self="e2" Name="Heads:Sub:H2" Level="2"/>
</TOCStyle>'

# Replace the spreads, parent pages and designmap of the bundled idml. The
# designmap lists the spread files in reverse alphabetical order to test that
# order comes from designmap.xml.
spreads_idml <- function() {
  idml <- bundled_idml()
  wrap <- function(xml) {
    xml2::read_xml(paste0(
      '<idPkg:Wrapper xmlns:idPkg="http://ns.adobe.com/AdobeInDesign/idml/1.0/packaging">',
      xml,
      "</idPkg:Wrapper>"
    ))
  }

  idml@contents[["MasterSpreads"]] <- list(
    MasterSpread_a.xml = wrap('
      <MasterSpread Self="ma" Name="A-Base" NamePrefix="A" BaseName="Base" PageCount="1" ShowMasterItems="true">
        <Page Self="pa" Name="A" AppliedMaster="n" GeometricBounds="0 0 792 612">
          <MarginPreference ColumnCount="2" ColumnGutter="18" Top="54" Bottom="72" Left="54" Right="54"/>
        </Page>
      </MasterSpread>'),
    MasterSpread_b.xml = wrap('
      <MasterSpread Self="mb" Name="B-Wide" NamePrefix="B" BaseName="Wide" PageCount="1" ShowMasterItems="false">
        <Page Self="pb" Name="B" AppliedMaster="ma" GeometricBounds="0 0 792 1224"/>
      </MasterSpread>')
  )
  idml@contents[["Spreads"]] <- list(
    Spread_a.xml = wrap('
      <Spread Self="sa" PageCount="1" BindingLocation="0" ShowMasterItems="true" AllowPageShuffle="false" ItemTransform="1 0 0 1 0 0">
        <Page Self="p1" Name="2" AppliedMaster="mb" OverrideList="x1 x2" GeometricBounds="0 0 792 612"/>
      </Spread>'),
    Spread_b.xml = wrap('
      <Spread Self="sb" PageCount="2" BindingLocation="1" ShowMasterItems="true" AllowPageShuffle="true" ItemTransform="1 0 0 1 0 900">
        <Page Self="p2" Name="1" AppliedMaster="ma" OverrideList="" GeometricBounds="0 0 792 612">
          <MarginPreference ColumnCount="2" ColumnGutter="18" Top="54" Bottom="72" Left="54" Right="36"/>
        </Page>
        <Page Self="p3" Name="3" AppliedMaster="n" GeometricBounds="0 612 792 1224"/>
      </Spread>')
  )
  idml@contents[["designmap.xml"]] <- wrap('
    <idPkg:MasterSpread src="MasterSpreads/MasterSpread_b.xml"/>
    <idPkg:MasterSpread src="MasterSpreads/MasterSpread_a.xml"/>
    <idPkg:Spread src="Spreads/Spread_b.xml"/>
    <idPkg:Spread src="Spreads/Spread_a.xml"/>')

  idml
}

# A document spread with two pages (side by side) and a parent page, containing
# a group with a transformed child, a threaded pair of text frames, a frame on
# the pasteboard, and a frame that spans both pages.
items_idml <- function() {
  idml <- spreads_idml()
  rect <- function(x0, y0, x1, y1) {
    point <- function(x, y) sprintf('<PathPointType Anchor="%s %s" LeftDirection="%s %s" RightDirection="%s %s"/>', x, y, x, y, x, y)
    paste0(
      "<Properties><PathGeometry><GeometryPathType PathOpen=\"false\"><PathPointArray>",
      point(x0, y0), point(x0, y1), point(x1, y1), point(x1, y0),
      "</PathPointArray></GeometryPathType></PathGeometry></Properties>"
    )
  }
  wrap <- function(xml) {
    xml2::read_xml(paste0(
      '<idPkg:Wrapper xmlns:idPkg="http://ns.adobe.com/AdobeInDesign/idml/1.0/packaging">',
      xml,
      "</idPkg:Wrapper>"
    ))
  }

  # Pages are 612 x 792, left page at x in [-612, 0] and right at [0, 612]
  idml@contents[["Spreads"]] <- list(
    Spread_b.xml = wrap(paste0('
      <Spread Self="sb" PageCount="2" BindingLocation="1" ShowMasterItems="true" AllowPageShuffle="true" ItemTransform="1 0 0 1 0 900">
        <Page Self="p2" Name="1" AppliedMaster="ma" GeometricBounds="0 0 792 612" ItemTransform="1 0 0 1 -612 -396"/>
        <Page Self="p3" Name="2" AppliedMaster="n" GeometricBounds="0 0 792 612" ItemTransform="1 0 0 1 0 -396"/>
        <TextFrame Self="t1" ParentStory="s1" PreviousTextFrame="n" NextTextFrame="t2" ItemLayer="l1" Locked="false" Visible="true" AppliedObjectStyle="ObjectStyle/Body" Name="Main" FillColor="Color/Black" StrokeWeight="2" ItemTransform="1 0 0 1 -500 -300">',
        rect(0, 0, 100, 50), '</TextFrame>
        <TextFrame Self="t2" ParentStory="s1" PreviousTextFrame="t1" NextTextFrame="n" ItemLayer="l1" Locked="true" Visible="false" ItemTransform="1 0 0 1 100 -300">',
        rect(0, 0, 100, 50), '</TextFrame>
        <Group Self="g1" ItemLayer="l1" ItemTransform="1 0 0 1 10 20">
          <Rectangle Self="r1" ItemLayer="l1" ItemTransform="2 0 0 2 0 0">',
        rect(0, 0, 10, 10), '<Image Self="i1"><Link LinkResourceURI="file:logo.png"/></Image>
          </Rectangle>
          <Oval Self="o1" ItemLayer="l1" ItemTransform="1 0 0 1 0 0">', rect(100, 100, 120, 130), '</Oval>
        </Group>
        <TextFrame Self="t3" ParentStory="s2" PreviousTextFrame="n" NextTextFrame="n" ItemLayer="l1" ItemTransform="1 0 0 1 -50 200">',
        rect(0, 0, 100, 50), '</TextFrame>
        <TextFrame Self="t4" ParentStory="s3" PreviousTextFrame="n" NextTextFrame="n" ItemLayer="l1" ItemTransform="1 0 0 1 900 0">',
        rect(0, 0, 100, 50), "</TextFrame>
      </Spread>"
    ))
  )
  idml@contents[["MasterSpreads"]] <- list(
    MasterSpread_a.xml = wrap(paste0('
      <MasterSpread Self="ma" Name="A-Base" NamePrefix="A" BaseName="Base" PageCount="1">
        <Page Self="pa" Name="A" AppliedMaster="n" GeometricBounds="0 0 792 612" ItemTransform="1 0 0 1 -306 -396"/>
        <TextFrame Self="mt1" ParentStory="ms1" PreviousTextFrame="n" NextTextFrame="n" ItemTransform="1 0 0 1 -200 350">',
        rect(0, 0, 100, 20), "</TextFrame>
      </MasterSpread>"
    ))
  )
  idml@contents[["designmap.xml"]] <- wrap(
    '<idPkg:MasterSpread src="MasterSpreads/MasterSpread_a.xml"/><idPkg:Spread src="Spreads/Spread_b.xml"/>'
  )

  idml
}

idml_with_resources <- function(fonts = NULL, graphic = NULL) {
  idml <- bundled_idml()
  wrap <- function(xml, name) {
    xml2::read_xml(paste0(
      '<idPkg:', name, ' xmlns:idPkg="http://ns.adobe.com/AdobeInDesign/idml/1.0/packaging">',
      xml,
      "</idPkg:", name, ">"
    ))
  }

  if (!is.null(fonts)) {
    idml@contents[["Resources"]][["Fonts.xml"]] <- wrap(fonts, "Fonts")
  }

  if (!is.null(graphic)) {
    idml@contents[["Resources"]][["Graphic.xml"]] <- wrap(graphic, "Graphic")
  }

  idml
}
