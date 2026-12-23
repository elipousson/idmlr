#' Read an InCopy (ICML) file to an `idml` object
#'
#' [read_icml()] reads an ICML file, the single-story format that pandoc and
#' Quarto write for InDesign (`pandoc -t icml`), and returns an `idml` object
#' that holds the story and its styles. All the `idml_get_*()` functions
#' that read stories and styles work on the result, and it can be the `from`
#' of [idml_import_styles()] or the `content` of [idml_set_story()].
#'
#' The object is not a complete IDML package: it has no pages, spreads, or
#' resources besides the styles, and it can't be written with [write_idml()]
#' as a document.
#'
#' Some names in the ICML are changed to match what InDesign uses in an IDML
#' file:
#'
#' - pandoc's default styles `$ID/NormalCharacterStyle` and the unnamed
#'   character style become `CharacterStyle/$ID/[No character style]`,
#' - style references without the type prefix (e.g. `"Header1"`) get it
#'   (`"ParagraphStyle/Header1"`),
#' - paragraphs with an empty style name, which pandoc writes for a figure with
#'   several images, get `[Basic Paragraph]`,
#' - image frames with an object style lose pandoc's local stroke weight of 0, so
#'   the stroke of the object style is used,
#' - the `BasedOn` of a built-in style is a string, as in IDML.
#'
#' Hyperlinks (`Hyperlink` and the URL destinations) are kept in
#' `designmap.xml`, where IDML has them.
#'
#' @param file Path to an ICML file.
#' @inheritParams rlang::args_error_context
#' @returns An `idml` object with a "designmap.xml" part, the "Resources/Styles.xml"
#'   part, and one story in "Stories".
#' @seealso [idml_set_story()], [read_idml()]
#' @examples
#' icml <- tempfile(fileext = ".icml")
#' writeLines(
#'   c(
#'     '<Document DOMVersion="8.0" Self="doc">',
#'     '  <RootParagraphStyleGroup Self="p">',
#'     '    <ParagraphStyle Self="ParagraphStyle/Paragraph" Name="Paragraph"/>',
#'     "  </RootParagraphStyleGroup>",
#'     '  <Story Self="story">',
#'     '    <ParagraphStyleRange AppliedParagraphStyle="ParagraphStyle/Paragraph">',
#'     "      <CharacterStyleRange>",
#'     "        <Content>Hello</Content>",
#'     "      </CharacterStyleRange>",
#'     "    </ParagraphStyleRange>",
#'     "  </Story>",
#'     "</Document>"
#'   ),
#'   icml
#' )
#'
#' read_icml(icml)
#' @export
read_icml <- function(file, error_call = caller_env()) {
  if (!is_string(file) || !file.exists(file)) {
    cli_abort("{.arg file} must be an existing file.", call = error_call)
  }

  doc <- try_fetch(
    xml2::read_xml(file, options = c("NOBLANKS")),
    error = function(cnd) {
      cli_abort("Can't read {.file {basename(file)}} as XML.", parent = cnd, call = error_call)
    }
  )

  stories <- xml2::xml_find_all(doc, "/Document/Story")
  if (xml2::xml_name(doc) != "Document" || length(stories) != 1) {
    cli_abort(
      c(
        "{.file {basename(file)}} is not an ICML file with one story.",
        "i" = "An ICML file has a {.field Document} element with one {.field Story}."
      ),
      call = error_call
    )
  }

  ns <- 'xmlns:idPkg="http://ns.adobe.com/AdobeInDesign/idml/1.0/packaging"'
  story_id <- xml2::xml_attr(stories[[1]], "Self")
  if (is.na(story_id)) {
    story_id <- "story"
  }

  # Styles
  styles <- xml2::read_xml(sprintf("<idPkg:Styles %s/>", ns))
  for (root in xml2::xml_find_all(doc, "/Document/*[starts-with(local-name(), 'Root')]")) {
    xml2::xml_add_child(styles, root)
  }
  normalize_icml_styles(styles)

  # Story
  story_doc <- xml2::read_xml(sprintf("<idPkg:Story %s/>", ns))
  xml2::xml_add_child(story_doc, stories[[1]])
  normalize_icml_story(story_doc)

  dom_version <- xml2::xml_attr(doc, "DOMVersion")
  if (is.na(dom_version)) {
    dom_version <- "8.0"
  }

  # Hyperlinks go to the designmap, as in IDML
  designmap <- xml2::read_xml(sprintf('<Document %s DOMVersion="%s"/>', ns, dom_version))
  for (node in xml2::xml_find_all(doc, "/Document/*[starts-with(local-name(), 'Hyperlink')]")) {
    xml2::xml_add_child(designmap, node)
  }

  path <- normalizePath(dirname(file), winslash = "/", mustWork = TRUE)
  new_idml(
    file = basename(file),
    path = path,
    contents = list(
      mimetype = idml_mimetype,
      designmap.xml = designmap,
      Resources = list(Styles.xml = styles),
      Stories = stats::setNames(list(story_doc), sprintf("Story_%s.xml", story_id))
    ),
    entries = character(),
    error_call = error_call
  )
}

default_style_refs <- c(
  "$ID/NormalCharacterStyle" = "CharacterStyle/$ID/[No character style]",
  "CharacterStyle/" = "CharacterStyle/$ID/[No character style]",
  "CharacterStyle/$ID/NormalCharacterStyle" = "CharacterStyle/$ID/[No character style]"
)

