#' Replace the content of a story with content from an ICML file
#'
#' [idml_set_story()] puts the text of an ICML file (see [read_icml()]) into a
#' story of an `idml` object, in place of what the story held. This is how to
#' reflow a document written in Markdown into an InDesign template: pandoc or
#' Quarto write the ICML (`pandoc -t icml`), and the text frames of the
#' template, which hold the story, do the layout.
#'
#' The story keeps its `Self` and its story preferences, so the text frames
#' that show it, and anything else that refers to it, are not changed.
#' Paragraphs, tables, footnotes, anchored images, and hyperlinks of the new
#' content replace the old content. Hyperlinks of the old content, and their
#' destinations if nothing else uses them, are removed from `designmap.xml`.
#'
#' @section Styles:
#' The content refers to styles by `self`, such as `"ParagraphStyle/Header1"`.
#' Use `style_map` to change the styles the content uses to styles of the
#' template, for example `c("ParagraphStyle/Header1" = "ParagraphStyle/Heading 1")`.
#' Names (`"Header1"`) can be used in place of `self` if they are only used by
#' one type of style. The mapping is applied first.
#'
#' Styles the content still uses that are not defined in `idml` are then handled
#' by `styles`:
#'
#' - `"import"`: they are copied from the content with
#'   [idml_import_styles()], including the styles and colors they depend on.
#'   Styles that exist in `idml` are never changed.
#' - `"error"`: it is an error if there are any.
#'
#' @section Style names from pandoc and Quarto:
#' pandoc names the styles itself (`"Header1"`, `"BulList > first"`), and the
#' `custom-style` of a div only goes in front of them: a paragraph in
#' `::: {custom-style="Body Text"}` has the style `"Body Text > Paragraph"`.
#'
#' The simplest way to use them is a template with styles of the same names, which
#' then works like a reference document for Word: the look of the styles comes
#' from the template. [idml_add_pandoc_styles()] adds them to a template.
#'
#' @section Simpler style names:
#' pandoc's ICML writer has more styles than InDesign needs. With
#' `pandoc_names = "simple"`, these are changed before `style_map` is applied, so
#' use the simple names in `style_map`:
#'
#' - The first item of a list has the same style as the others: `"BulList"`, not
#'   `"BulList > first"`. For space around a list but not between its items, set
#'   the space between paragraphs with the same style in InDesign (CC 2019 or
#'   later). `"NumList > beginsWith-3"` is `"NumList"`. The numbers do not change.
#' - Text in tables has the style `"TablePar"` or `"TableHeader"`, with the
#'   alignment as local formatting, in place of
#'   `"TablePar > TableHeader > RightAlign"` and so on. Cells in the header row
#'   have the cell style `"TableHeader"`, and others `"Cell"`.
#'
#' - Frames of images have the object style `"Figure Image"` (in a figure) or
#'   `"Inline Image"`, unless they have an `object-style`.
#'
#' `overrides = "clear"` also removes the alignment.
#'
#' @section The pandoc writer:
#' pandoc's ICML writer does not support merged cells, more than one header row,
#' footer rows, a `custom-style` for a cell, or alt text, alignment, or a
#' width in percent for images. This package has a writer for
#' pandoc that does. It is the file
#' `system.file("pandoc/icml-styles.lua", package = "idmlr")`:
#'
#' ```sh
#' pandoc -s -t icml-styles.lua doc.md -o doc.icml
#' ```
#'
#' It writes the simple names (see above), with the cell style `"TableFooter"` for
#' footer rows, so `pandoc_names` makes no difference. Put
#' `idml-pandoc-names: standard` in the metadata of the document to get the same
#' ICML as from pandoc. [icml_document()] uses the writer for R Markdown, and
#' [idml_use_quarto()] adds a format that uses it to a Quarto project. With Quarto's
#' own `format: icml`, use `pandoc_names = "simple"`.
#'
#' The writer can also use the names of a template, with a file as described in
#' "Styles of a template with other names", for example to place the ICML in
#' InDesign directly:
#'
#' ```sh
#' pandoc -s -t icml-styles.lua --metadata-file styles.yml doc.md -o doc.icml
#' ```
#'
#' pandoc reads the names as Markdown, so for the writer, put a name with
#' characters that mean something in Markdown in backticks
#' (`` "`Note -- small`" ``). `style_map` removes the backticks.
#'
#' @section Styles of a template with other names:
#' For a template with other names, list the styles to use instead in a YAML file,
#' which can be shared by all documents for the template:
#'
#' ```yaml
#' idml-styles:
#'   paragraph:
#'     Header1: "Headings:Heading 1"
#'     "Body Text > Paragraph": Body Text
#'   character:
#'     Bold: Strong
#' ```
#'
#' The keys are `paragraph`, `character`, `table`, `cell`, and `object`. A style in a style
#' group is `"Group:Style"`. Use the file as the `style_map`, with ICML from
#' `pandoc -t icml` or from Quarto's `format: icml`. Styles in the file that the
#' content does not have are skipped, but it is an error if the content has a
#' style and `idml` lacks the style to use instead. [idml_check_content()] shows
#' both.
#'
#' @section Local formatting (overrides):
#' ICML from pandoc has formatting applied directly to text on top of the
#' styles, which InDesign shows as overrides: for example `NumberingContinue`
#' (so a list restarts) on the first paragraph of a list, and `Position =
#' "Superscript"` on a footnote marker. `overrides` decides what happens to it:
#'
#' - `"keep"` (default) keeps all of it.
#' - `"clear"` removes everything on paragraph and character ranges except the
#'   applied styles. Lists no longer restart, so a second numbered list continues
#'   the numbering of the first; use `override_map` first for what should become
#'   a style.
#'
#' `override_map` turns a local formatting attribute into a style, before
#' `overrides` is applied. It is a named character vector with names like
#' `"Position=Superscript"` (an attribute and its value) and values that are
#' styles, for example `c("Position=Superscript" = "CharacterStyle/Superscript")`.
#' Ranges with the attribute get the style and lose the attribute. Character
#' styles are only applied to ranges that have no character style yet. Styles
#' that are not in `idml` are imported like other styles (see above).
#'
#' @section Images:
#' Images in the content are links to files. pandoc and Quarto write the links as
#' they are in the Markdown file, usually relative to it, but InDesign needs to
#' know where the files are, so links to relative paths are changed to full
#' paths in `image_dir`. There is a warning if a file does not exist. Links to web
#' addresses are not changed. Use [idml_copy_links()] to collect the files of a
#' document in one folder.
#'
#' pandoc gives images the size of the file, or the `width` and `height` in the
#' Markdown file. With `fit_images = TRUE`, images that are wider than the text
#' frames of the story (a column of the narrowest one) or higher than the highest
#' one are made smaller to fit. Smaller images are not changed. Indents of
#' paragraphs and the width of table cells are not taken into account.
#'
#' Some programs write PNG and JPEG files without a resolution, such as R's default
#' PNG device on macOS, which Quarto uses for plots. pandoc uses 72 pixels per inch
#' for those, which is too large for most plots: set `image_dpi` to the resolution of
#' the plots (96 is the default in Quarto). It is not used for images with another
#' size in the ICML, from the file or from a `width`. PDF and SVG files always have
#' the right size, so they are better for plots: `fig-format: pdf` in Quarto, or
#' the formats from [idml_use_quarto()] and [icml_document()], where it is the
#' default.
#'
#' With pandoc 3.9.0.1 or later, `![](map.png){object-style="Photo"}` gives the frame of
#' an image the object style `"Photo"`. Object styles are mapped and imported like
#' other styles. The size of the frame does not come from the object style.
#'
#' pandoc's ICML writer ignores a width in percent, and leaves out the alt text.
#' The pandoc writer of this package (see "The pandoc writer") supports both:
#'
#' - `![](map.png){width=50%}` is half the width of a column of the text frame.
#'   The story needs a text frame before the content is added. To place the ICML in
#'   InDesign directly, give the width of the text in the metadata, such as
#'   `idml-text-width: 6.5in`.
#' - The alt text of an image is in its Object Export Options in InDesign. For a
#'   figure, where the text in the brackets is the caption, use
#'   `![Caption](map.png){alt="Alt text"}`. A figure without it has no alt text, so
#'   the caption is not read twice. `fig-alt` works too.
#' - `![Caption](map.png){fig-align="center"}` aligns the paragraphs with the image
#'   and the caption. The values are `left`, `center`, and `right`.
#'
#' @section What is not handled:
#' Only one story of the
#' content is used. IDs of the content are renumbered if the template already
#' uses them. The new `idml` has not been opened in InDesign.
#'
#' @inheritParams idml_get_xml
#' @param story The `self` of the story to replace (see [idml_get_stories()]).
#' @param content An `idml` object from [read_icml()], or the path to an ICML
#'   file.
#' @param styles What to do with styles of the content that are not defined in
#'   `idml`: `"import"` (default) or `"error"`.
#' @param overrides What to do with local formatting of the content: `"keep"`
#'   (default) or `"clear"`.
#' @param override_map A named character vector that maps an attribute and its
#'   value (`"Position=Superscript"`) to a paragraph or character style.
#' @param style_map A named character vector that maps styles of the content
#'   (the names) to styles of `idml` (the values), or the path to a YAML file
#'   with `idml-styles` (see "Styles of a template with other names"). Reading a
#'   file needs the yaml12 package.
#' @param image_dir The folder that links to images in `content` are relative to.
#'   Defaults to the folder of the ICML file. Set it to the folder of the Markdown
#'   file if that is a different one.
#' @param fit_images Whether to make images that are larger than the text frames
#'   smaller (see "Images").
#' @param image_dpi The resolution of PNG and JPEG images that do not have one in the
#'   file, for example the `dpi` of plots from R (see "Images"). `NULL` (default)
#'   for 72, as in pandoc.
#' @param pandoc_names The names to use for styles of content from pandoc:
#'   `"standard"` (default) keeps the names that pandoc's ICML writer gives them,
#'   and `"simple"` changes them (see "Simpler style names"). Use the same as in
#'   [idml_add_pandoc_styles()].
#' @returns A new `idml` object.
#' @seealso [idml_add_pandoc_styles()], [idml_check_content()],
#'   [idml_copy_links()], [read_icml()], [idml_import_styles()], [idml_get_stories()]
#' @examples
#' idml <- read_idml(system.file("idml/letter_portrait_standard.idml", package = "idmlr"))
#'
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
#' story <- idml_get_stories(idml)$self[[1]]
#' idml_get_paragraphs(idml_set_story(idml, story, icml))
#' @export
idml_set_story <- function(idml,
                           story,
                           content,
                           styles = c("import", "error"),
                           style_map = NULL,
                           overrides = c("keep", "clear"),
                           override_map = NULL,
                           image_dir = NULL,
                           fit_images = TRUE,
                           image_dpi = NULL,
                           pandoc_names = c("standard", "simple"),
                           error_call = caller_env()) {
  validate_idml(idml, error_call = error_call)
  check_string(story, call = error_call)
  styles <- arg_match(styles, error_call = error_call)
  overrides <- arg_match(overrides, error_call = error_call)
  pandoc_names <- arg_match(pandoc_names, error_call = error_call)
  check_character(override_map, allow_null = TRUE, allow_na = FALSE, call = error_call)
  if (length(override_map) > 0 && (!is_named(override_map) || !all(grepl("^[A-Za-z]+=.+$", names(override_map))))) {
    cli_abort(
      "{.arg override_map} must be a named character vector with names like {.val Position=Superscript}.",
      call = error_call
    )
  }
  check_style_map(style_map, error_call = error_call)
  check_string(image_dir, allow_null = TRUE, call = error_call)
  check_bool(fit_images, call = error_call)
  check_number_decimal(image_dpi, min = 1, allow_null = TRUE, allow_infinite = FALSE, call = error_call)
  if (!is.null(image_dir) && !dir.exists(image_dir)) {
    cli_abort("{.arg image_dir} must be an existing folder.", call = error_call)
  }

  if (is_string(content)) {
    content <- read_icml(content, error_call = error_call)
  }
  validate_idml(content, error_call = error_call)

  if (is.null(content@contents[["Stories"]][[1]])) {
    cli_abort("{.arg content} has no story.", call = error_call)
  }
  if (pandoc_names == "simple") {
    content <- simplify_pandoc_content(content)
  }
  content_doc <- content@contents[["Stories"]][[1]]

  part <- find_story_part(idml, story)
  if (is.na(part)) {
    cli_abort("Can't find the story {.val {story}} in {.arg idml}.", call = error_call)
  }

  if (is_style_map_file(style_map)) {
    style_map <- read_style_map(style_map, content, error_call = error_call)
  }

  new_doc <- xml2::read_xml(as.character(content_doc))
  if (length(style_map) > 0) {
    map <- resolve_style_map(style_map, content, idml, error_call = error_call)
    replace_references(new_doc, map)
  }

  resolve_content_links(new_doc, image_dir %||% content@path)
  apply_image_dpi(new_doc, image_dpi)
  fit_content_images(new_doc, story_text_size(idml, story), fit = fit_images)

  map_overrides(new_doc, override_map, error_call)
  if (overrides == "clear") {
    clear_overrides(new_doc)
  }

  # Styles the content needs
  used <- applied_styles(new_doc)$self
  defined <- idml_get_styles(idml, type = names(style_types), error_call = error_call)$self
  missing <- setdiff(used, defined)

  if (length(missing) > 0) {
    available <- idml_get_styles(content, type = names(style_types), error_call = error_call)$self
    unknown <- setdiff(missing, available)

    if (length(unknown) > 0 || styles == "error") {
      cli_abort(
        c(
          "The content uses styles that are not in {.arg idml}: {.val {missing}}.",
          if (styles == "error") {
            c("i" = "Use {.arg style_map} to use styles of {.arg idml}, or {.code styles = \"import\"}.")
          } else {
            c("x" = "{.val {unknown}} {?is/are} not defined in the content either.")
          }
        ),
        call = error_call
      )
    }

    idml <- idml_import_styles(idml, content, styles = missing, error_call = error_call)
  }

  # Clear the story
  doc <- xml2::read_xml(as.character(idml@contents[["Stories"]][[part]]))
  old <- xml2::xml_find_first(doc, "/*/Story")
  removed <- xml2::xml_attr(
    xml2::xml_find_all(old, ".//HyperlinkTextSource | .//HyperlinkTextDestination"), "Self"
  )

  designmap <- idml@contents[["designmap.xml"]]
  if (!is.null(designmap)) {
    designmap <- xml2::read_xml(as.character(designmap))
    remove_hyperlinks(designmap, removed)
  }

  for (child in xml2::xml_find_all(old, "./*[not(self::StoryPreference or self::InCopyExportOption)]")) {
    xml2::xml_remove(child)
  }

  idml@contents[["Stories"]][[part]] <- doc
  if (!is.null(designmap)) {
    idml@contents[["designmap.xml"]] <- designmap
  }

  # Hyperlinks of the content
  new_story <- xml2::xml_find_first(new_doc, "/*/Story")
  links <- xml2::read_xml("<links/>")
  content_map <- content@contents[["designmap.xml"]]
  if (!is.null(content_map)) {
    for (node in xml2::xml_find_all(content_map, "/*/*[starts-with(local-name(), 'Hyperlink')]")) {
      xml2::xml_add_child(links, node)
    }
  }

  if (length(xml2::xml_children(links)) > 0 && is.null(designmap)) {
    cli_abort("{.arg idml} has no {.file designmap.xml} to put hyperlinks in.", call = error_call)
  }

  ids <- new.env()
  ids$used <- unique(unlist(lapply(flatten_parts(idml@contents), function(part) {
    if (inherits(part, "xml_document")) xml2::xml_text(xml2::xml_find_all(part, "//@Self"))
  })))

  add_content_ids(idml, new_story, links, ids)

  for (child in xml2::xml_find_all(new_story, "./*[not(self::StoryPreference or self::InCopyExportOption)]")) {
    xml2::xml_add_child(old, child)
  }

  if (!is.null(designmap)) {
    insert_hyperlinks(designmap, links)
  }

  validate_idml(idml, error_call = error_call)
  idml
}

