fonts_xml <- '
<FontFamily Self="f1" Name="Serif">
  <Font Self="f1a" FontFamily="Serif" Name="Serif Regular" PostScriptName="Serif-Regular" Status="Installed" FontStyleName="Regular" FontType="OpenTypeCFF" WritingScript="0" FullName="Serif" Version="Version 1.0"/>
  <Font Self="f1b" FontFamily="Serif" Name="Serif Bold" PostScriptName="Serif-Bold" Status="Substituted" FontStyleName="Bold" FontType="TrueType" WritingScript="0" FullName="Serif Bold" Version="Version 1.0"/>
</FontFamily>
<FontFamily Self="f2" Name="2000">
  <Font Self="f2a" FontFamily="2000" Name="2000 Regular" PostScriptName="2000" Status="Installed" FontStyleName="Regular" FontType="Type1" WritingScript="0" FullName="2000" Version="3"/>
</FontFamily>
<CompositeFont Self="c1" Name="Composite"/>'

test_that("idml_get_fonts() returns one row per font", {
  fonts <- idml_get_fonts(idml_with_resources(fonts = fonts_xml))

  expect_s3_class(fonts, "tbl_df")
  expect_equal(fonts$self, c("f1a", "f1b", "f2a"))
  expect_equal(fonts$family, c("Serif", "Serif", "2000"))
  expect_equal(fonts$font_style, c("Regular", "Bold", "Regular"))
  expect_equal(fonts$postscript_name, c("Serif-Regular", "Serif-Bold", "2000"))
  expect_equal(fonts$status, c("Installed", "Substituted", "Installed"))
  expect_equal(fonts$font_type, c("OpenTypeCFF", "TrueType", "Type1"))
})

test_that("font names and versions are not converted to numbers", {
  fonts <- idml_get_fonts(idml_with_resources(fonts = fonts_xml))

  expect_type(fonts$family, "character")
  expect_type(fonts$postscript_name, "character")
  expect_equal(fonts$version, c("Version 1.0", "Version 1.0", "3"))
  expect_equal(fonts$writing_script, c(0, 0, 0))
  expect_equal(
    names(fonts)[1:8],
    c("self", "family", "font_style", "name", "postscript_name", "full_name", "font_type", "status")
  )
})

test_that("idml_get_fonts() works on the bundled file", {
  fonts <- idml_get_fonts(bundled_idml())

  expect_equal(nrow(fonts), 73)
  expect_true("Minion Pro" %in% fonts$family)
  expect_false(anyDuplicated(fonts$self) > 0)
})

graphic_xml <- '
<Color Self="Color/Black" Model="Process" Space="CMYK" ColorValue="0 0 0 100" Name="Black" Visible="true"/>
<Color Self="Color/Brand" Model="Process" Space="RGB" ColorValue="115 91 67" Name="Brand" Visible="true"/>
<Color Self="Color/Gray" Model="Process" Space="RGB" ColorValue="0.5 0 255" Name="Odd" Visible="true"/>
<Tint Self="Tint/Brand 50" Name="Brand 50" BaseColor="Color/Brand" TintValue="50"/>
<Gradient Self="Gradient/u1" Type="Linear" Name="$ID/"/>
<Swatch Self="Swatch/None" Name="None"/>
<Ink Self="Ink/Cyan" Name="Cyan"/>
<StrokeStyle Self="StrokeStyle/Dash" Name="Dash"/>'

test_that("idml_get_colors() returns swatches and skips other resources", {
  colors <- idml_get_colors(idml_with_resources(graphic = graphic_xml))

  expect_equal(
    colors$self,
    c("Color/Black", "Color/Brand", "Color/Gray", "Tint/Brand 50", "Gradient/u1", "Swatch/None")
  )
  expect_equal(
    colors$color_type,
    c("color", "color", "color", "tint", "gradient", "swatch")
  )
  expect_equal(colors$name[[5]], "$ID/")
  expect_equal(colors$color_value[1:2], c("0 0 0 100", "115 91 67"))
  expect_equal(colors$base_color[[4]], "Color/Brand")
  expect_equal(colors$tint_value[[4]], 50)
})

test_that("hex codes are only calculated for RGB colors", {
  colors <- idml_get_colors(idml_with_resources(graphic = graphic_xml))

  expect_equal(colors$hex, c(NA, "#735B43", "#0000FF", NA, NA, NA))
})

test_that("idml_get_colors() works on the bundled file", {
  colors <- idml_get_colors(bundled_idml())

  expect_equal(nrow(colors), 16)
  expect_true("Color/Black" %in% colors$self)
  expect_false(anyDuplicated(colors$self) > 0)
})

test_that("colors referenced by styles can be found", {
  idml <- bundled_idml()
  styles <- idml_get_styles(idml)
  used <- stats::na.omit(c(styles$fill_color, styles$stroke_color))

  expect_true(all(used %in% idml_get_colors(idml)$self))
})

test_that("missing resource parts give a helpful error", {
  idml <- bundled_idml()
  idml@contents[["Resources"]][["Fonts.xml"]] <- NULL

  expect_error(idml_get_fonts(idml), "Resources/Fonts.xml")
})

ink_xml <- '
<Ink Self="Ink/$ID/Process Cyan" Name="$ID/Process Cyan" Angle="75" ConvertToProcess="false" Frequency="70" NeutralDensity="0.61" PrintInk="true" TrapOrder="1" InkType="Normal"/>
<Ink Self="Ink/PANTONE 429 C" Name="PANTONE 429 C" Angle="45" ConvertToProcess="true" Frequency="70" NeutralDensity="0.3674" PrintInk="false" TrapOrder="5" InkType="Normal" AliasInkName="Gray"/>
<Color Self="Color/Black" Name="Black" Space="CMYK" Model="Process" ColorValue="0 0 0 100"/>'

test_that("idml_get_inks() returns one row per ink", {
  inks <- idml_get_inks(idml_with_resources(graphic = ink_xml))

  expect_s3_class(inks, "tbl_df")
  expect_equal(inks$self, c("Ink/$ID/Process Cyan", "Ink/PANTONE 429 C"))
  expect_equal(inks$name, c("Process Cyan", "PANTONE 429 C"))
  expect_equal(inks$built_in, c(TRUE, FALSE))
  expect_equal(inks$ink_type, c("Normal", "Normal"))
  expect_equal(inks$alias_ink_name, c(NA, "Gray"))
  expect_equal(inks$convert_to_process, c(FALSE, TRUE))
  expect_equal(inks$print_ink, c(TRUE, FALSE))
  expect_equal(inks$angle, c(75, 45))
  expect_equal(inks$neutral_density, c(0.61, 0.3674))
  expect_equal(inks$trap_order, c(1L, 5L))
})

test_that("idml_get_inks() works without inks and on the bundled file", {
  expect_equal(nrow(idml_get_inks(idml_with_resources(graphic = "<Color Self='c' Name='c'/>"))), 0)

  inks <- idml_get_inks(bundled_idml())
  expect_true(all(c("Process Cyan", "Process Black") %in% inks$name))
})
