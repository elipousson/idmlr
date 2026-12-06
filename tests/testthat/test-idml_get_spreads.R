test_that("spreads are ordered by designmap.xml, not file name", {
  spreads <- idml_get_spreads(spreads_idml())

  expect_equal(spreads$self, c("sb", "sa"))
  expect_equal(spreads$file, c("Spread_b.xml", "Spread_a.xml"))
  expect_equal(spreads$order, 1:2)
  expect_equal(spreads$page_count, c(2L, 1L))
  expect_equal(spreads$binding_location, c(1L, 0L))
  expect_equal(spreads$allow_page_shuffle, c(TRUE, FALSE))
  expect_equal(spreads$item_transform, c("1 0 0 1 0 900", "1 0 0 1 0 0"))
})

test_that("parent pages include names, ordering, and based_on", {
  parents <- idml_get_parent_pages(spreads_idml())

  expect_equal(parents$self, c("mb", "ma"))
  expect_equal(parents$name, c("B-Wide", "A-Base"))
  expect_equal(parents$name_prefix, c("B", "A"))
  expect_equal(parents$base_name, c("Wide", "Base"))
  expect_equal(parents$based_on, c("ma", NA))
  expect_equal(parents$show_master_items, c(FALSE, TRUE))
})

test_that("pages link to their parent page by id and name", {
  pages <- idml_get_pages(spreads_idml(), from = "document")

  expect_equal(pages$self, c("p2", "p3", "p1"))
  expect_equal(pages$spread, c("sb", "sb", "sa"))
  expect_equal(pages$position, c(1L, 2L, 1L))
  expect_equal(pages$applied_master, c("ma", NA, "mb"))
  expect_equal(pages$applied_master_name, c("A-Base", NA, "B-Wide"))
  expect_equal(unique(pages$source), "document")
})

test_that("pages have bounds, size, and margin settings", {
  pages <- idml_get_pages(spreads_idml(), from = "document")

  expect_equal(pages$width, c(612, 612, 612))
  expect_equal(pages$height, c(792, 792, 792))
  expect_equal(pages$left, c(0, 612, 0))
  expect_equal(pages$margin_right, c(36, NA, NA))
  expect_equal(pages$column_count, c(2L, NA, NA))
  expect_equal(pages$column_gutter, c(18, NA, NA))
})

test_that("overrides are kept as a list", {
  pages <- idml_get_pages(spreads_idml(), from = "document")

  expect_equal(pages$override_count, c(0L, 0L, 2L))
  expect_equal(pages$overrides[[3]], c("x1", "x2"))
  expect_equal(pages$overrides[[1]], character())
})

test_that("pages can come from parent pages, document spreads, or both", {
  idml <- spreads_idml()

  both <- idml_get_pages(idml)
  parent <- idml_get_pages(idml, from = "parent")

  expect_equal(nrow(both), 5)
  expect_equal(parent$self, c("pb", "pa"))
  expect_equal(parent$applied_master, c("ma", NA))
  expect_equal(parent$width, c(1224, 612))
  expect_error(idml_get_pages(idml, from = "master"), "from")
})

test_that("files missing from designmap.xml are listed last", {
  idml <- spreads_idml()
  idml@contents[["designmap.xml"]] <- xml2::read_xml(
    '<idPkg:Wrapper xmlns:idPkg="http://ns.adobe.com/AdobeInDesign/idml/1.0/packaging"><idPkg:Spread src="Spreads/Spread_b.xml"/></idPkg:Wrapper>'
  )

  expect_equal(idml_get_spreads(idml)$self, c("sb", "sa"))
})

test_that("the getters work on the bundled file and with no spreads", {
  idml <- bundled_idml()

  expect_equal(nrow(idml_get_spreads(idml)), 1)
  expect_equal(idml_get_parent_pages(idml)$name, "A-Parent")
  expect_equal(idml_get_pages(idml, from = "document")$applied_master_name, "A-Parent")

  idml@contents[["Spreads"]] <- list()
  idml@contents[["MasterSpreads"]] <- list()

  expect_equal(nrow(idml_get_spreads(idml)), 0)
  expect_equal(nrow(idml_get_parent_pages(idml)), 0)
  expect_equal(nrow(idml_get_pages(idml)), 0)
})

test_that("idml_get_sections() reads sections from designmap.xml", {
  idml <- bundled_idml()
  sections <- idml_get_sections(idml)

  expect_s3_class(sections, "tbl_df")
  expect_gte(nrow(sections), 1)
  expect_named(
    sections,
    c(
      "self", "order", "name", "page_start", "page_start_name", "length",
      "continue_numbering", "page_number_start", "page_number_style",
      "include_prefix", "prefix", "marker", "alternate_layout"
    )
  )
  expect_equal(sections$order, seq_len(nrow(sections)))
  expect_type(sections$continue_numbering, "logical")
  expect_equal(sections$page_number_style[[1]], "Arabic")
})

test_that("idml_get_sections() handles numbering starts and missing sections", {
  idml <- spreads_idml()
  idml@contents[["designmap.xml"]] <- xml2::read_xml('
    <Document xmlns:idPkg="http://ns.adobe.com/AdobeInDesign/idml/1.0/packaging">
      <Section Self="s1" Length="2" Name="Front" ContinueNumbering="false" PageNumberStart="5"
        IncludeSectionPrefix="true" SectionPrefix="F-" Marker="" PageStart="p2">
        <Properties><PageNumberStyle type="enumeration">UpperRoman</PageNumberStyle></Properties>
      </Section>
      <Section Self="s2" Length="1" Name="" ContinueNumbering="true"
        IncludeSectionPrefix="false" PageStart="p1"/>
    </Document>')

  sections <- idml_get_sections(idml)

  expect_equal(sections$self, c("s1", "s2"))
  expect_equal(sections$page_start_name, c("1", "2"))
  expect_equal(sections$page_number_start, c(5L, NA))
  expect_equal(sections$page_number_style, c("UpperRoman", NA))
  expect_equal(sections$include_prefix, c(TRUE, FALSE))
  expect_equal(sections$prefix, c("F-", NA))

  idml@contents[["designmap.xml"]] <- xml2::read_xml("<Document/>")
  expect_equal(nrow(idml_get_sections(idml)), 0)
})