#' Change links to relative paths to full paths, in place
#' @noRd
resolve_content_links <- function(doc, dir) {
  nodes <- xml2::xml_find_all(doc, "//Link[@LinkResourceURI]")
  paths <- link_uri_to_path(xml2::xml_attr(nodes, "LinkResourceURI"))

  relative <- !is.na(paths) & !is_absolute_path(paths)
  dir <- normalizePath(dir, winslash = "/", mustWork = TRUE)
  paths[relative] <- file.path(dir, sub("^(\\./)+", "", paths[relative]))
  for (i in which(relative)) {
    xml2::xml_set_attr(nodes[[i]], "LinkResourceURI", path_to_link_uri(paths[[i]]))
  }

  missing <- unique(paths[!is.na(paths) & !file.exists(paths)])
  if (length(missing) > 0) {
    cli_warn(c(
      "Can't find {length(missing)} image{?s} of the content: {.file {missing}}.",
      "i" = "Use {.arg image_dir} if the images are relative to another folder."
    ))
  }

  invisible(doc)
}

#' The name of the part in "Stories" with a story
#' @noRd
find_story_part <- function(idml, story) {
  parts <- idml@contents[["Stories"]] %||% list()
  selves <- vapply(
    parts,
    function(doc) xml2::xml_attr(xml2::xml_find_first(doc, "/*/Story"), "Self"),
    character(1)
  )

  names(parts)[match(story, selves)]
}

