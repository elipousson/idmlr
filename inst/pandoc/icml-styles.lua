--- A pandoc writer for ICML with simpler style names, better tables, and the
-- style names of an InDesign template.
--
-- Usage: pandoc -s -t icml-styles.lua --metadata-file styles.yml in.md -o out.icml
--
-- It calls pandoc's ICML writer and changes the result, because that writer makes
-- up the names of the styles after all filters have run.
--
-- 1. Style names. "BulList > first" is "BulList" and "NumList > beginsWith-3" is
--    "NumList": numbers restart with local formatting, and InDesign has a setting
--    for the space between paragraphs with the same style.
-- 2. Tables. "TablePar > TableHeader > RightAlign" is the paragraph style
--    "TableHeader" with local alignment, in a cell with the cell style
--    "TableHeader". Cells have the cell style "TableHeader", "Cell", or
--    "TableFooter", or their custom-style. Merged cells, all header rows, and
--    footer rows are kept.
-- 3. Images. The alt text is kept, and a width in percent is part of the width of
--    the text: "idml-text-width" in the metadata, such as "6.5in", or the text
--    frame when idml_set_story() in the R package idmlr adds the content.
--    fig-align aligns a figure and its caption, and fig-alt is the alt text.
--    The frames have the object style "Figure Image" or "Inline Image", or their
--    object-style.
-- 4. Names of the template, from the metadata of the document or a metadata file
--    that is shared by all documents for one template:
--
--      idml-styles:
--        paragraph:
--          Header1: "Headings:Heading 1"     # a style in a style group
--          "Body Text > Paragraph": Body Text
--        character:
--          Bold: Strong
--
--    Pandoc reads the names as Markdown, so put a name with characters that mean
--    something in Markdown in backticks: "`Note -- small`".
--
-- With "idml-pandoc-names: standard" in the metadata, 1 to 3 are left out.

local elements = {
  paragraph = 'ParagraphStyle',
  character = 'CharacterStyle',
  table = 'TableStyle',
  cell = 'CellStyle',
  object = 'ObjectStyle',
}

local function unescape(x)
  return (x:gsub('&lt;', '<'):gsub('&gt;', '>'):gsub('&quot;', '"')
    :gsub('&#39;', "'"):gsub('&amp;', '&'))
end

local function escape(x)
  return (x:gsub('&', '&amp;'):gsub('<', '&lt;'):gsub('>', '&gt;'):gsub('"', '&quot;'))
end

--- A name in the Self of a style, with the ":" after a style group encoded
local function encode(x)
  return (escape(x):gsub(':', '%%3a'))
end

--- The text of a style name in the metadata, which pandoc reads as Markdown
local function style_name(value, key)
  local ok = pandoc.utils.type(value) == 'Inlines' or type(value) == 'string'
  if pandoc.utils.type(value) == 'Blocks' then
    ok = #value == 1 and (value[1].t == 'Plain' or value[1].t == 'Para')
  end

  local name = ok and pandoc.utils.stringify(value) or ''
  if name == '' then
    error('idml-styles: the style for "' .. key .. '" must be a style name. ' ..
      'Put a name with Markdown characters in backticks: "`Note -- small`".', 0)
  end
  return name
end

--- Style names by element name: { ParagraphStyle = { Header1 = 'Heading 1' } }
local function read_style_names(meta)
  local names = {}
  local styles = meta['idml-styles']
  if styles == nil then
    return names
  end
  if pandoc.utils.type(styles) ~= 'table' then
    error('idml-styles must have the keys paragraph, character, table, cell, or object.', 0)
  end

  for style_type, map in pairs(styles) do
    local element = elements[style_type]
    if element == nil then
      error('idml-styles: "' .. style_type ..
        '" is not a type of style. Use paragraph, character, table, cell, or object.', 0)
    end
    if pandoc.utils.type(map) ~= 'table' then
      error('idml-styles: "' .. style_type ..
        '" must have style names of pandoc and of the template.', 0)
    end

    names[element] = {}
    for from, to in pairs(map) do
      names[element][from] = style_name(to, from)
      names[element][(from:gsub(':', '%%3a'))] = names[element][from]
    end
  end
  return names
