function Meta(meta)
  local f = assert(io.open("style.css", "r"))
  local css = f:read("*a")
  f:close()

  local style = pandoc.RawBlock("html", "<style>\n" .. css .. "\n</style>")
  local hi = meta["header-includes"] or pandoc.MetaList({})
  table.insert(hi, pandoc.MetaBlocks({style}))
  meta["header-includes"] = hi
  return meta
end