#' The styles applied in a story, with how often, without built-in styles
#' @noRd
applied_styles <- function(doc) {
  applied <- lapply(names(style_ref_attrs), function(attr) {
    self <- xml2::xml_attr(xml2::xml_find_all(doc, sprintf("//*[@%s]", attr)), attr)
    self <- self[!grepl("$ID/", self, fixed = TRUE)]
    count <- table(factor(self, levels = unique(self)))
    data.frame(
      style_type = rep(names(style_types)[style_types == style_ref_attrs[[attr]]], length(count)),
      self = unique(self),
      count = as.integer(count),
      stringsAsFactors = FALSE
    )
  })

  vctrs::vec_rbind(!!!applied)
}

style_types <- c(
  paragraph = "ParagraphStyle", character = "CharacterStyle",
  table = "TableStyle", cell = "CellStyle", object = "ObjectStyle"
)

#' Check that a style map is a named vector or an existing file
#' @noRd
check_style_map <- function(style_map, error_call) {
  check_character(style_map, allow_null = TRUE, allow_na = FALSE, call = error_call)
  if (length(style_map) == 0 || is_named(style_map)) {
    return(invisible())
  }
  if (!is_string(style_map) || !file.exists(style_map)) {
    cli_abort(
      "{.arg style_map} must be a named character vector or the path to an existing YAML file.",
      call = error_call
    )
  }
}