end

--- Rename the styles of one type everywhere in the ICML
-- `keep_colons` is for names that pandoc wrote, which has the ":" as it is.
local function rename_styles(icml, element, names, keep_colons)
  local function self_name(name)
    return keep_colons and escape(name) or encode(name)
  end

  -- The Self of a style has the ":" between a group and a style encoded
  local function rename_self(before, name, after)
    local new = names[unescape(name)]
    if new then
      return before .. element .. '/' .. self_name(new) .. after
    end
  end

  -- Definitions. Several styles can become the same one, which must be defined
  -- once: with its own definition if there is one, or the first renamed one.
  local defined = {}
  local start = '<' .. element .. ' Self="' .. element .. '/([^"]*)"'
  for name in icml:gmatch(start) do
    if not names[unescape(name)] then
      defined[unescape(name)] = true
    end
  end

  local function rename_definition(definition)
    local name = definition:match('^' .. start)
    local new = name and names[unescape(name)]
    if not new then
      return nil
    end
    if defined[new] then
      return ''
    end
    defined[new] = true

    return (definition:gsub('^(<[^>]-%sName=")[^"]*', function(before)
      return before .. escape(new)
    end))
  end

  -- An element without children ends at its own "/>", so match tag by tag
  local out, position = {}, 1
  while true do
    local first, last = icml:find('<' .. element .. '%s[^>]*>', position)
    if not first then
      break
    end
    if icml:sub(last - 1, last) ~= '/>' then
      last = select(2, icml:find('</' .. element .. '>', last, true))
    end
    local definition = icml:sub(first, last)
    table.insert(out, icml:sub(position, first - 1))
    table.insert(out, rename_definition(definition) or definition)
    position = last + 1
  end
  table.insert(out, icml:sub(position))
  icml = table.concat(out)

  -- References, and the Self of the definitions
  icml = icml:gsub('(%s%a+=")' .. element .. '/([^"]*)(")', rename_self)
  icml = icml:gsub('(<BasedOn[^>]*>)' .. element .. '/([^<]*)(<)', rename_self)
  return icml
end

local alignments = {
  AlignLeft = 'LeftAlign', AlignRight = 'RightAlign', AlignCenter = 'CenterAlign',
}
local is_alignment = { LeftAlign = true, RightAlign = true, CenterAlign = true }

