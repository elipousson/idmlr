stroke_idml <- function() {
  idml <- items_idml()
  idml@contents[["Resources"]][["Graphic.xml"]] <- xml2::read_xml('
    <idPkg:Graphic xmlns:idPkg="http://ns.adobe.com/AdobeInDesign/idml/1.0/packaging">
      <StrokeStyle Self="StrokeStyle/$ID/Solid" Name="$ID/Solid"/>
      <DashedStrokeStyle Self="StrokeStyle/Long dash" Name="Long dash" DashArray="12 6 3 6" StrokeCornerAdjustment="DashesAndGaps" EndCap="ButtEndCap"/>
      <DottedStrokeStyle Self="StrokeStyle/Dots" Name="Dots" DotArray="0 4"/>
      <StripedStrokeStyle Self="StrokeStyle/Stripes" Name="Stripes" StripeArray="0 33 66 100"/>
      <DashedStrokeStyle Self="StrokeStyle/Empty" Name="Empty"/>
    </idPkg:Graphic>')
  idml
}

test_that("idml_get_stroke_styles() reads every kind of stroke style", {
  strokes <- idml_get_stroke_styles(stroke_idml())

  expect_equal(strokes$self[[1]], "StrokeStyle/$ID/Solid")
  expect_equal(strokes$name, c("Solid", "Long dash", "Dots", "Stripes", "Empty"))
  expect_equal(strokes$type, c("preset", "dashed", "dotted", "striped", "dashed"))
  expect_equal(strokes$built_in, c(TRUE, FALSE, FALSE, FALSE, FALSE))
  expect_equal(strokes$pattern[[2]], c(12, 6, 3, 6))
  expect_equal(strokes$pattern[[3]], c(0, 4))
  expect_equal(strokes$pattern[[4]], c(0, 33, 66, 100))
  expect_null(strokes$pattern[[1]])
  expect_null(strokes$pattern[[5]])
  expect_equal(strokes$corner_adjustment[[2]], "DashesAndGaps")
  expect_equal(strokes$end_cap[[2]], "ButtEndCap")
  expect_true(is.na(strokes$end_cap[[1]]))
})

test_that("idml_get_stroke_styles() counts where each style is used", {
  idml <- stroke_idml()
  doc <- xml2::read_xml('
    <idPkg:Spread xmlns:idPkg="http://ns.adobe.com/AdobeInDesign/idml/1.0/packaging">
      <Spread Self="s">
        <Rectangle Self="a" StrokeType="StrokeStyle/Long dash"/>
        <Rectangle Self="b" StrokeType="StrokeStyle/Long dash"/>
        <Rectangle Self="c" StrokeType="StrokeStyle/$ID/Solid"/>
      </Spread>
    </idPkg:Spread>')
  idml@contents[["Spreads"]] <- list(Spread_x.xml = doc)
  idml@contents[["Resources"]][["Styles.xml"]] <- xml2::read_xml('
    <idPkg:Styles xmlns:idPkg="http://ns.adobe.com/AdobeInDesign/idml/1.0/packaging">
      <ObjectStyle Self="ObjectStyle/o" StrokeType="StrokeStyle/Long dash"/>
      <ObjectStyle Self="ObjectStyle/p"><Properties><StrokeType type="object">StrokeStyle/Dots</StrokeType></Properties></ObjectStyle>
    </idPkg:Styles>')

  strokes <- idml_get_stroke_styles(idml)

  expect_equal(strokes$n_page_items, c(1L, 2L, 0L, 0L, 0L))
  expect_equal(strokes$n_styles, c(0L, 1L, 1L, 0L, 0L))
})

test_that("idml_get_stroke_styles() works on the bundled file and with no Graphic part", {
  strokes <- idml_get_stroke_styles(bundled_idml())

  expect_true("Solid" %in% strokes$name)
  expect_true(all(strokes$built_in))
  expect_type(strokes$n_page_items, "integer")

  idml <- bundled_idml()
  idml@contents[["Resources"]][["Graphic.xml"]] <- NULL
  expect_equal(nrow(idml_get_stroke_styles(idml)), 0)
})
