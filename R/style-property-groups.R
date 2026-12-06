# Hand-built lookup of style properties to the panes of InDesign's style
# dialogs. Headings follow the groups used by InDesign's paragraph style
# dialog (and by Kasyan Servetsky's "Export paragraph styles descriptions"
# script). Properties are matched on their snake_case column name; the first
# matching pattern wins, so order matters.
style_property_group_rules <- data.frame(
  group = c(
    # Basic character formats
    "Basic character formats",
    "Advanced character formats",
    "Indents and spacing",
    "Tabs",
    "Paragraph rules",
    "Paragraph shading and borders",
    "Keep options",
    "Hyphenation",
    "Justification",
    "Span columns",
    "Drop caps and nested styles",
    "GREP style",
    "Bullets and numbering",
    "Character color",
    "OpenType features",
    "Underline options",
    "Strikethrough options",
    "Export tagging",
    "East Asian typography",
    "Complex scripts",
    # Object style option groups
    "Text frame options",
    "Text wrap",
    "Baseline grid",
    "Anchored object options",
    "Frame fitting",
    "Flex layout",
    "Transform attributes",
    "Story options",
    "Effects",
    "Stroke and corners",
    "Enabled option sets",
    "Footnote options",
    "Cell insets and alignment",
    "Strokes and borders",
    "Fills",
    "General"
  ),
  pattern = c(
    "^(applied_font|font_style|point_size|leading|kerning_method|kerning_value|tracking|capitalization|position|underline|strike_thru|ligatures|no_break)$",
    "^(horizontal_scale|vertical_scale|baseline_shift|skew|applied_language)$",
    "^(justification|left_indent|right_indent|first_line_indent|last_line_indent|space_before|space_after|same_para_style_spacing|balance_ragged_lines|ignore_edge_alignment)$",
    "^tab_list$",
    "^(rule_above|rule_below|keep_rule_above_in_frame)",
    "^(paragraph_shading|paragraph_border|merge_consecutive_para_borders)",
    "^(keep_|start_paragraph$)",
    "^(hyphen|allow_arbitrary_hyphenation|provider_hyphenation_style)",
    "^((minimum|desired|maximum)_(word_spacing|letter_spacing|glyph_scaling)|single_word_justification|composer|auto_leading)$",
    "^(span_|split_column)",
    "^(drop|all_nested_styles|empty_nested_styles|all_line_styles|empty_line_styles)",
    "^(all_grep_styles|empty_grep_styles)$",
    "^(bullet|numbering|applied_numbering_list)",
    "^(fill_color|fill_tint|stroke_color|stroke_tint|stroke_weight|overprint_fill|overprint_stroke|gradient_|miter_limit|stroke_alignment|end_join)",
    "^otf",
    "^underline_",
    "^strike_through",
    "^(emit_css|include_class|epub_|pdf_)",
    "^(kinsoku|mojikumi|ruby_|kenten_|tatechuyoko|warichu|tsume|leading_aki|trailing_aki|jidori|grid_|shatai|rensuuji|bunri|cjk|character_alignment|character_rotation|rotate_single|auto_tcy|glyph_form|leading_model|scale_affects|treat_ideographic|paragraph_gyoudori)",
    "^(character_direction|paragraph_direction|keyboard_direction|digits_type|kashidas|diacritic_position|positional_form|paragraph_kashida_width|paragraph_justification|x_offset_diacritic|y_offset_diacritic)$",
    "^text_frame_preference",
    "^text_wrap_preference",
    "^baseline_frame_grid_option",
    "^anchored_object_setting",
    "^frame_fitting_option",
    "^flex_layout_attribute_option",
    "^transform_attribute_option",
    "^story_preference",
    "^object_style_.*_effects_category_settings",
    "(corner_option|corner_radius|^end_cap|^stroke_type|line_end|^gap_|^overprint_gap|arrow_head)",
    "^enable_",
    "^text_frame_footnote_options",
    "(_inset$|^(top|left|bottom|right)_inset$|^vertical_justification$|^clip_content|^first_baseline|^minimum_first_baseline|^rotation_angle)",
    "(stroke|border|_edge_)",
    "fill",
    "^(imported|split_document|style_unique_id|extended_keyboard_shortcut|keyboard_shortcut|next_style|preview_color|label|page_number_type|paragraph_break_type|applied_paragraph_style)$"
  ),
  stringsAsFactors = FALSE
)

#' Look up the style dialog group for each property
#'
#' @param property A character vector of snake_case property names.
#' @returns A character vector of group names. Properties that don't match any
#'   rule are in the group "Other".
#' @noRd
style_property_group <- function(property) {
  group <- rep("Other", length(property))
  unmatched <- rep(TRUE, length(property))

  for (i in seq_len(nrow(style_property_group_rules))) {
    hit <- unmatched & grepl(style_property_group_rules$pattern[[i]], property)
    group[hit] <- style_property_group_rules$group[[i]]
    unmatched <- unmatched & !hit
  }

  group
}
