-- src/map.lua: the one farm map, made of coloured tiles.
-- Each letter in the layout below is one 24x24 tile:
--   g = grass, d = dirt path, f = fence, p = the crop plot
-- The map is 15 tiles wide and 15 tall, so 360x360 game pixels.

local palette = require("data.palette")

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

-- Colour names from data/palette.lua for each kind of tile
local colours = {
  g = "grass",
  d = "soil",
  p = "soil_dark",
  f = "grass_dark",   -- the ground under the fence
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

function map.draw()
  for row, line in ipairs(layout) do
    for col = 1, #line do
      local ch = line:sub(col, col)
      local x, y = (col - 1) * map.TILE, (row - 1) * map.TILE
      love.graphics.setColor(palette.get(colours[ch]))
      love.graphics.rectangle("fill", x, y, map.TILE, map.TILE)
      if ch == "g" and (col * 7 + row * 3) % 5 == 0 then
        -- a few lighter tufts so the grass isn't one flat colour
        love.graphics.setColor(palette.get("grass_light"))
        love.graphics.rectangle("fill", x + 6, y + 10, 2, 4)
        love.graphics.rectangle("fill", x + 10, y + 8, 2, 6)
      elseif ch == "f" then
        -- a split-rail fence: two rails and a post
        love.graphics.setColor(palette.get("fence"))
        love.graphics.rectangle("fill", x, y + 7, map.TILE, 3)
        love.graphics.rectangle("fill", x, y + 14, map.TILE, 3)
        love.graphics.setColor(palette.get("fence_dark"))
        love.graphics.rectangle("fill", x + 10, y + 4, 4, 16)
      end
    end
  end
end

return map
