# Writes inst/pandoc/styles-standard.icml and styles-simple.icml: the styles for
# the content of pandoc-styles.md, without the content, from pandoc's ICML writer
# and from the writer of this package. Run from the package root.
#
# pandoc bases all styles on [Basic Paragraph]. Here they are based on each other,
# with only what differs from the base, so that a change to BulList also changes
# nested lists. The resolved look has to stay the same.
character_bases <- c(
  "Bold Code" = "Code", "Code Italic" = "Code", "Code Link" = "Code",
  "Bold Link" = "Link", "Italic Link" = "Link", "Bold Italic" = "Bold"
)

# The name of the style to base a style on, or NA
base_name <- function(name, names) {
  if (name %in% names(character_bases)) {
    return(character_bases[[name]])
  }
  parts <- strsplit(name, " > ", fixed = TRUE)[[1]]
  n <- length(parts)
  if (name == "TableHeader") {
    return("TablePar")
  }
  if (n == 1) {
    return(NA_character_)
  }

  lists <- c("BulList", "NumList")
  base <- if ("subParagraph" %in% parts) {
    "Paragraph" # no bullet or number
  } else if ("first" %in% parts) {
    setdiff(parts, "first")
  } else if (parts[[1]] == "TablePar" || (parts[[n]] == "Paragraph" && parts[[n - 1]] %in% lists)) {
    parts[-n]
  } else {
    parts[-1] # a list or paragraph inside something else
  }
  base <- paste(base, collapse = " > ")
  stopifnot(base %in% names)
  base
}

values <- function(node) {
  attrs <- xml2::xml_attrs(node)
  properties <- xml2::xml_find_all(node, "./Properties/*[not(self::BasedOn)]")
  c(
    attrs[setdiff(names(attrs), c("Self", "Name"))],
    stats::setNames(as.character(properties), xml2::xml_name(properties))
  )
}

write_styles <- function(writer, file) {
  icml <- tempfile(fileext = ".icml")
  system2("pandoc", c("-s", "-t", writer, "data-raw/pandoc-styles.md", "-o", icml))

  doc <- xml2::read_xml(icml, options = "NOBLANKS")
  xml2::xml_remove(xml2::xml_find_all(doc, "/Document/Story/* | /Document/*[starts-with(local-name(), 'Hyperlink')]"))
  xml2::xml_remove(xml2::xml_find_all(doc, "//comment()"))

  for (element in c("ParagraphStyle", "CharacterStyle")) {
    nodes <- xml2::xml_find_all(doc, sprintf("//%s[starts-with(@Self, '%s/') and @Name != '']", element, element))
    names <- xml2::xml_attr(nodes, "Name")
    original <- stats::setNames(lapply(nodes, values), names)
    bases <- vapply(names, base_name, character(1), names = names)

    for (i in which(!is.na(bases))) {
      own <- original[[i]]
      inherited <- original[[bases[[i]]]]
      # Inherited values that the style did not have would change its look
      stopifnot(all(names(inherited) %in% names(own)))

      for (same in names(own)[own == inherited[names(own)] & names(own) %in% names(inherited)]) {
        xml2::xml_set_attr(nodes[[i]], same, NULL)
        xml2::xml_remove(xml2::xml_find_all(nodes[[i]], paste0("./Properties/", same)))
      }
      based_on <- xml2::xml_find_first(nodes[[i]], "./Properties/BasedOn")
      xml2::xml_text(based_on) <- paste0(element, "/", bases[[i]])
    }
  }

  # Header, body, and footer rows of the table style
  table <- xml2::xml_find_first(doc, "//TableStyle[@Name = 'Table']")
  if (length(xml2::xml_find_all(doc, "//CellStyle[@Name = 'TableFooter']")) > 0) {
    xml2::xml_set_attrs(table, c(
      Self = "TableStyle/Table", Name = "Table",
      HeaderRegionSameAsBodyRegion = "false", FooterRegionSameAsBodyRegion = "false",
      HeaderRegionCellStyle = "CellStyle/TableHeader", BodyRegionCellStyle = "CellStyle/Cell",
      FooterRegionCellStyle = "CellStyle/TableFooter"
    ))
  }

  xml2::write_xml(doc, file)
}

write_styles("icml", "inst/pandoc/styles-standard.icml")
write_styles("inst/pandoc/icml-styles.lua", "inst/pandoc/styles-simple.icml")
