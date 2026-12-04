-- src/map.lua: the one farm map, made of coloured tiles.
-- Each letter in the layout below is one 24x24 tile:
--   g = grass, d = dirt path, f = fence, p = the crop plot
-- The map is 15 tiles wide and 15 tall, so 360x360 game pixels.

local sprites = require("src.sprites")

local map = {}

map.TILE = 24

local layout = {
  "fffffffffffffff",
  "fgggggggggggggf",
  "fgggggggggggggf",
  "fgggggggggggggf",
  "fggggdddddggggf",
  "fggggdddddggggf",
  "fggggddpddggggf",
  "fggggdddddggggg",  -- gap in the fence on the right: the raccoon's way in
  "fggggdddddggggg",
  "fgggggggggggggf",
  "fgggggggggggggf",
  "fgggggggggggggf",
  "fgggggggggggggf",
  "fgggggggggggggf",
  "fffffffffffffff",
}

map.width = #layout[1] * map.TILE
map.height = #layout * map.TILE

-- Returns the letter for the tile under game pixel (x, y).
function map.tileAt(x, y)
  local col = math.floor(x / map.TILE) + 1
  local row = math.floor(y / map.TILE) + 1
  local line = layout[row]
  if not line then return "f" end
  local ch = line:sub(col, col)
  if ch == "" then return "f" end
  return ch
end

-- Fences block walking. Everything else is walkable.
function map.isSolid(x, y)
  return map.tileAt(x, y) == "f"
end

-- Finds the centre of the crop plot tile ("p").
function map.findPlot()
  for row, line in ipairs(layout) do
    local col = line:find("p")
    if col then
      return (col - 0.5) * map.TILE, (row - 0.5) * map.TILE
    end
  end
end

-- Which fence piece fits at (col, row)? It depends on whether its
-- neighbours are fences too, so rails join up and corners look right.
local function fenceTile(col, row)
  local function isFence(c, r)
    local line = layout[r]
    return line ~= nil and line:sub(c, c) == "f"
  end
  local up, down = isFence(col, row - 1), isFence(col, row + 1)
  local left, right = isFence(col - 1, row), isFence(col + 1, row)
  if right and down and not left and not up then return "fence_tl" end
  if left and down and not right and not up then return "fence_tr" end
  if right and up and not left and not down then return "fence_bl" end
  if left and up and not right and not down then return "fence_br" end
  if left or right then return "fence_h" end
  if up and down then return "fence_v" end
  if up then return "fence_end_up" end
  return "fence_end_down"
end

-- Grass varies a little from tile to tile. The pattern is fixed (not random)
-- so the map looks the same every time, and on both players' handhelds.
local function grassTile(col, row)
  local n = (col * 7 + row * 13) % 11
  if n == 0 then return "grass_flower" end
  if n % 2 == 0 then return "grass_2" end
  return "grass_1"
end

function map.draw()
  love.graphics.setColor(1, 1, 1)   -- white = draw tiles in their own colours
  for row, line in ipairs(layout) do
    for col = 1, #line do
      local ch = line:sub(col, col)
      local x, y = (col - 1) * map.TILE, (row - 1) * map.TILE
      local name
      if ch == "g" then name = grassTile(col, row)
      elseif ch == "d" then name = "path"
      elseif ch == "p" then name = "plot"
      else name = fenceTile(col, row) end
      sprites.drawTile(name, x, y)
    end
  end
end

return map