--- The simpler name of a paragraph style of pandoc, and the alignment in its name
-- Keep the rules the same as in simplify_style_name() in R/pandoc_names.R.
local function simplify_name(name)
  local parts, alignment, previous = {}, nil, nil
  for part in (name .. ' > '):gmatch('(.-) > ') do
    local last = parts[#parts]
    local in_table = last == 'TablePar' or last == 'TableHeader'
    if part == 'first' and (previous == 'BulList' or previous == 'NumList') then
      -- dropped
    elseif part:match('^beginsWith%-%d+$') and last == 'NumList' then
      -- dropped
    elseif is_alignment[part] and in_table then
      alignment = part
    elseif part == 'Paragraph' and in_table then
      -- dropped
    elseif (part == 'TableHeader' or part == 'TablePar') and in_table then
      parts[#parts] = part
    else
      table.insert(parts, part)
    end
    previous = part
  end
  return table.concat(parts, ' > '), alignment
end

--- Add an attribute to a start tag that does not have it
local function add_attribute(tag, name, value)
  if tag:find('%s' .. name .. '="') then
    return tag
  end
  return (tag:gsub('%s*/?>$', function(close)
    return ' ' .. name .. '="' .. value .. '"' .. close
  end))
end

--- Simplify the names of paragraph styles
local function simplify_styles(icml)
  local names = {}
  for name in icml:gmatch('"ParagraphStyle/([^"]*)"') do
    name = unescape(name)
    local simple = simplify_name(name)
    if simple ~= name then
      names[name] = simple
    end
  end

  icml = icml:gsub('<ParagraphStyleRange%s[^>]*>', function(tag)
    local name = tag:match('AppliedParagraphStyle="ParagraphStyle/([^"]*)"')
    local _, alignment = simplify_name(unescape(name or ''))
    return alignment and add_attribute(tag, 'Justification', alignment) or nil
  end)
  icml = icml:gsub('<ParagraphStyle%s[^>]*>', function(tag)
    local _, alignment = simplify_name(unescape(tag:match('%sName="([^"]*)"') or ''))
    return alignment and tag:gsub('%sJustification="[^"]*"', '') or nil
  end)

  return rename_styles(icml, 'ParagraphStyle', names, true)
end

--- Where the cells of a table are: { cells = { ['0:0'] = {...} }, ... }
-- `skip` is the number of header rows that pandoc left out.
local function table_grid(tbl, skip)
  local grid = { cells = {}, covered = {}, kinds = {}, head = #tbl.head.rows - skip, foot = #tbl.foot.rows }
  local columns = #tbl.colspecs
  local row = -skip

  local function add_section(rows, kind)
    for i, r in ipairs(rows) do
      local column = 0
      grid.kinds[row] = kind
      for _, cell in ipairs(r.cells) do
        while grid.covered[column .. ':' .. row] do
          column = column + 1
        end
        if column >= columns then
          break
        end
        local spanned = {
          rows = math.min(cell.row_span, #rows - i + 1),
          columns = math.min(cell.col_span, columns - column),
          style = cell.attr.attributes['custom-style'],
          alignment = alignments[cell.alignment],
        }
        for y = row, row + spanned.rows - 1 do
          for x = column, column + spanned.columns - 1 do
            grid.covered[x .. ':' .. y] = true
          end
        end
        grid.covered[column .. ':' .. row] = nil
        grid.cells[column .. ':' .. row] = spanned
        column = column + spanned.columns
      end
      row = row + 1
    end
  end

  add_section(tbl.head.rows, 'TableHeader')
  for _, body in ipairs(tbl.bodies) do
    add_section(body.head, 'Cell')
    add_section(body.body, 'Cell')
  end
  add_section(tbl.foot.rows, 'TableFooter')
  grid.rows = row
  return grid
end

--- Set a number in a start tag
local function set_count(tag, name, value)
  return (tag:gsub('(%s' .. name .. '=")[^"]*', '%1' .. value))
end

local marker = 'idmlr-table-'

--- Give each table a style that says which one it is
local function mark_tables(doc)
  local tables = {}
  doc = doc:walk({
    Table = function(tbl)
      table.insert(tables, { table = tbl:clone(), style = tbl.attr.attributes['custom-style'] or 'Table' })
      tbl.attr.attributes['custom-style'] = marker .. #tables
      return tbl
    end,
  })
  return doc, tables
end

--- Put the spans, header and footer rows, and cell styles in the marked tables
local function fix_tables(icml, tables)
  local out, position = {}, 1
  local stack = {} -- the open tables, with the open cell of each
  local dropped = 0 -- depth of the covered cell that is left out

  local function start_table(tag)
    local id = tag:match('AppliedTableStyle="TableStyle/' .. marker:gsub('%-', '%%-') .. '(%d+)"')
    if not id then
      return tag, {}
    end

    local source = tables[tonumber(id)]
    tag = tag:gsub('(AppliedTableStyle=")[^"]*', function(before)
      return before .. 'TableStyle/' .. encode(source.style)
    end)

    local head = tonumber(tag:match('HeaderRowCount="(%d+)"'))
    local body = tonumber(tag:match('BodyRowCount="(%d+)"'))
    -- pandoc leaves out a first header row without text
    local skip = (head == 0 and #source.table.head.rows > 0) and 1 or 0
    local grid = table_grid(source.table, skip)
    if not head or not body or grid.rows ~= head + body then
      return tag, {}
    end

    tag = set_count(tag, 'HeaderRowCount', grid.head)
    tag = set_count(tag, 'BodyRowCount', grid.rows - grid.head - grid.foot)
    if grid.foot > 0 then
      tag = add_attribute(tag, 'FooterRowCount', grid.foot)
    end
    return tag, { grid = grid }
  end

  local function start_cell(tag, open)
    local name = tag:match('%sName="([^"]*)"')
    local grid = open.grid
    if not grid or not name then
      return tag
    end
    if grid.covered[name] then
      return nil
    end

    local cell = grid.cells[name] or { rows = 1, columns = 1 }
    local kind = grid.kinds[tonumber(name:match(':(%d+)$'))]
    open.cell, open.kind = cell, kind
    if cell.rows > 1 then
      tag = add_attribute(tag, 'RowSpan', cell.rows)
    end
    if cell.columns > 1 then
      tag = add_attribute(tag, 'ColumnSpan', cell.columns)
    end
    return (tag:gsub('(AppliedCellStyle=")[^"]*', function(before)
      return before .. 'CellStyle/' .. encode(cell.style or kind)
    end))
  end

  local function start_range(tag, open)
    if not open.cell then
      return tag
    end
    if open.cell.alignment then
      tag = add_attribute(tag, 'Justification', open.cell.alignment)
    end
    if open.kind == 'TableHeader' and not tag:find('TablePar &gt; TableHeader', 1, true) then
      -- pandoc has only the first header row
      tag = tag:gsub('^(.*TablePar)', '%1 &gt; TableHeader')
    end
    return tag
  end

  while true do
    local first, last, close, element = icml:find('<(/?)(%a+)[^>]*>', position)
    if not first then
      break
    end
    local tag = icml:sub(first, last)
    local empty = tag:sub(-2) == '/>'
    local open = stack[#stack]
    local new = tag

    if dropped > 0 then
      -- Inside a covered cell
      if element == 'Cell' and not empty then
        dropped = dropped + (close == '' and 1 or -1)
      end
      new = nil
      if dropped == 0 then
        position = last + 1
        goto continue
      end
    else
      if element == 'Table' and close == '' then
        new, open = start_table(tag)
        if not empty then
          table.insert(stack, open)
        end
      elseif element == 'Table' then
        table.remove(stack)
      elseif element == 'Cell' and close == '' and open then
        new = start_cell(tag, open)
        if not new and not empty then
          dropped = 1
        end
      elseif element == 'ParagraphStyleRange' and close == '' and open then
        new = start_range(tag, open)
      end
      table.insert(out, (icml:sub(position, first - 1)))
    end
    if new then
      table.insert(out, new)
    end
    position = last + 1
    ::continue::
  end
  table.insert(out, icml:sub(position))
  return table.concat(out)
end

local points = { pt = 1, pc = 12, ['in'] = 72, cm = 72 / 2.54, mm = 72 / 25.4 }

--- The width of the text in points, from the metadata, or nil
local function read_text_width(meta)
  local value = meta['idml-text-width']
  if value == nil then
    return nil
  end
  value = pandoc.utils.stringify(value)
  local number, unit = value:match('^%s*([%d.]+)%s*(%a*)%s*$')
  local width = tonumber(number or '')
  local size = points[unit == '' and 'pt' or unit]
  if not width or width <= 0 or not size then
    error('idml-text-width must be a size such as "6.5in", "16cm", or "468pt", not "' ..
      value .. '".', 0)
  end
  return width * size
end

local figure_alignments = { left = 'LeftAlign', center = 'CenterAlign', right = 'RightAlign' }

--- Put a comment before each image, to find it in the ICML
-- pandoc only makes a figure of an image that is alone in it, so for those the
-- comment is a block after the figure.
local function mark_images(doc, text_width)
  local images = {}

  local function mark(image, caption, is_block)
    local alt = image.attributes.alt or image.attributes['fig-alt'] or pandoc.utils.stringify(image.caption)
    if caption and alt == pandoc.utils.stringify(caption) then
      alt = ''
    end
    local percent = tonumber((image.attributes.width or ''):match('^%s*([%d.]+)%%%s*$') or '')
    if percent and percent <= 0 then
      percent = nil
    end
    if percent and text_width then
      image.attributes.width = string.format('%.4fpt', text_width * percent / 100)
      percent = nil
    end
    local align = is_block and figure_alignments[image.attributes['fig-align'] or '']
    table.insert(images, { alt = alt, percent = percent, align = align, in_paragraph = caption == nil })
    return '<!--idmlr-image-' .. #images .. '-->', image
  end

  local inline = {
    traverse = 'topdown',
    Image = function(image)
      local comment, new = mark(image)
      return { pandoc.RawInline('icml', comment), new }, false
    end,
  }

  doc = doc:walk({
    traverse = 'topdown',
    Figure = function(figure)
      local block = figure.content[1]
      local is_single = #figure.content == 1 and (block.t == 'Plain' or block.t == 'Para') and
        #block.content == 1 and block.content[1].t == 'Image'
      if not is_single then
        return nil
      end
      local comment, image = mark(block.content[1], figure.caption.long, true)
      block.content = { image }
      figure.content = { block }
      figure.caption.long = figure.caption.long:walk(inline)
      -- After the figure, so it is still the first block of a list item
      return { figure, pandoc.RawBlock('icml', (comment:gsub('image', 'figure'))) }, false
    end,
    Para = function(para)
      -- knitr puts an empty HTML comment after an image without a caption
      local first = para.content[1]
      for i = 2, #para.content do
        local other = para.content[i]
        if not (other.t == 'Space' or other.t == 'SoftBreak' or (other.t == 'RawInline' and other.format == 'html')) then
          return nil
        end
      end
      if not first or first.t ~= 'Image' then
        return nil
      end
      local comment, image = mark(first, nil, true)
      para.content[1] = image
      para.content:insert(1, pandoc.RawInline('icml', comment))
      return para, false
    end,
    Image = inline.Image,
  })
  return doc, images
end

--- Add the alt text and the width in percent to the frames of the images
local function fix_images(icml, images)
  -- Move the comments of figures in front of the figure
  while true do
    local first, last, id = icml:find('%s*<Br />%s*<!%-%-idmlr%-figure%-(%d+)%-%->')
    if not first then
      break
    end
    local head, figure = icml:sub(1, first - 1):match('^(.*)(<ParagraphStyleRange[^>]-[/ ]Figure"[^>]*>.*)$')
    icml = (head or icml:sub(1, first - 1)) ..
      (head and '<!--idmlr-image-' .. id .. '-->' .. figure or '') .. icml:sub(last + 1)
  end

  local out, position = {}, 1
  while true do
    local first, last, id = icml:find('<!%-%-idmlr%-image%-(%d+)%-%->', position)
    if not first then
      break
    end
    table.insert(out, (icml:sub(position, first - 1)))
    position = last + 1

    local image = images[tonumber(id)]
    local following = icml:find('<!--idmlr-image-', position, true) or #icml + 1
    local frame = icml:find('<Rectangle%s', position)
    local close = frame and icml:find('</Properties>', frame, true)
    if image and close and close < following then
      local before = icml:sub(position, close - 1)
      if image.align and image.in_paragraph then
        -- The start of the paragraph is before the comment
        local done = table.concat(out)
        local head, tag, tail = done:match('^(.*)(<ParagraphStyleRange[^>]*>)(.*)$')
        if tag then
          out = { head, add_attribute(tag, 'Justification', image.align), tail }
        end
      elseif image.align then
        before = before:gsub('<ParagraphStyleRange[^>]*>', function(tag)
          return add_attribute(tag, 'Justification', image.align)
        end, 1)
      end
      table.insert(out, before)
      if image.percent then
        table.insert(out, '<Label><KeyValuePair Key="idmlr-width" Value="' .. image.percent .. '%" /></Label>')
      end
      table.insert(out, '</Properties>')
      if image.alt ~= '' then
        table.insert(out, '\n<ObjectExportOption AltTextSourceType="SourceCustom" CustomAltText="' ..
          escape(image.alt) .. '"><Properties><AltMetadataProperty NamespacePrefix="$ID/" ' ..
          'PropertyPath="$ID/" /></Properties></ObjectExportOption>')
      end
      position = close + #'</Properties>'

      -- The caption, if it is the next paragraph
      local start, finish = icml:find('<ParagraphStyleRange[^>]*>', position)
      if image.align and not image.in_paragraph and start and start < following then
        local tag = icml:sub(start, finish)
        if tag:find('[/ ]Caption"') then
          table.insert(out, (icml:sub(position, start - 1)))
          table.insert(out, add_attribute(tag, 'Justification', image.align))
          position = finish + 1
        end
      end
    end
  end
  table.insert(out, icml:sub(position))
  return table.concat(out)
end

--- Name the paragraph styles of a figure with several images
-- pandoc leaves the names empty for figures that are not one image.
local function name_figure_styles(icml)
  icml = icml:gsub('%s*<ParagraphStyle Self="ParagraphStyle/" Name="".-</ParagraphStyle>', '')
  local out, position = {}, 1
  while true do
    local first, last = icml:find('AppliedParagraphStyle=""', position, true)
    if not first then
      break
    end
    local close = icml:find('</ParagraphStyleRange>', last, true) or #icml
    local frame = icml:find('<Rectangle%s', last)
    local name = frame and frame < close and 'Figure' or 'Caption'
    table.insert(out, icml:sub(position, first - 1) .. 'AppliedParagraphStyle="ParagraphStyle/' .. name .. '"')
    position = last + 1
  end
  table.insert(out, icml:sub(position))
  return table.concat(out)
end

--- Give image frames an object style
-- The local stroke weight of pandoc would hide the stroke of the object style.
local function style_image_frames(icml)
  local paragraph = ''
  return (icml:gsub('<[PR][^>]*>', function(tag)
    paragraph = tag:match('^<ParagraphStyleRange.-AppliedParagraphStyle="([^"]*)"') or paragraph
    if not tag:find('^<Rectangle Self="uec" StrokeWeight="0"') then
      return nil
    end
    tag = tag:gsub(' StrokeWeight="0"', '', 1)
    tag = tag:gsub('(AppliedObjectStyle="ObjectStyle/)([^"]*)', function(before, name)
      return before .. name:gsub(':', '%%3a')
    end)
    local is_figure = paragraph:find('[/ ]Figure$') ~= nil
    return add_attribute(tag, 'AppliedObjectStyle', 'ObjectStyle/' .. (is_figure and 'Figure Image' or 'Inline Image'))
  end))
end

--- Define the styles that are used, for a document with definitions
local function define_styles(icml)
  local function is_defined(element, name)
    return icml:find('<' .. element .. ' Self="' .. element .. '/' .. name .. '"', 1, true) ~= nil
  end

  local function define(element, attribute, definition)
    local group = '</Root' .. element .. 'Group>'
    local first = icml:find(group, 1, true)
    if not first then
      return
    end
    local new, seen = {}, {}
    for name in icml:gmatch('%s' .. attribute .. '="' .. element .. '/([^"]*)"') do
      if not seen[name] and not name:find('$ID/', 1, true) and not is_defined(element, name) then
        table.insert(new, '  ' .. definition(name) .. '\n    ')
      end
      seen[name] = true
    end
    icml = icml:sub(1, first - 1) .. table.concat(new) .. icml:sub(first)
  end

  define('ParagraphStyle', 'AppliedParagraphStyle', function(name)
    local bold = name:find('TableHeader', 1, true) and ' FontStyle="Bold"' or ''
    return '<ParagraphStyle Self="ParagraphStyle/' .. name .. '" Name="' ..
      name:gsub('%%3a', ':') .. '"' .. bold .. ' />'
  end)
  define('TableStyle', 'AppliedTableStyle', function(name)
    return '<TableStyle Self="TableStyle/' .. name .. '" Name="' .. name:gsub('%%3a', ':') .. '" />'
  end)

  icml = icml:gsub('<ObjectStyle Self="[^"]*"', function(tag)
    return (tag:gsub(':', '%%3a'))
  end)
  icml = icml:gsub('(<BasedOn type="string">)%$ID/None<', '%1$ID/[None]<')
  if icml:find(' AppliedObjectStyle="', 1, true) and not icml:find('</RootObjectStyleGroup>', 1, true) then
    icml = icml:gsub('</RootCellStyleGroup>', '%0\n    <RootObjectStyleGroup Self="pandoc_object_styles">\n    </RootObjectStyleGroup>', 1)
  end
  define('ObjectStyle', 'AppliedObjectStyle', function(name)
    return '<ObjectStyle Self="ObjectStyle/' .. name .. '" Name="' .. name:gsub('%%3a', ':') ..
      '" EnableFill="true" EnableStroke="true" EnableStrokeAndCornerOptions="true" StrokeWeight="0">' ..
      '<Properties><BasedOn type="string">$ID/[None]</BasedOn></Properties></ObjectStyle>'
  end)

  local none = '$ID/[No paragraph style]'
  local function text_style(name)
    return 'ParagraphStyle/' .. (is_defined('ParagraphStyle', name) and name or none)
  end
  icml = icml:gsub('<CellStyle Self="CellStyle/Cell"[^>]*>', function(tag)
    return (tag:gsub('(AppliedParagraphStyle=")[^"]*', function(before)
      return before .. text_style('TablePar')
    end))
  end)
  define('CellStyle', 'AppliedCellStyle', function(name)
    local text = text_style(name == 'TableHeader' and name or 'TablePar')
    local base = is_defined('CellStyle', 'Cell') and '<Properties><BasedOn type="object">CellStyle/Cell</BasedOn></Properties>' or ''
    return '<CellStyle Self="CellStyle/' .. name .. '" AppliedParagraphStyle="' .. text ..
      '" Name="' .. name:gsub('%%3a', ':') .. '">' .. base .. '</CellStyle>'
  end)
  return icml
end

--- Whether the metadata asks for the simpler names
local function use_simple_names(meta)
  local value = meta['idml-pandoc-names']
  value = value == nil and 'simple' or pandoc.utils.stringify(value)
  if value ~= 'simple' and value ~= 'standard' then
    error('idml-pandoc-names must be "simple" or "standard", not "' .. value .. '".', 0)
  end
  return value == 'simple'
end

function Writer(doc, opts)
  local names = read_style_names(doc.meta)
  local simple = use_simple_names(doc.meta)

  local tables, images
  if simple then
    doc, images = mark_images(doc, read_text_width(doc.meta))
    doc, tables = mark_tables(doc)
  end
  local icml = pandoc.write(doc, 'icml', opts)
  if simple then
    icml = fix_tables(fix_images(icml, images), tables)
    -- From the Quarto format, for captions that are not of one image or table
    icml = rename_styles(icml, 'ParagraphStyle', { ['idmlr-caption > Paragraph'] = 'Caption' }, true)
    icml = define_styles(simplify_styles(style_image_frames(name_figure_styles(icml))))
  end

  for element, map in pairs(names) do
    icml = rename_styles(icml, element, map)
  end
  return icml
end

function Template()
  return pandoc.template.default 'icml'
end
