# Changelog

## idmlr 0.1.0

### Reading

- [`read_idml()`](https://elipousson.github.io/idmlr/reference/read_idml.md)
  keeps the order of the archive entries and the files that are not XML,
  and checks `META-INF/container.xml`. `.indd` files and single-file
  IDML give clear errors, and URLs are downloaded (`idmlr.timeout`
  option).
- `idml` is an S7 class with the properties `file`, `path`, `contents`,
  and `entries`.
- Getters that return tibbles:
  [`idml_get_paragraphs()`](https://elipousson.github.io/idmlr/reference/idml_get_paragraphs.md)
  (text by character, run, or paragraph),
  [`idml_get_styles()`](https://elipousson.github.io/idmlr/reference/idml_get_styles.md),
  [`idml_get_style_properties()`](https://elipousson.github.io/idmlr/reference/idml_get_style_properties.md)
  (explicit or resolved values),
  [`idml_get_style_dependencies()`](https://elipousson.github.io/idmlr/reference/idml_get_style_dependencies.md),
  [`idml_count_style_usage()`](https://elipousson.github.io/idmlr/reference/idml_count_style_usage.md),
  and
  [`idml_get_toc_styles()`](https://elipousson.github.io/idmlr/reference/idml_get_toc_styles.md).
- Resource getters:
  [`idml_get_colors()`](https://elipousson.github.io/idmlr/reference/idml_get_colors.md),
  [`idml_get_inks()`](https://elipousson.github.io/idmlr/reference/idml_get_inks.md),
  [`idml_get_stroke_styles()`](https://elipousson.github.io/idmlr/reference/idml_get_stroke_styles.md),
  [`idml_get_fonts()`](https://elipousson.github.io/idmlr/reference/idml_get_fonts.md),
  and
  [`idml_get_composite_fonts()`](https://elipousson.github.io/idmlr/reference/idml_get_composite_fonts.md).
- Layout getters:
  [`idml_get_spreads()`](https://elipousson.github.io/idmlr/reference/idml_get_spreads.md),
  [`idml_get_parent_pages()`](https://elipousson.github.io/idmlr/reference/idml_get_spreads.md),
  [`idml_get_pages()`](https://elipousson.github.io/idmlr/reference/idml_get_spreads.md),
  [`idml_get_page_items()`](https://elipousson.github.io/idmlr/reference/idml_get_page_items.md)
  (including anchored objects),
  [`idml_get_stories()`](https://elipousson.github.io/idmlr/reference/idml_get_stories.md),
  [`idml_get_layers()`](https://elipousson.github.io/idmlr/reference/idml_get_layers.md),
  [`idml_get_links()`](https://elipousson.github.io/idmlr/reference/idml_get_links.md),
  [`idml_get_sections()`](https://elipousson.github.io/idmlr/reference/idml_get_sections.md),
  and
  [`idml_get_text_variables()`](https://elipousson.github.io/idmlr/reference/idml_get_text_variables.md).
- Document data:
  [`idml_get_preferences()`](https://elipousson.github.io/idmlr/reference/idml_get_preferences.md),
  [`idml_get_metadata()`](https://elipousson.github.io/idmlr/reference/idml_get_metadata.md),
  [`idml_get_tags()`](https://elipousson.github.io/idmlr/reference/idml_get_tags.md),
  [`idml_get_xml_mapping()`](https://elipousson.github.io/idmlr/reference/idml_get_tags.md),
  [`idml_get_xml_elements()`](https://elipousson.github.io/idmlr/reference/idml_get_tags.md),
  and
  [`idml_get_xml()`](https://elipousson.github.io/idmlr/reference/idml_get_xml.md)
  for the raw XML of any part.

### Writing

- [`write_idml()`](https://elipousson.github.io/idmlr/reference/write_idml.md)
  writes an `idml` object to a file, with `mimetype` first and stored,
  and the parts that are not XML copied from the source.
- Style writers return a new object and update every reference to the
  styles they change:
  [`idml_update_styles()`](https://elipousson.github.io/idmlr/reference/idml_update_styles.md),
  [`idml_add_styles()`](https://elipousson.github.io/idmlr/reference/idml_add_styles.md),
  [`idml_rename_styles()`](https://elipousson.github.io/idmlr/reference/idml_rename_styles.md),
  [`idml_move_styles()`](https://elipousson.github.io/idmlr/reference/idml_move_styles.md),
  [`idml_rename_style_groups()`](https://elipousson.github.io/idmlr/reference/idml_rename_style_groups.md),
  and
  [`idml_delete_styles()`](https://elipousson.github.io/idmlr/reference/idml_delete_styles.md)
  (with `replace_with`).
- [`idml_import_styles()`](https://elipousson.github.io/idmlr/reference/idml_import_styles.md)
  copies styles from another file with the styles, colors, tints,
  gradients, inks, and stroke styles they depend on, with
  `on_conflict = "skip"`, `"rename"`, or `"overwrite"`.

### Documents from pandoc and Quarto

- [`read_icml()`](https://elipousson.github.io/idmlr/reference/read_icml.md)
  reads an ICML file (`pandoc -t icml`) as an `idml` object in IDML
  form.
- [`idml_add_text_frame()`](https://elipousson.github.io/idmlr/reference/idml_add_text_frame.md)
  adds a text frame to a document page, with a new story if you don’t
  give one. With several pages, or a story that is already on a page,
  the text frames are threaded.
- [`idml_add_pages()`](https://elipousson.github.io/idmlr/reference/idml_add_pages.md)
  adds pages to the end of a document without facing pages.
- [`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md)
  puts the content of an ICML file into a story of a template, with
  `style_map` to use the template’s styles, import of styles the
  template lacks, and hyperlinks. `overrides = "clear"` and
  `override_map` deal with the local formatting that pandoc adds (list
  restarts, superscript footnote markers).
- [`idml_check_content()`](https://elipousson.github.io/idmlr/reference/idml_check_content.md)
  lists the styles that an ICML file uses, whether a template has them,
  and which entries of a `style_map` are not used.
- [`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md)
  changes relative links to images to full paths (see `image_dir`), and
  [`idml_copy_links()`](https://elipousson.github.io/idmlr/reference/idml_copy_links.md)
  copies the linked files of a document to a folder and links to the
  copies, with relative links by default.
- The `style_map` of
  [`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md)
  can be a YAML file that lists the styles of a template under
  `idml-styles`, to share between documents (needs the yaml12 package).
- [`idml_add_pandoc_styles()`](https://elipousson.github.io/idmlr/reference/idml_add_pandoc_styles.md)
  adds the styles for content from pandoc to a template, so it works
  like a reference document for Word, without a `style_map`.
- A pandoc writer (`icml-styles.lua`) writes ICML with fewer styles (no
  `BulList > first`), cell styles for header and footer rows, merged
  cells, and the `custom-style` of cells. It can also use the names in
  the YAML file.
- The pandoc writer keeps the alt text of images and supports widths in
  percent, and
  [`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md)
  makes images fit the text frames (`fit_images`).
- [`idml_use_quarto()`](https://elipousson.github.io/idmlr/reference/idml_use_quarto.md)
  adds a format to a Quarto project (`format: idml-icml`) that uses the
  pandoc writer. It also keeps the captions of cross-referenced figures
  and tables, which Quarto’s own `icml` format leaves out.
- [`icml_document()`](https://elipousson.github.io/idmlr/reference/icml_document.md)
  is an R Markdown output format that uses the pandoc writer, with plots
  that keep their size, caption, alt text, alignment, and object style.
- The `image_dpi` of
  [`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md)
  is for plots and other images without a resolution in the file. The
  pandoc writer supports `fig-align` and `fig-alt`.
- [`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md)
  maps and imports object styles, such as those from pandoc’s
  `object-style` for images. With the simple names, image frames have
  the object styles `Figure Image` and `Inline Image`.
- `pandoc_names` chooses between the simpler style names and those of
  pandoc’s ICML writer in
  [`idml_add_pandoc_styles()`](https://elipousson.github.io/idmlr/reference/idml_add_pandoc_styles.md),
  [`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md),
  and
  [`idml_check_content()`](https://elipousson.github.io/idmlr/reference/idml_check_content.md).
  See
  [`?idml_set_story`](https://elipousson.github.io/idmlr/reference/idml_set_story.md).

### Known limits

- Style edits, style imports, and new text frames were checked by
  opening the files in InDesign. Pandoc’s local overrides (list
  restarts, superscript footnote markers) are kept as overrides unless
  `overrides = "clear"`.
- Only styles and story content can be changed. Pages and page items are
  read-only apart from adding pages and text frames.
- [`idml_import_styles()`](https://elipousson.github.io/idmlr/reference/idml_import_styles.md)
  does not copy parent pages, fonts, composite fonts, or XML tags and
  mappings.