#' @noRd
is_style_map_file <- function(style_map) {
  length(style_map) > 0 && !is_named(style_map)
}

#' Read the `idml-styles` of a YAML file as a style map of selves
#'
#' The file is shared by the documents for a template, so styles that `content`
#' does not use are left out.
#' @noRd
read_style_map <- function(file, content, error_call) {
  styles <- read_style_file(file, error_call = error_call)
  used <- applied_styles(content@contents[["Stories"]][[1]])$self

  map <- character()
  for (i in seq_len(nrow(styles))) {
    map[intersect(c(styles$from[[i]], styles$from_encoded[[i]]), used)] <- styles$to[[i]]
  }

  map
}

#' Read the `idml-styles` of a YAML file
#'
#' The `:` between a group and a style is encoded in the `self` of a style, but
#' not by pandoc, so there are two forms of `from`.
#' @returns A data frame with `style_type` and the selves `from`,
#'   `from_encoded`, and `to`.
#' @noRd
read_style_file <- function(file, error_call) {
  check_installed("yaml12", reason = "to read `style_map` from a file.", call = error_call)

  styles <- try_fetch(
    yaml12::read_yaml(file),
    error = function(cnd) {
      cli_abort("Can't read {.file {basename(file)}} as YAML.", parent = cnd, call = error_call)
    }
  )

  styles <- if (is.list(styles)) styles[["idml-styles"]]
  if (!is.list(styles) || !is_named(styles) || !all(names(styles) %in% names(style_types))) {
    cli_abort(
      c(
        "{.file {basename(file)}} must have {.field idml-styles} with style names by type.",
        "i" = "The types are {.or {.field {names(style_types)}}}."
      ),
      call = error_call
    )
  }

  encode <- function(name) gsub(":", "%3a", name, fixed = TRUE)

  rows <- list()
  for (type in names(styles)) {
    names <- styles[[type]]
    valid <- is.list(names) && is_named(names) && all(vapply(
      names,
      function(name) (is_string(name) && nzchar(name)) || (is.numeric(name) && length(name) == 1),
      logical(1)
    ))
    if (!valid) {
      cli_abort(
        "{.field {type}} in {.file {basename(file)}} must have one style name for each style.",
        call = error_call
      )
    }

    # pandoc reads the names as Markdown, where backticks keep them as they are
    to <- sub("^`(.*)`$", "\\1", vapply(names, as.character, character(1)))
    rows[[type]] <- data.frame(
      style_type = type,
      from = paste0(style_types[[type]], "/", names(names)),
      from_encoded = paste0(style_types[[type]], "/", encode(names(names))),
      to = paste0(style_types[[type]], "/", encode(to)),
      stringsAsFactors = FALSE
    )
  }

  vctrs::vec_rbind(!!!unname(rows))
}

