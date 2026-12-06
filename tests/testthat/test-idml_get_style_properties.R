test_that("explicit values are one row per style and simple property", {
  props <- idml_get_style_properties(
    idml_with_styles(styles_xml),
    type = "paragraph"
  )

  expect_s3_class(props, "tbl_df")
  expect_named(
    props,
    c("style_type", "self", "property", "value", "property_group", "defined_in")
  )

  body <- props[props$self == "ParagraphStyle/Body", ]
  expect_setequal(body$property, c("next_style", "point_size", "applied_font"))
  expect_equal(body$value[body$property == "point_size"], "9.5")
  expect_equal(body$property_group[body$property == "applied_font"], "Basic character formats")
  expect_true(all(props$defined_in == props$self))
})

test_that("list properties are not included", {
  props <- idml_get_style_properties(idml_with_styles(styles_xml))

  expect_false("tab_list" %in% props$property)
})

test_that("values are returned as stored, not reformatted", {
  xml <- '
  <RootParagraphStyleGroup Self="u1">
    <ParagraphStyle Self="ParagraphStyle/A" Name="A" PointSize="100000" Ligatures="true"/>
  </RootParagraphStyleGroup>'
  props <- idml_get_style_properties(idml_with_styles(xml), type = "paragraph")

  expect_equal(props$value[props$property == "point_size"], "100000")
  expect_equal(props$value[props$property == "ligatures"], "true")
})

test_that("resolved values follow based_on and record where they are defined", {
  props <- idml_get_style_properties(
    idml_with_styles(styles_xml),
    type = "paragraph",
    values = "resolved"
  )

  h1 <- props[props$self == "ParagraphStyle/Heads%3aH1", ]
  size <- h1[h1$property == "point_size", ]
  font <- h1[h1$property == "applied_font", ]
  ligatures <- h1[h1$property == "ligatures", ]

  # H1 sets its own point size
  expect_equal(size$value, "24")
  expect_equal(size$defined_in, "ParagraphStyle/Heads%3aH1")
  # applied_font comes from Body, ligatures from the root style via Body
  expect_equal(font$value, "Source Serif")
  expect_equal(font$defined_in, "ParagraphStyle/Body")
  expect_equal(ligatures$value, "true")
  expect_equal(ligatures$defined_in, "ParagraphStyle/$ID/[No paragraph style]")
  # one row per property for each style
  expect_false(any(duplicated(props[c("self", "property")])))
})

test_that("resolved values work for styles that set no properties", {
  props <- idml_get_style_properties(
    idml_with_styles(styles_xml),
    type = "paragraph",
    values = "resolved"
  )

  h2 <- props[props$self == "ParagraphStyle/Heads%3aSub%3aH2", ]
  # H2 has no based_on, so it has only its own (zero) properties
  expect_equal(nrow(h2), 0)
})

test_that("circular based_on references do not loop forever", {
  xml <- '
  <RootParagraphStyleGroup Self="u1">
    <ParagraphStyle Self="ParagraphStyle/A" Name="A" PointSize="10">
      <Properties><BasedOn type="object">ParagraphStyle/B</BasedOn></Properties>
    </ParagraphStyle>
    <ParagraphStyle Self="ParagraphStyle/B" Name="B" Tracking="5">
      <Properties><BasedOn type="object">ParagraphStyle/A</BasedOn></Properties>
    </ParagraphStyle>
  </RootParagraphStyleGroup>'
  props <- idml_get_style_properties(
    idml_with_styles(xml),
    type = "paragraph",
    values = "resolved"
  )

  expect_setequal(props$property[props$self == "ParagraphStyle/A"], c("point_size", "tracking"))
})

test_that("values must be one of the supported strategies", {
  expect_error(idml_get_style_properties(bundled_idml(), values = "all"), "values")
})

test_that("every paragraph and character property has a group", {
  styles <- idml_get_styles(bundled_idml(), type = c("paragraph", "character"))
  props <- setdiff(
    names(styles),
    c("style_type", "self", "name", "group", "based_on", "is_default", "properties")
  )

  expect_false("Other" %in% style_property_group(props))
})

test_that("style_property_group() uses the first matching rule", {
  expect_equal(
    style_property_group(c("point_size", "rule_above_color", "underline", "underline_color", "made_up")),
    c("Basic character formats", "Paragraph rules", "Basic character formats", "Underline options", "Other")
  )
})
