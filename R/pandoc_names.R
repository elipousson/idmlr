#' The simpler names of paragraph styles of pandoc
#'
#' The same rules as `simplify_name()` in `inst/pandoc/icml-styles.lua`.
#' @param name Style names, or selves of paragraph styles without the prefix.
#' @returns A data frame with `name` and `alignment` (`NA` if there is none).
#' @noRd
simplify_style_name <- function(name) {
  alignments <- c("LeftAlign", "RightAlign", "CenterAlign")

  simplified <- lapply(strsplit(name, " > ", fixed = TRUE), function(parts) {
    kept <- character()
    alignment <- NA_character_
    previous <- ""
    for (part in parts) {
      last <- if (length(kept) > 0) kept[[length(kept)]] else ""
      in_table <- last %in% c("TablePar", "TableHeader")

      if (part == "first" && previous %in% c("BulList", "NumList")) {
        # Same style, with local numbering
      } else if (grepl("^beginsWith-[0-9]+$", part) && last == "NumList") {
        # Same style, with a local start number
      } else if (in_table && part %in% alignments) {
        alignment <- part
      } else if (in_table && part == "Paragraph") {
        # Same style
      } else if (in_table && part %in% c("TablePar", "TableHeader")) {
        kept[[length(kept)]] <- part
      } else {
        kept <- c(kept, part)
      }
      previous <- part
    }
    list(name = paste(kept, collapse = " > "), alignment = alignment)
  })

  data.frame(
    name = vapply(simplified, function(x) x$name, character(1)),
    alignment = vapply(simplified, function(x) x$alignment, character(1)),
    stringsAsFactors = FALSE
  )
}

#' Use the simpler style names in content from pandoc's ICML writer
#'
#' Header rows get the cell style "TableHeader". Merged cells and footer rows are
#' not in the ICML of pandoc, so only the pandoc writer of this package has them.
#' @param content An `idml` object from [read_icml()].
#' @returns A new `idml` object.
#' @noRd
simplify_pandoc_content <- function(content) {
  prefix <- "ParagraphStyle/"
  simplify <- function(self) simplify_style_name(substring(self, nchar(prefix) + 1))

  story <- xml2::read_xml(as.character(content@contents[["Stories"]][[1]]))
  for (range in xml2::xml_find_all(story, "//ParagraphStyleRange[starts-with(@AppliedParagraphStyle, 'ParagraphStyle/')]")) {
    self <- xml2::xml_attr(range, "AppliedParagraphStyle")
    simple <- simplify(self)
    xml2::xml_set_attr(range, "AppliedParagraphStyle", paste0(prefix, simple$name))
    if (!is.na(simple$alignment) && is.na(xml2::xml_attr(range, "Justification"))) {
      xml2::xml_set_attr(range, "Justification", simple$alignment)
    }
  }

  for (cell in xml2::xml_find_all(story, "//Table[@HeaderRowCount > 0]/Cell[@AppliedCellStyle = 'CellStyle/Cell']")) {
    row <- as.integer(sub("^.*:", "", xml2::xml_attr(cell, "Name")))
    if (!is.na(row) && row < as.integer(xml2::xml_attr(xml2::xml_parent(cell), "HeaderRowCount"))) {
      xml2::xml_set_attr(cell, "AppliedCellStyle", "CellStyle/TableHeader")
    }
  }
  # Image frames of pandoc, unless they have an object style
  for (frame in xml2::xml_find_all(story, "//Rectangle[@Self = 'uec' and not(@AppliedObjectStyle)]")) {
    paragraph <- xml2::xml_attr(xml2::xml_find_first(frame, "ancestor::ParagraphStyleRange[1]"), "AppliedParagraphStyle")
    name <- if (grepl("(^|/| > )Figure$", paragraph)) "Figure Image" else "Inline Image"
    xml2::xml_set_attr(frame, "AppliedObjectStyle", paste0("ObjectStyle/", name))
    xml2::xml_set_attr(frame, "StrokeWeight", NULL)
  }
  content@contents[["Stories"]][[1]] <- story

  styles <- content@contents[["Resources"]][["Styles.xml"]]
  if (is.null(styles)) {
    return(content)
  }
  styles <- xml2::read_xml(as.character(styles))
  nodes <- xml2::xml_find_all(styles, "//ParagraphStyle[starts-with(@Self, 'ParagraphStyle/')]")
  selves <- xml2::xml_attr(nodes, "Self")
  simple <- simplify(selves)
  new <- paste0(prefix, simple$name)

  # Several styles become the same one: keep its own definition, or the first
  defined <- selves[new == selves]
  for (i in which(new != selves)) {
    if (new[[i]] %in% defined) {
      xml2::xml_remove(nodes[[i]])
      next
    }
    xml2::xml_set_attr(nodes[[i]], "Self", new[[i]])
    xml2::xml_set_attr(nodes[[i]], "Name", simplify_style_name(xml2::xml_attr(nodes[[i]], "Name"))$name)
    if (!is.na(simple$alignment[[i]])) {
      xml2::xml_set_attr(nodes[[i]], "Justification", NULL)
    }
    defined <- c(defined, new[[i]])
  }

  define_header_cell(styles, defined)
  define_image_styles(styles, story)
  content@contents[["Resources"]][["Styles.xml"]] <- styles
  content
}

