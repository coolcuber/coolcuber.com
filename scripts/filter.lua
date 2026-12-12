local env = pandoc.system.environment()

local function image_size(path)
	if path:sub(1, 1) == "/" then
		path = path:sub(2)
	end
	path = env.SOURCE_DIR .. "/" .. path
	local p = io.popen('identify -format "%w %h" "' .. path .. '"[0] 2>/dev/null') -- TODO popen?
	if not p then return nil end
	local out = p:read("*a")
	p:close()
	return out:match("(%d+)%s+(%d+)")
end

function Image(img)
	if img.attributes.width or img.attributes.height then
		return nil
	end
	local w, h = image_size(img.src)
	if w and h then
		img.attributes.width = w
		img.attributes.height = h
	end
	return img
end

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