#' Map names or selves of styles of the content to those of a document
#' @noRd
resolve_style_map <- function(style_map, content, idml, error_call) {
  types <- names(style_types)
  from <- idml_get_styles(content, type = types, error_call = error_call)
  to <- idml_get_styles(idml, type = types, error_call = error_call)

  find <- function(styles, key, type = NULL) {
    found <- styles[styles$self == key | styles$name == key, ]
    if (!is.null(type)) {
      found <- found[found$style_type == type, ]
    }
    found
  }

  map <- character()
  for (i in seq_along(style_map)) {
    source <- find(from, names(style_map)[[i]])
    if (nrow(source) != 1) {
      cli_abort(
        if (nrow(source) == 0) {
          "Can't find the style {.val {names(style_map)[[i]]}} in {.arg content}."
        } else {
          "{.val {names(style_map)[[i]]}} is the name of more than one style in {.arg content}: use its {.field self}."
        },
        call = error_call
      )
    }

    target <- find(to, style_map[[i]], source$style_type)
    if (nrow(target) != 1) {
      cli_abort(
        c(
          "Can't find one {source$style_type} style {.val {style_map[[i]]}} in {.arg idml}."
        ),
        call = error_call
      )
    }

    map[[source$self]] <- target$self
  }

  map
}

#' Remove the hyperlinks that use removed sources and destinations, in place
#' @noRd
remove_hyperlinks <- function(designmap, removed) {
  if (length(removed) == 0) {
    return(invisible(designmap))
  }

  link_destination <- function(link) {
    xml2::xml_text(xml2::xml_find_first(link, "./Properties/Destination"))
  }

  dropped <- character()
  for (link in xml2::xml_find_all(designmap, "/*/Hyperlink")) {
    source <- xml2::xml_attr(link, "Source")
    destination <- link_destination(link)

    if (source %in% removed || destination %in% removed) {
      dropped <- c(dropped, destination)
      xml2::xml_remove(link)
    }
  }

  # Destinations that no hyperlink uses any more
  remaining <- vapply(xml2::xml_find_all(designmap, "/*/Hyperlink"), link_destination, character(1))
  orphans <- setdiff(dropped, remaining)
  for (node in xml2::xml_find_all(designmap, "/*/*[starts-with(local-name(), 'Hyperlink')][@Self]")) {
    if (xml2::xml_attr(node, "Self") %in% orphans) {
      xml2::xml_remove(node)
    }
  }

  invisible(designmap)
}

