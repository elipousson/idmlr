--- Make plain figures and tables of Quarto's cross-referenced ones
-- Quarto does not know how to write them for ICML, and leaves out the caption. This
-- runs when the cross-references have their numbers.

--- The caption with its number, such as "Figure 1: Caption"
local function numbered_caption(float)
  local crossref = quarto.doc.crossref
  if crossref and crossref.decorate_caption_with_crossref then
    float = crossref.decorate_caption_with_crossref(float)
  end
  local caption = float.caption_long
  local content = caption and caption.content or pandoc.Inlines({})
  if float.identifier and float.identifier ~= '' and #content > 0 then
    -- The place that cross-references link to
    content = content:clone()
    content[1] = pandoc.Span({ content[1] }, pandoc.Attr(float.identifier))
  end
  return content
end

local function as_blocks(content)
  return pandoc.utils.type(content) == 'Blocks' and content or pandoc.Blocks({ content })
end

--- The number of tables and images in some blocks
local function count_content(blocks)
  local tables, images = 0, 0
  blocks:walk({
    Table = function() tables = tables + 1 end,
    Image = function() images = images + 1 end,
  })
  return tables, images
end

--- The block that is all of the content, without the divs around it
local function only_block(content)
  local blocks = as_blocks(content)
  while #blocks == 1 and blocks[1].t == 'Div' and
    not blocks[1].attributes['__quarto_custom'] do
    blocks = blocks[1].content
  end
  return #blocks == 1 and blocks[1] or nil
end

return {
  {
    -- Quarto leaves out the content of a layout that it can't write
    Div = function(div)
      local has_layout = false
      for _, name in ipairs({ 'layout', 'layout-ncol', 'layout-nrow' }) do
        if div.attributes[name] then
          div.attributes[name] = nil
          has_layout = true
        end
      end
      return has_layout and div or nil
    end,
    FloatRefTarget = function(float)
      local caption = numbered_caption(float)
      local long = #caption > 0 and pandoc.Blocks({ pandoc.Plain(caption) }) or pandoc.Blocks({})
      local block = only_block(float.content)

      -- One table, which can have notes and so on next to it
      local tables, images = count_content(as_blocks(float.content))
      if tables == 1 and images == 0 and not float.has_subfloats then
        return pandoc.Div(as_blocks(float.content):walk({
          Table = function(tbl)
            tbl.caption.long = long
            return tbl
          end,
        }))
      end

      local is_image = block and (block.t == 'Plain' or block.t == 'Para') and
        #block.content == 1 and block.content[1].t == 'Image'
      if is_image then
        local image = block.content[1]
        for _, name in ipairs({ 'fig-align', 'fig-alt', 'width', 'height', 'object-style' }) do
          if not image.attributes[name] and float.attributes[name] then
            image.attributes[name] = float.attributes[name]
          end
        end
        return pandoc.Figure(
          { pandoc.Plain({ image }) },
          { long = long }
        )
      end

      -- Several figures, a listing, a diagram and so on. icml-styles.lua gives the
      -- div the paragraph style "Caption".
      local blocks = as_blocks(float.content):clone()
      if #caption > 0 then
        blocks:insert(pandoc.Div(
          { pandoc.Para(caption) },
          pandoc.Attr('', {}, { ['custom-style'] = 'idmlr-caption' })
        ))
      end
      return pandoc.Div(blocks)
    end,
  },
}
