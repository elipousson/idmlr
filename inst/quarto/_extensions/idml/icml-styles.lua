--- A pandoc writer for ICML that uses the style names of an InDesign template.
--
-- Pandoc's ICML writer makes up its own style names ("Header1",
-- "BulList > first"), and puts the custom-style of a div in front of them
-- ("Body Text > Paragraph"). It does this after all filters have run, so a
-- filter can't change the names. This writer calls the ICML writer and renames
-- the styles in the result.
--
-- The names come from the metadata of the document, or from a metadata file
-- that is shared by all documents for one template:
--
--   idml-styles:
--     paragraph:
--       Header1: "Headings:Heading 1"     # a style in a style group
--       "Body Text > Paragraph": Body Text
--     character:
--       Bold: Strong
--
-- Pandoc reads the names as Markdown, so put a name with characters that mean
-- something in Markdown in backticks: "`Note -- small`".
--
-- Usage: pandoc -s -t icml-styles.lua --metadata-file styles.yml in.md -o out.icml

local elements = {
  paragraph = 'ParagraphStyle',
  character = 'CharacterStyle',
  table = 'TableStyle',
  cell = 'CellStyle',
}

local function unescape(x)
  return (x:gsub('&lt;', '<'):gsub('&gt;', '>'):gsub('&quot;', '"')
    :gsub('&#39;', "'"):gsub('&amp;', '&'))
end

local function escape(x)
  return (x:gsub('&', '&amp;'):gsub('<', '&lt;'):gsub('>', '&gt;'):gsub('"', '&quot;'))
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
    error('idml-styles must have the keys paragraph, character, table, or cell.', 0)
  end

  for style_type, map in pairs(styles) do
    local element = elements[style_type]
    if element == nil then
      error('idml-styles: "' .. style_type ..
        '" is not a type of style. Use paragraph, character, table, or cell.', 0)
    end
    if pandoc.utils.type(map) ~= 'table' then
      error('idml-styles: "' .. style_type ..
        '" must have style names of pandoc and of the template.', 0)
    end

    names[element] = {}
    for from, to in pairs(map) do
      names[element][from] = style_name(to, from)
    end
  end
  return names
end

--- Rename the styles of one type everywhere in the ICML
local function rename_styles(icml, element, names)
  -- The Self of a style has the ":" between a group and a style encoded
  local function rename_self(before, name, after)
    local new = names[unescape(name)]
    if new then
      return before .. element .. '/' .. escape(new):gsub(':', '%%3a') .. after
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

function Writer(doc, opts)
  local names = read_style_names(doc.meta)

  -- Quarto calls the writer without options, and then without a template the
  -- result would have no styles or hyperlinks
  opts = opts or pandoc.WriterOptions {
    template = pandoc.template.compile(pandoc.template.default 'icml')
  }

  local icml = pandoc.write(doc, 'icml', opts)
  for element, map in pairs(names) do
    icml = rename_styles(icml, element, map)
  end
  return icml
end

function Template()
  return pandoc.template.default 'icml'
end