#' Give the objects of new content ids that are not used by the document
#'
#' Hyperlink destinations that the document already has (the same URL) are
#' reused, and the destinations get keys that are unique in the document.
#' @noRd
add_content_ids <- function(idml, story, links, ids) {
  designmap <- idml@contents[["designmap.xml"]]
  keys <- character()

  if (!is.null(designmap)) {
    existing <- xml2::xml_find_all(designmap, "/*/*[@DestinationUniqueKey and @Self]")
    keys <- stats::setNames(
      xml2::xml_attr(existing, "DestinationUniqueKey"),
      xml2::xml_attr(existing, "Self")
    )

    for (node in xml2::xml_find_all(links, "/*/HyperlinkURLDestination")) {
      if (xml2::xml_attr(node, "Self") %in% names(keys)) {
        xml2::xml_remove(node)
      }
    }
  }

  renamed <- character()
  nodes <- c(
    as.list(xml2::xml_find_all(story, ".//*[@Self]")),
    as.list(xml2::xml_find_all(links, "/*/*[@Self]"))
  )

  for (node in nodes) {
    id <- xml2::xml_attr(node, "Self")
    if (id %in% ids$used) {
      prefix <- if (xml2::xml_name(node) == "HyperlinkTextDestination") "HyperlinkTextDestination/" else ""
      new_id <- paste0(prefix, unused_id(ids$used))
      xml2::xml_set_attr(node, "Self", new_id)
      renamed[[id]] <- new_id
      id <- new_id
    }
    ids$used <- c(ids$used, id)
  }

  for (link in xml2::xml_find_all(links, "/*/Hyperlink")) {
    source <- xml2::xml_attr(link, "Source")
    if (source %in% names(renamed)) {
      xml2::xml_set_attr(link, "Source", renamed[[source]])
    }

    destination <- xml2::xml_find_first(link, "./Properties/Destination")
    if (!inherits(destination, "xml_missing") && xml2::xml_text(destination) %in% names(renamed)) {
      xml2::xml_text(destination) <- renamed[[xml2::xml_text(destination)]]
    }
  }

  # Keys of destinations
  next_key <- max(c(0, suppressWarnings(as.numeric(unlist(lapply(
    flatten_parts(idml@contents),
    function(part) {
      if (inherits(part, "xml_document")) {
        xml2::xml_text(xml2::xml_find_all(part, "//@DestinationUniqueKey"))
      }
    }
  ))))), na.rm = TRUE)

  destinations <- c(
    as.list(xml2::xml_find_all(story, ".//HyperlinkTextDestination")),
    as.list(xml2::xml_find_all(links, "/*/*[self::HyperlinkURLDestination or self::HyperlinkPageDestination]"))
  )

  for (node in destinations) {
    next_key <- next_key + 1
    key <- as.character(next_key)
    xml2::xml_set_attr(node, "DestinationUniqueKey", key)
    keys[[xml2::xml_attr(node, "Self")]] <- key
  }

  for (link in xml2::xml_find_all(links, "/*/Hyperlink")) {
    destination <- xml2::xml_text(xml2::xml_find_first(link, "./Properties/Destination"))
    if (destination %in% names(keys)) {
      xml2::xml_set_attr(link, "DestinationUniqueKey", keys[[destination]])
    }
  }

  invisible()
}

