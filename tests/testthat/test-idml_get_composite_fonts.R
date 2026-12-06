composite_xml <- '
<CompositeFont Self="CompositeFont/$ID/[No composite font]" Name="$ID/[No composite font]">
  <CompositeFontEntry Self="e1" Name="$ID/Kanji" FontStyle="$ID/R" RelativeSize="100" HorizontalScale="100" VerticalScale="100" Locked="true" ScaleOption="true" BaselineShift="0">
    <Properties><AppliedFont type="string">Kozuka Mincho Pr6N</AppliedFont></Properties>
  </CompositeFontEntry>
  <CompositeFontEntry Self="e2" Name="$ID/Numbers" FontStyle="$ID/Regular" RelativeSize="90" HorizontalScale="100" VerticalScale="100" CustomCharacters="0123456789" Locked="false" ScaleOption="false" BaselineShift="-2.5">
    <Properties><AppliedFont type="string">Minion Pro</AppliedFont></Properties>
  </CompositeFontEntry>
</CompositeFont>
<CompositeFont Self="c2" Name="Empty"/>'

test_that("idml_get_composite_fonts() returns one row per entry", {
  fonts <- idml_get_composite_fonts(idml_with_resources(fonts = composite_xml))

  expect_s3_class(fonts, "tbl_df")
  expect_equal(nrow(fonts), 3)
  expect_equal(fonts$name, c("[No composite font]", "[No composite font]", "Empty"))
  expect_equal(fonts$built_in, c(TRUE, TRUE, FALSE))
  expect_equal(fonts$entry_self, c("e1", "e2", NA))
  expect_equal(fonts$entry_name, c("Kanji", "Numbers", NA))
  expect_equal(fonts$applied_font, c("Kozuka Mincho Pr6N", "Minion Pro", NA))
  expect_equal(fonts$font_style, c("R", "Regular", NA))
  expect_equal(fonts$custom_characters, c(NA, "0123456789", NA))
  expect_equal(fonts$relative_size, c(100, 90, NA))
  expect_equal(fonts$baseline_shift, c(0, -2.5, NA))
  expect_equal(fonts$scale_option, c(TRUE, FALSE, NA))
  expect_equal(fonts$locked, c(TRUE, FALSE, NA))
})

test_that("idml_get_composite_fonts() works without composite fonts", {
  fonts <- idml_get_composite_fonts(idml_with_resources(fonts = "<FontFamily Self='f' Name='A'/>"))

  expect_equal(nrow(fonts), 0)
  expect_true(all(c("self", "entry_name", "applied_font") %in% names(fonts)))
})

test_that("idml_get_composite_fonts() works on the bundled file", {
  fonts <- idml_get_composite_fonts(bundled_idml())

  expect_true("[No composite font]" %in% fonts$name)
  expect_true(all(fonts$built_in))
})
