-- src/tiled.lua: reads a map that Hans drew in Tiled (the free map editor).
--
-- A Tiled map (.tmx) is a text file. Ours have:
--   tile layers  ("ground", then "things"): each tile is a picture from
--                data/maps/thea_tiles.tsx, and each picture is tagged with the
--                map letter it stands for (src/map.lua explains the letters).
--                Layers are stacked: a thing (a tree, a fence) wins over the
--                ground under it, because each tile of the game has one letter.
--   "hills"      an object layer of circles; each has a "height" number.
-- It turns them into the same letter rows the game has always used, so
-- nothing else in the game needs to know about Tiled.
-- Made by tools/tiled.py; how to edit them: docs/tiled.md.
--
-- Read once at start-up (about 3,000 numbers for the farm): no cost while playing.

local tiled = {}

-- Read a whole file: through LÖVE in the game (works in the browser and on
-- the handheld too), or plain Lua in the tests
local function readFile(path)
  if love and love.filesystem and love.filesystem.read then
    return love.filesystem.read(path)
  end
  local f = io.open(path, "rb")
  if not f then return nil end
  local text = f:read("*a")
  f:close()
  return text
end

-- The name="value" pairs of one XML tag, as a table
local function attrs(tag)
  local t = {}
  for k, v in tag:gmatch('([%w_]+)="([^"]*)"') do t[k] = v end
  return t
end

-- Turn &amp; and friends back into the characters they stand for
local function unescape(s)
  return (s:gsub("&lt;", "<"):gsub("&gt;", ">"):gsub("&quot;", '"'):gsub("&apos;", "'"):gsub("&amp;", "&"))
end

-- Tiled marks flipped or turned tiles in the top bits of the tile number;
-- the letter is the same however it's turned, so those bits are dropped
local FLAGS = 2 ^ 28

local function fail(path, msg)
  error("Map " .. path .. ": " .. msg .. " (see docs/tiled.md)", 0)
end

-- Fill letterOf[tile number] from one tileset's text
local function readTileset(text, firstgid, letterOf)
  for id, body in text:gmatch('<tile id="(%d+)"[^>]*>(.-)</tile>') do
    local letter = body:match('<property name="letter" value="([^"]*)"')
    if letter then letterOf[firstgid + tonumber(id)] = unescape(letter) end
  end
end

-- Load a .tmx map. Returns { rows = {"ffgg...", ...}, width, height, hills }
-- hills = { {col, row, reach, height}, ... } like data/terrain.lua, or nil if
-- the map has no "hills" layer.
function tiled.load(path)
  local text = readFile(path)
  if not text then fail(path, "the file is missing") end
  local dir = path:match("^(.*/)") or ""
  local head = attrs(text:match("<map[^>]*>") or fail(path, "this isn't a Tiled map"))
  if head.infinite == "1" then fail(path, "it's an infinite map; untick Infinite in Map Properties") end
  local width, height = tonumber(head.width), tonumber(head.height)
  local tw, th = tonumber(head.tilewidth), tonumber(head.tileheight)

  -- which letter each tile number stands for
  local letterOf = {}
  for tag, rest in text:gmatch("(<tileset[^>]*>)(.-)</tileset>") do       -- tilesets saved inside the map
    readTileset(rest, tonumber(attrs(tag).firstgid), letterOf)
  end
  for tag in text:gmatch("<tileset[^>]*/>") do                             -- tilesets in their own file
    local a = attrs(tag)
    local tsx = readFile(a.source:sub(1, 1) == "/" and a.source or dir .. a.source)
    if not tsx then fail(path, "can't find its tileset " .. a.source) end
    readTileset(tsx, tonumber(a.firstgid), letterOf)
  end

  -- the tile layers, top to bottom of the Layers panel = first to last here;
  -- a later layer's tile covers an earlier one's
  local grid = {}
  local layers = 0
  for tag, body in text:gmatch("(<layer[^>]*>)(.-)</layer>") do
    local name = attrs(tag).name or "?"
    local data, csv = body:match("(<data[^>]*>)(.-)</data>")
    if not data or attrs(data).encoding ~= "csv" or attrs(data).compression then
      fail(path, "layer '" .. name .. "' isn't saved as CSV; set Tile Layer Format to CSV in Map Properties")
    end
    local i = 0
    for n in csv:gmatch("%d+") do
      i = i + 1
      local gid = tonumber(n) % FLAGS
      if gid > 0 then
        local letter = letterOf[gid]
        if not letter then
          fail(path, "layer '" .. name .. "' has a tile that isn't one of Thea's (tile number " .. gid .. ")")
        end
        grid[i] = letter
      end
    end
    if i ~= width * height then fail(path, "layer '" .. name .. "' has the wrong number of tiles") end
    layers = layers + 1
  end
  if layers == 0 then fail(path, "it has no tile layers") end

  local rows = {}
  for r = 1, height do
    local line = {}
    for c = 1, width do
      local letter = grid[(r - 1) * width + c]
      if not letter then fail(path, "column " .. c .. ", row " .. r .. " is empty on every layer") end
      line[c] = letter
    end
    rows[r] = table.concat(line)
  end

  -- hills: circles in the "hills" object layer. Isometric maps measure
  -- objects in tile heights both ways; a hill's centre is the middle of its tile.
  local hills
  for tag, body in text:gmatch('(<objectgroup[^>]*>)(.-)</objectgroup>') do
    if attrs(tag).name == "hills" then
      hills = {}
      local unit = (head.orientation == "isometric") and th or tw
      -- each object: its <object ...> tag, then (maybe) its properties
      local starts = {}
      for at in body:gmatch("()<object ") do starts[#starts + 1] = at end
      starts[#starts + 1] = #body + 1
      for k = 1, #starts - 1 do
        local piece = body:sub(starts[k], starts[k + 1] - 1)
        local o = attrs(piece:match("<object [^>]*>"))
        local obody = piece
        local w, h = tonumber(o.width or 0), tonumber(o.height or 0)
        local level = tonumber(obody:match('<property name="height"[^>]*value="([^"]*)"') or "")
        if w > 0 and level then
          local r = (w + h) / 4                           -- half the average size
          local function tenth(v) return math.floor(v * 10 + 0.5) / 10 end
          table.insert(hills, { tenth((o.x + w / 2) / unit + 0.5), tenth((o.y + h / 2) / unit + 0.5),
                                tenth(r / unit), level })
        end
      end
    end
  end

  return { rows = rows, width = width, height = height, hills = hills }
end

return tiled
