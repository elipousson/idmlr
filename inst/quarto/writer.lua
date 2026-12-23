--- Write the document with the pandoc writer in icml-styles.lua, as the last filter
-- Quarto filters can return raw content for the output format, so this does not
-- depend on how Quarto runs custom writers.
function Pandoc(doc)
  local env = setmetatable({}, { __index = _G })
  assert(loadfile(quarto.utils.resolve_path('icml-styles.lua'), 't', env))()

  -- An attribute in the template, which pandoc fills only for its own writers
  local title = pandoc.utils.stringify(doc.meta.pagetitle or doc.meta.title or '')
  doc.meta.pagetitle = nil
  title = title:gsub('&', '&amp;'):gsub('<', '&lt;'):gsub('>', '&gt;'):gsub('"', '&quot;')

  local options = pandoc.WriterOptions({
    template = pandoc.template.compile(pandoc.template.default('icml')),
    variables = { pagetitle = title },
  })
  return pandoc.Pandoc({ pandoc.RawBlock('icml', env.Writer(doc, options)) }, {})
end
