-- src/map.lua: the one farm map, made of coloured tiles.
-- Each letter in the layout below is one 16x16 tile:
--   g = grass, d = dirt path, f = fence, p = the crop plot
-- The map is 15 tiles wide and 15 tall, so 240x240 game pixels.

local map = {}

map.TILE = 16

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

local colours = {
  g = { 0.45, 0.72, 0.38 },
  d = { 0.55, 0.40, 0.25 },
  p = { 0.42, 0.28, 0.16 },
  f = { 0.70, 0.55, 0.35 },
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
      love.graphics.setColor(colours[ch])
      love.graphics.rectangle("fill", (col - 1) * map.TILE, (row - 1) * map.TILE, map.TILE, map.TILE)
      if ch == "f" then
        -- a darker line so fences look like fences
        love.graphics.setColor(0.45, 0.33, 0.20)
        love.graphics.rectangle("fill", (col - 1) * map.TILE, (row - 1) * map.TILE + 7, map.TILE, 2)
      end
    end
  end
end

return map
