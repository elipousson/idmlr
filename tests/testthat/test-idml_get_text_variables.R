test_that("idml_get_text_variables() reads the document's variables", {
  vars <- idml_get_text_variables(bundled_idml())

  expect_named(
    vars,
    c(
      "self", "order", "name", "variable_type", "text_before", "text_after",
      "format", "scope", "applied_paragraph_style", "applied_character_style",
      "search_strategy", "change_case", "delete_end_punctuation",
      "include_path", "include_extension", "contents", "n_instances"
    )
  )
  expect_equal(nrow(vars), 10)
  expect_equal(vars$order, 1:10)
  expect_true("MatchParagraphStyleType" %in% vars$variable_type)

  header <- vars[vars$name == "Running Header", ]
  expect_equal(header$applied_paragraph_style, "ParagraphStyle/$ID/NormalParagraphStyle")
  expect_equal(header$search_strategy, "FirstOnPage")
  expect_false(header$delete_end_punctuation)
  expect_equal(header$n_instances, 0L)
})

test_that("idml_get_text_variables() reads settings by type and counts uses", {
  idml <- idml_with_story('
    <ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/P"><CharacterStyleRange>
      <TextVariableInstance Self="i1" Name="Title" ResultText="Hi" AssociatedTextVariable="tv1"/>
      <TextVariableInstance Self="i2" Name="Title" ResultText="Hi" AssociatedTextVariable="tv1"/>
    </CharacterStyleRange></ParagraphStyleRange>')
  idml@contents[["designmap.xml"]] <- xml2::read_xml('
    <Document xmlns:idPkg="http://ns.adobe.com/AdobeInDesign/idml/1.0/packaging">
      <TextVariable Self="tv1" Name="Title" VariableType="CustomTextType">
        <CustomTextVariablePreference><Properties><Contents type="string">Hello</Contents></Properties></CustomTextVariablePreference>
      </TextVariable>
      <TextVariable Self="tv2" Name="File" VariableType="FileNameType">
        <FileNameVariablePreference TextBefore="[" TextAfter="]" IncludePath="false" IncludeExtension="true"/>
      </TextVariable>
      <TextVariable Self="tv3" Name="Bare" VariableType="XrefChapterNumberType"/>
    </Document>')

  vars <- idml_get_text_variables(idml)

  expect_equal(vars$contents, c("Hello", NA, NA))
  expect_equal(vars$text_before, c(NA, "[", NA))
  expect_equal(vars$include_extension, c(NA, TRUE, NA))
  expect_equal(vars$include_path, c(NA, FALSE, NA))
  expect_equal(vars$n_instances, c(2L, 0L, 0L))

  idml@contents[["designmap.xml"]] <- xml2::read_xml("<Document/>")
  expect_equal(nrow(idml_get_text_variables(idml)), 0)
})
