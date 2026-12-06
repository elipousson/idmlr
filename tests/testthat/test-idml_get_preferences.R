test_that("idml_get_preferences() returns long-format preferences", {
  prefs <- idml_get_preferences(bundled_idml())

  expect_named(prefs, c("preference", "property", "value", "type"))
  expect_gt(nrow(prefs), 100)
  expect_true("TextDefault" %in% prefs$preference)
  expect_false(anyNA(prefs$value))

  text <- prefs[prefs$preference == "TextDefault", ]
  expect_equal(text$value[text$property == "point_size"], "12")
  expect_equal(text$value[text$property == "justification"], "LeftAlign")
})

test_that("idml_get_preferences() includes properties stored as child elements", {
  grid <- idml_get_preferences(bundled_idml(), preference = "GridPreference")

  expect_equal(unique(grid$preference), "GridPreference")
  expect_equal(grid$value[grid$property == "grid_color"], "LightGray")
  expect_equal(grid$type[grid$property == "grid_color"], "enumeration")
  expect_true(is.na(grid$type[grid$property == "document_grid_shown"]))
})

test_that("idml_get_preferences() skips nested properties", {
  idml <- bundled_idml()
  idml@contents[["Resources"]][["Preferences.xml"]] <- xml2::read_xml('
    <idPkg:Preferences xmlns:idPkg="http://ns.adobe.com/AdobeInDesign/idml/1.0/packaging">
      <TextDefault PointSize="10">
        <Properties>
          <Leading type="unit">14</Leading>
          <TabList type="list"><ListItem type="record"><Alignment type="enumeration">LeftAlign</Alignment></ListItem></TabList>
        </Properties>
      </TextDefault>
    </idPkg:Preferences>')

  prefs <- idml_get_preferences(idml)

  expect_equal(prefs$property, c("point_size", "leading"))
  expect_equal(prefs$value, c("10", "14"))
  expect_equal(prefs$type, c(NA, "unit"))
})

test_that("idml_get_preferences() validates preference and handles no part", {
  expect_error(idml_get_preferences(bundled_idml(), preference = 1), "preference")

  expect_equal(
    nrow(idml_get_preferences(bundled_idml(), preference = "Nope")),
    0
  )

  idml <- bundled_idml()
  idml@contents[["Resources"]][["Preferences.xml"]] <- NULL
  expect_equal(nrow(idml_get_preferences(idml)), 0)
})