#' Add the object styles for image frames that are used, in place
#' @noRd
define_image_styles <- function(styles, story) {
  used <- unique(xml2::xml_attr(xml2::xml_find_all(story, "//Rectangle"), "AppliedObjectStyle"))
  defined <- xml2::xml_attr(xml2::xml_find_all(styles, "//ObjectStyle"), "Self")
  needed <- setdiff(intersect(paste0("ObjectStyle/", c("Figure Image", "Inline Image")), used), defined)
  if (length(needed) == 0) {
    return(invisible(styles))
  }

  root <- xml2::xml_find_first(styles, "/*/RootObjectStyleGroup")
  if (inherits(root, "xml_missing")) {
    root <- xml2::xml_add_child(styles, "RootObjectStyleGroup", Self = "pandoc_object_styles")
  }
  for (self in needed) {
    xml2::xml_add_child(root, xml2::read_xml(sprintf(
      paste0(
        '<ObjectStyle Self="%s" Name="%s" EnableFill="true" EnableStroke="true" ',
        'EnableStrokeAndCornerOptions="true" StrokeWeight="0"><Properties>',
        '<BasedOn type="string">$ID/[None]</BasedOn></Properties></ObjectStyle>'
      ),
      self, sub("^ObjectStyle/", "", self)
    )))
  }
  invisible(styles)
}

#' Add the cell style "TableHeader" next to pandoc's "Cell", in place
#' @noRd
define_header_cell <- function(styles, paragraph_styles) {
  cell <- xml2::xml_find_first(styles, "//CellStyle[@Self = 'CellStyle/Cell']")
  header <- xml2::xml_find_first(styles, "//CellStyle[@Self = 'CellStyle/TableHeader']")
  if (inherits(cell, "xml_missing") || !inherits(header, "xml_missing")) {
    return(invisible(styles))
  }

  text_style <- function(name) {
    self <- paste0("ParagraphStyle/", name)
    if (self %in% paragraph_styles) self else "ParagraphStyle/$ID/[No paragraph style]"
  }

  xml2::xml_set_attr(cell, "AppliedParagraphStyle", text_style("TablePar"))
  header <- xml2::read_xml(paste0(
    '<CellStyle Self="CellStyle/TableHeader" Name="TableHeader"><Properties>',
    '<BasedOn type="object">CellStyle/Cell</BasedOn></Properties></CellStyle>'
  ))
  xml2::xml_set_attr(header, "AppliedParagraphStyle", text_style("TableHeader"))
  xml2::xml_add_sibling(cell, header, .where = "after")
  invisible(styles)
}
