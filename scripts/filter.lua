local env = pandoc.system.environment()

function Meta(meta)
	local style = env.STYLE_FILE
	if not style then
		style = "sources/style.cs"
	end
  local f = assert(io.open(style, "r"))
  local css = f:read("*a")
  f:close()
  local style = pandoc.RawBlock("html", "<style>\n" .. css .. "\n</style>")
  local hi = meta["header-includes"] or pandoc.MetaList({})
  table.insert(hi, pandoc.MetaBlocks({style}))
  meta["header-includes"] = hi
  return meta
end