style_ref_attrs <- c(
  AppliedParagraphStyle = "ParagraphStyle",
  AppliedCharacterStyle = "CharacterStyle",
  AppliedTableStyle = "TableStyle",
  AppliedCellStyle = "CellStyle",
  AppliedObjectStyle = "ObjectStyle"
)

#' A style reference with the type prefix of IDML
#' @noRd
normalize_style_ref <- function(value, prefix) {
  if (is.na(value) || !nzchar(value)) {
    return(value)
  }

  if (value %in% names(default_style_refs)) {
    return(default_style_refs[[value]])
  }

  if (startsWith(value, paste0(prefix, "/"))) value else paste0(prefix, "/", value)
}

#' Apply the style attributes of ICML content in IDML form, in place
#' @noRd
normalize_icml_story <- function(doc) {
  for (attr in names(style_ref_attrs)) {
    nodes <- xml2::xml_find_all(doc, sprintf("//*[@%s]", attr))
    for (node in nodes) {
      xml2::xml_set_attr(
        node, attr,
        normalize_style_ref(xml2::xml_attr(node, attr), style_ref_attrs[[attr]])
      )
    }
  }

  # pandoc does not encode the ":" of a style group in object styles
  for (node in xml2::xml_find_all(doc, "//*[contains(@AppliedObjectStyle, ':')]")) {
    self <- xml2::xml_attr(node, "AppliedObjectStyle")
    xml2::xml_set_attr(node, "AppliedObjectStyle", gsub(":", "%3a", self, fixed = TRUE))
  }

  # pandoc's image frames have a local stroke weight, which hides the stroke of
  # the object style
  for (node in xml2::xml_find_all(doc, "//Rectangle[@Self = 'uec' and @StrokeWeight = '0' and @AppliedObjectStyle]")) {
    xml2::xml_set_attr(node, "StrokeWeight", NULL)
  }

  # pandoc leaves the name empty in figures with several images
  for (node in xml2::xml_find_all(doc, "//ParagraphStyleRange[@AppliedParagraphStyle = '']")) {
    xml2::xml_set_attr(node, "AppliedParagraphStyle", "ParagraphStyle/$ID/NormalParagraphStyle")
  }

  # pandoc puts the paragraph break between paragraph ranges, but IDML has it
  # at the end of the last character range of the paragraph
  for (br in xml2::xml_find_all(doc, "/*/Story/Br")) {
    previous <- xml2::xml_find_first(br, "preceding-sibling::*[1]")
    if (inherits(previous, "xml_missing") || xml2::xml_name(previous) != "ParagraphStyleRange") {
      next
    }

    # In the last character range, or in a new one when the paragraph ends with
    # something else (like a hyperlink)
    children <- xml2::xml_children(previous)
    last <- if (length(children) > 0) children[[length(children)]]
    range <- if (!is.null(last) && xml2::xml_name(last) == "CharacterStyleRange") {
      last
    } else {
      xml2::xml_add_child(
        previous, "CharacterStyleRange",
        AppliedCharacterStyle = "CharacterStyle/$ID/[No character style]"
      )
    }
    xml2::xml_add_child(range, "Br")
    xml2::xml_remove(br)
  }

  invisible(doc)
}

#' Change ICML style definitions to IDML form, in place
#' @noRd
normalize_icml_styles <- function(doc) {
  # Default styles are built in, not defined
  defaults <- xml2::xml_find_all(
    doc,
    "//CharacterStyle[@Self = '$ID/NormalCharacterStyle' or @Self = 'CharacterStyle/' or @Name = '']"
  )
  xml2::xml_remove(defaults)

  for (prefix in unname(style_ref_attrs)) {
    for (node in xml2::xml_find_all(doc, sprintf("//%s", prefix))) {
      self <- xml2::xml_attr(node, "Self")
      if (identical(self, "$ID/NormalParagraphStyle")) {
        xml2::xml_set_attr(node, "Self", "ParagraphStyle/$ID/NormalParagraphStyle")
      } else {
        xml2::xml_set_attr(node, "Self", normalize_style_ref(self, prefix))
      }
      next_style <- xml2::xml_attr(node, "NextStyle")
      if (!is.na(next_style)) {
        xml2::xml_set_attr(node, "NextStyle", normalize_style_ref(next_style, prefix))
      }
    }
  }

  for (node in xml2::xml_find_all(doc, "//ObjectStyle[contains(@Self, ':')]")) {
    self <- xml2::xml_attr(node, "Self")
    xml2::xml_set_attr(node, "Self", gsub(":", "%3a", self, fixed = TRUE))
  }

  for (node in xml2::xml_find_all(doc, "//BasedOn")) {
    value <- trimws(xml2::xml_text(node))
    if (value == "$ID/None") {
      value <- "$ID/[None]" # object styles of pandoc
    }
    prefix <- xml2::xml_name(xml2::xml_find_first(node, "../.."))
    if (value %in% names(default_style_refs)) {
      value <- "$ID/[No character style]"
    }
    if (grepl("$ID/", value, fixed = TRUE)) {
      value <- sub("^[A-Za-z]+Style/", "", value)
      xml2::xml_set_attr(node, "type", "string")
    } else {
      value <- normalize_style_ref(value, prefix)
    }
    xml2::xml_text(node) <- value
  }

  invisible(doc)
}