#' Add the hyperlink objects after the stories of the designmap, in place
#' @noRd
insert_hyperlinks <- function(designmap, links) {
  nodes <- xml2::xml_children(links)
  if (length(nodes) == 0) {
    return(invisible(designmap))
  }

  anchors <- xml2::xml_find_all(
    designmap,
    "/*/*[local-name() = 'Story' or starts-with(local-name(), 'Hyperlink')]"
  )

  if (length(anchors) > 0) {
    anchor <- anchors[[length(anchors)]]
    for (node in nodes) {
      anchor <- xml2::xml_add_sibling(anchor, node, .where = "after")
    }
  } else {
    for (node in nodes) {
      xml2::xml_add_child(designmap, node)
    }
  }

  invisible(designmap)
}

#' Replace local formatting attributes of ranges by styles, in place
#' @noRd
map_overrides <- function(doc, override_map, error_call) {
  for (i in seq_along(override_map)) {
    key <- strsplit(names(override_map)[[i]], "=", fixed = TRUE)[[1]]
    attr <- key[[1]]
    value <- paste(key[-1], collapse = "=")
    style <- override_map[[i]]

    if (startsWith(style, "CharacterStyle/")) {
      element <- "CharacterStyleRange"
      applied <- "AppliedCharacterStyle"
      default <- "CharacterStyle/$ID/[No character style]"
    } else if (startsWith(style, "ParagraphStyle/")) {
      element <- "ParagraphStyleRange"
      applied <- "AppliedParagraphStyle"
      default <- "ParagraphStyle/$ID/NormalParagraphStyle"
    } else {
      cli_abort(
        "The style of {.arg override_map} must start with {.val CharacterStyle/} or {.val ParagraphStyle/}, not {.val {style}}.",
        call = error_call
      )
    }

    nodes <- xml2::xml_find_all(
      doc,
      sprintf("//%s[@%s = %s]", element, attr, xpath_literal(value))
    )
    for (node in nodes) {
      current <- xml2::xml_attr(node, applied)
      if (is.na(current) || current %in% c(default, "ParagraphStyle/$ID/[No paragraph style]")) {
        xml2::xml_set_attr(node, applied, style)
        xml2::xml_set_attr(node, attr, NULL)
      }
    }
  }

  invisible(doc)
}

#' Remove local formatting from paragraph and character ranges, in place
#' @noRd
clear_overrides <- function(doc) {
  keep <- c("AppliedParagraphStyle", "AppliedCharacterStyle")

  for (node in xml2::xml_find_all(doc, "//ParagraphStyleRange | //CharacterStyleRange")) {
    for (attr in setdiff(names(xml2::xml_attrs(node)), keep)) {
      xml2::xml_set_attr(node, attr, NULL)
    }
    xml2::xml_remove(xml2::xml_find_all(node, "./Properties"))
  }

  invisible(doc)
}
