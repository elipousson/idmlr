test_that("idml_get_layers() reads layers from designmap.xml", {
  layers <- idml_get_layers(bundled_idml())

  expect_named(
    layers,
    c(
      "self", "order", "name", "visible", "locked", "printable", "ignore_wrap",
      "show_guides", "lock_guides", "layer_color", "n_items"
    )
  )
  expect_equal(layers$name, "Layer 1")
  expect_equal(layers$order, 1L)
  expect_true(layers$visible)
  expect_false(layers$locked)
  expect_equal(layers$layer_color, "LightBlue")
  expect_type(layers$n_items, "integer")
})

test_that("idml_get_layers() counts page items per layer", {
  idml <- items_idml()
  idml@contents[["designmap.xml"]] <- xml2::read_xml('
    <Document xmlns:idPkg="http://ns.adobe.com/AdobeInDesign/idml/1.0/packaging">
      <Layer Self="l1" Name="Text" Visible="true" Locked="true" Printable="false"/>
      <Layer Self="l2" Name="Empty" Visible="false"/>
    </Document>')

  layers <- idml_get_layers(idml)
  items <- idml_get_page_items(idml)

  expect_equal(layers$self, c("l1", "l2"))
  expect_equal(layers$n_items, c(sum(items$item_layer %in% "l1"), 0L))
  expect_gt(layers$n_items[[1]], 0)
  expect_equal(layers$locked, c(TRUE, NA))
  expect_equal(layers$printable, c(FALSE, NA))
  expect_equal(layers$visible, c(TRUE, FALSE))
  expect_equal(layers$layer_color, c(NA_character_, NA_character_))
})

test_that("idml_get_layers() returns no rows without layers", {
  idml <- bundled_idml()
  idml@contents[["designmap.xml"]] <- xml2::read_xml("<Document/>")

  expect_equal(nrow(idml_get_layers(idml)), 0)
})
