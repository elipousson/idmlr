# idmlr 0.1.0

## Reading

* `read_idml()` keeps the order of the archive entries and the files that are
  not XML, and checks `META-INF/container.xml`. `.indd` files and single-file
  IDML give clear errors, and URLs are downloaded (`idmlr.timeout` option).
* `idml` is an S7 class with the properties `file`, `path`, `contents`, and
  `entries`.
* Getters that return tibbles: `idml_get_paragraphs()` (text by character, run,
  or paragraph), `idml_get_styles()`, `idml_get_style_properties()` (explicit or
  resolved values), `idml_get_style_dependencies()`, `idml_count_style_usage()`,
  and `idml_get_toc_styles()`.
* Resource getters: `idml_get_colors()`, `idml_get_inks()`,
  `idml_get_stroke_styles()`, `idml_get_fonts()`, and `idml_get_composite_fonts()`.
* Layout getters: `idml_get_spreads()`, `idml_get_parent_pages()`,
  `idml_get_pages()`, `idml_get_page_items()` (including anchored objects),
  `idml_get_stories()`, `idml_get_layers()`, `idml_get_links()`,
  `idml_get_sections()`, and `idml_get_text_variables()`.
* Document data: `idml_get_preferences()`, `idml_get_metadata()`,
  `idml_get_tags()`, `idml_get_xml_mapping()`, `idml_get_xml_elements()`, and
  `idml_get_xml()` for the raw XML of any part.

## Writing

* `write_idml()` writes an `idml` object to a file, with `mimetype` first and
  stored, and the parts that are not XML copied from the source.
* Style writers return a new object and update every reference to the styles
  they change: `idml_update_styles()`, `idml_add_styles()`,
  `idml_rename_styles()`, `idml_move_styles()`, `idml_rename_style_groups()`,
  and `idml_delete_styles()` (with `replace_with`).
* `idml_import_styles()` copies styles from another file with the styles,
  colors, tints, gradients, inks, and stroke styles they depend on, with
  `on_conflict = "skip"`, `"rename"`, or `"overwrite"`.

## Documents from pandoc and Quarto

* `read_icml()` reads an ICML file (`pandoc -t icml`) as an `idml` object in
  IDML form.
* `idml_add_text_frame()` adds a text frame to a document page, with a new
  story if you don't give one. With several pages, or a story that is already on
  a page, the text frames are threaded.
* `idml_add_pages()` adds pages to the end of a document without facing pages.
* `idml_set_story()` puts the content of an ICML file into a story of a
  template, with `style_map` to use the template's styles, import of styles the
  template lacks, and hyperlinks. `overrides = "clear"` and `override_map`
  deal with the local formatting that pandoc adds (list restarts, superscript
  footnote markers).
* `idml_check_content()` lists the styles that an ICML file uses, whether a
  template has them, and which entries of a `style_map` are not used.
* `idml_set_story()` changes relative links to images to full paths (see
  `image_dir`), and `idml_copy_links()` copies the linked files of a document to
  a folder and links to the copies, with relative links by default.
* The `style_map` of `idml_set_story()` can be a YAML file that lists the styles
  of a template under `idml-styles`, to share between documents (needs the
  yaml12 package).
* `idml_add_pandoc_styles()` adds the styles for content from pandoc to a template,
  so it works like a reference document for Word, without a `style_map`.
* A pandoc writer (`icml-styles.lua`) writes ICML with fewer styles (no
  `BulList > first`), cell styles for header and footer rows, merged cells, and the
  `custom-style` of cells. It can also use the names in the YAML file.
* The pandoc writer keeps the alt text of images and supports widths in percent, and
  `idml_set_story()` makes images fit the text frames (`fit_images`).
* `idml_use_quarto()` adds a format to a Quarto project (`format: idml-icml`) that
  uses the pandoc writer. It also keeps the captions of cross-referenced figures and
  tables, which Quarto's own `icml` format leaves out.
* `icml_document()` is an R Markdown output format that uses the pandoc writer, with
  plots that keep their size, caption, alt text, alignment, and object style.
* The `image_dpi` of `idml_set_story()` is for plots and other images without a
  resolution in the file. The pandoc writer supports `fig-align` and `fig-alt`.
* `idml_set_story()` maps and imports object styles, such as those from pandoc's
  `object-style` for images. With the simple names, image frames have the object
  styles `Figure Image` and `Inline Image`.
* `pandoc_names` chooses between the simpler style names and those of pandoc's ICML
  writer in `idml_add_pandoc_styles()`, `idml_set_story()`, and
  `idml_check_content()`. See `?idml_set_story`.

## Known limits

* Style edits, style imports, and new text frames were checked by opening the
  files in InDesign. Pandoc's local overrides (list restarts, superscript
  footnote markers) are kept as overrides unless `overrides = "clear"`.
* Only styles and story content can be changed. Pages and page items are
  read-only apart from adding pages and text frames.
* `idml_import_styles()` does not copy parent pages, fonts, composite fonts, or
  XML tags and mappings.
