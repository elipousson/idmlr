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
  give one.
- [`idml_set_story()`](https://elipousson.github.io/idmlr/reference/idml_set_story.md)
  puts the content of an ICML file into a story of a template, with
  `style_map` to use the template’s styles, import of styles the
  template lacks, and hyperlinks. `overrides = "clear"` and
  `override_map` deal with the local formatting that pandoc adds (list
  restarts, superscript footnote markers).

### Known limits

- Style edits, style imports, and new text frames were checked by
  opening the files in InDesign. Pandoc’s local overrides (list
  restarts, superscript footnote markers) are kept as overrides unless
  `overrides = "clear"`.
- Only styles and story content can be changed. Pages and page items are
  read-only apart from adding text frames.
- [`idml_import_styles()`](https://elipousson.github.io/idmlr/reference/idml_import_styles.md)
  does not copy parent pages, fonts, composite fonts, or XML tags and
  mappings.
