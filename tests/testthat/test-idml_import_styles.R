source_idml <- function() {
  xml <- sub(
    'Name="Heads:H1" PointSize="24"',
    'Name="Heads:H1" PointSize="24" FillColor="Color/Brand"',
    styles_xml, fixed = TRUE
  )
  idml <- idml_with_styles(paste0(xml, '
<RootCharacterStyleGroup Self="uc">
  <CharacterStyle Self="CharacterStyle/Accent" Name="Accent" FillColor="Color/Brand"/>
</RootCharacterStyleGroup>'))
  idml@contents[["Resources"]][["Graphic.xml"]] <- xml2::read_xml(paste0(
    '<idPkg:Graphic xmlns:idPkg="http://ns.adobe.com/AdobeInDesign/idml/1.0/packaging">',
    '<Color Self="Color/Brand" Name="Brand" Space="RGB" Model="Process" ColorValue="1 2 3"/>',
    '<Color Self="Color/Spot" Name="Spot" Space="CMYK" Model="Spot" ColorValue="0 0 0 1"/>',
    '<Ink Self="Ink/Spot" Name="Spot" TrapOrder="1"/>',
    '</idPkg:Graphic>'
  ))
  idml
}

target_idml <- function() {
  idml <- idml_with_styles('
<RootParagraphStyleGroup Self="t1">
  <ParagraphStyle Self="ParagraphStyle/$ID/[No paragraph style]" Name="$ID/[No paragraph style]" PointSize="12"/>
  <ParagraphStyle Self="ParagraphStyle/Body" Name="Body" PointSize="20"/>
</RootParagraphStyleGroup>
<RootCharacterStyleGroup Self="t2"/>
<RootObjectStyleGroup Self="t3"/>
<RootCellStyleGroup Self="t4"/>
<RootTableStyleGroup Self="t5"/>')
  idml@contents[["Resources"]][["Graphic.xml"]] <- xml2::read_xml(paste0(
    '<idPkg:Graphic xmlns:idPkg="http://ns.adobe.com/AdobeInDesign/idml/1.0/packaging">',
    '<Color Self="Color/Black" Name="Black" Space="CMYK" Model="Process" ColorValue="0 0 0 100"/>',
    '<Ink Self="Ink/$ID/Process Black" Name="$ID/Process Black" TrapOrder="4"/>',
    '<Swatch Self="Swatch/None" Name="None"/>',
    '</idPkg:Graphic>'
  ))
  idml
}

test_that("styles are imported with their dependencies and groups", {
  imported <- idml_import_styles(
    target_idml(), source_idml(),
    styles = "ParagraphStyle/Heads%3aH1"
  )
  styles <- idml_get_styles(imported)

  # H1 is based on Body, which exists: Body is not imported again
  expect_equal(sum(styles$self == "ParagraphStyle/Body"), 1)
  expect_equal(styles$point_size[styles$self == "ParagraphStyle/Body"], 20)
  h1 <- styles[styles$self == "ParagraphStyle/Heads%3aH1", ]
  expect_equal(h1$group, "Heads")
  expect_equal(h1$based_on, "ParagraphStyle/Body")

  # The color it uses is imported and the color of an unused spot is not
  colors <- idml_get_colors(imported)
  expect_true("Color/Brand" %in% colors$self)
  expect_false("Color/Spot" %in% colors$self)
  expect_true(all(idml_get_style_dependencies(imported)$target_defined))
})

test_that("everything of the chosen types is imported by default", {
  imported <- idml_import_styles(target_idml(), source_idml(), type = c("paragraph", "character"))
  styles <- idml_get_styles(imported)

  expect_true(all(c("ParagraphStyle/Heads%3aH1", "ParagraphStyle/Heads%3aSub%3aH2", "CharacterStyle/Accent") %in% styles$self))
  expect_false("ObjectStyle/Photo" %in% styles$self)
  expect_true(all(idml_get_style_dependencies(imported)$target_defined))
})

test_that("spot colors bring their ink in the right order", {
  from <- idml_update_styles(source_idml(), data.frame(self = "CharacterStyle/Accent", fill_color = "Color/Spot"))
  imported <- idml_import_styles(target_idml(), from, styles = "CharacterStyle/Accent")

  inks <- idml_get_inks(imported)
  expect_equal(inks$self, c("Ink/$ID/Process Black", "Ink/Spot"))
  expect_equal(inks$trap_order, c(4L, 5L))
  expect_equal(
    xml2::xml_name(xml2::xml_find_all(imported@contents$Resources[["Graphic.xml"]], "/*/*")),
    c("Color", "Color", "Ink", "Ink", "Swatch")
  )
})

test_that("on_conflict decides what happens to styles that exist", {
  from <- source_idml()
  target <- target_idml()

  skipped <- idml_import_styles(target, from, styles = "ParagraphStyle/Body")
  expect_equal(idml_get_styles(skipped)$point_size[idml_get_styles(skipped)$self == "ParagraphStyle/Body"], 20)

  overwritten <- idml_import_styles(target, from, styles = "ParagraphStyle/Body", on_conflict = "overwrite")
  s <- idml_get_styles(overwritten)
  expect_equal(s$point_size[s$self == "ParagraphStyle/Body"], 9.5)
  expect_equal(sum(s$self == "ParagraphStyle/Body"), 1)

  renamed <- idml_import_styles(
    target, from,
    styles = c("ParagraphStyle/Body", "ParagraphStyle/Heads%3aH1"),
    on_conflict = "rename"
  )
  s <- idml_get_styles(renamed, type = "paragraph")
  expect_true("ParagraphStyle/Body (imported)" %in% s$self)
  expect_equal(s$point_size[s$self == "ParagraphStyle/Body"], 20)
  expect_equal(s$name[s$self == "ParagraphStyle/Body (imported)"], "Body (imported)")
  # The imported H1 is based on the imported Body, not the one in the target
  expect_equal(s$based_on[s$self == "ParagraphStyle/Heads%3aH1"], "ParagraphStyle/Body (imported)")
  expect_true(all(idml_get_style_dependencies(renamed)$target_defined))
})

test_that("ids inside imported styles stay unique", {
  from <- source_idml()
  target <- target_idml()
  body <- xml2::xml_find_first(
    target@contents$Resources[["Styles.xml"]],
    "//ParagraphStyle[@Self = 'ParagraphStyle/Body']"
  )
  xml2::xml_add_child(body, "Dummy", Self = "e1")
  imported <- idml_import_styles(target, from, styles = "TOCStyle/Contents")
  ids <- xml2::xml_text(xml2::xml_find_all(imported@contents$Resources[["Styles.xml"]], "//@Self"))

  expect_false(anyDuplicated(ids) > 0)
  expect_true("TOCStyle/Contents" %in% idml_get_styles(imported, type = "toc")$self)
})

test_that("the original is unchanged and the result can be written", {
  target <- target_idml()
  before <- idml_get_styles(target)
  imported <- idml_import_styles(target, source_idml(), type = "paragraph")
  expect_equal(idml_get_styles(target), before)

  out <- withr::local_tempfile(fileext = ".idml")
  write_idml(imported, out)
  expect_equal(idml_get_styles(read_idml(out)), idml_get_styles(imported))
})

test_that("missing fonts are reported", {
  expect_message(
    idml_import_styles(target_idml(), source_idml(), styles = "ParagraphStyle/Body", on_conflict = "overwrite"),
    "Source Serif"
  )
})

test_that("idml_import_styles() reports problems", {
  expect_error(idml_import_styles(target_idml(), source_idml(), styles = "ParagraphStyle/Nope"), "Nope")
  expect_error(
    idml_import_styles(target_idml(), source_idml(), styles = "ParagraphStyle/$ID/[No paragraph style]"),
    "Built-in"
  )
  expect_error(idml_import_styles(target_idml(), "a.idml"), "idml")
})
