-- src/map.lua: the farm map, made of 24x24 tiles.
-- Each letter in the layout below is one tile:
--   g = grass, d = dirt path, f = fence
--   h = field ground (starts hard; the broadfork, rake and seeds work here)
--   w = the well (Thea can't walk through it; face it with the can to refill)
-- The map is 30 tiles wide and 24 tall (720x576 game pixels), bigger than
-- the 360x360 screen, so a camera follows Thea around (see src/camera.lua).

local sprites = require("src.sprites")

local map = {}

map.TILE = 24

local layout = {
  "ffffffffffffffffffffffffffffff",
  "fggggggggggggggggggggggggggggf",
  "fggggggggggggggggggggggggggggf",
  "fggggggggggggggggggggggggggggf",
  "fggggggggggggggggggggggggggggf",
  "fggggggggggggggggggggggggggggf",
  "fggggggddddddddddggggggggggggf",
  "fggggggdhhhhhhhhdggggggggggggf",
  "fggggggdhhhhhhhhdggggggggggggf",
  "fggggggdhhhhhhhhdddwgggggggggf",
  "fggggggdhhhhhhhhdggggggggggggg",  -- gap in the fence on the right:
  "fggggggdhhhhhhhhdggggggggggggg",  -- the raccoon's way in
  "fggggggddddddddddggggggggggggf",
  "fggggggggggdgggggggggggggggggf",
  "fggggggggggdgggggggggggggggggf",
  "fggggggggggdgggggggggggggggggf",
  "fggggggggggggggggggggggggggggf",
  "fggggggggggggggggggggggggggggf",
  "fggggggggggggggggggggggggggggf",
  "fggggggggggggggggggggggggggggf",
  "fggggggggggggggggggggggggggggf",
  "fggggggggggggggggggggggggggggf",
  "fggggggggggggggggggggggggggggf",
  "ffffffffffffffffffffffffffffff",
}

map.cols = #layout[1]
map.rows = #layout
map.width = map.cols * map.TILE
map.height = map.rows * map.TILE

-- Where Thea starts (in pixels, at her feet) and where the raccoon comes in
map.startX, map.startY = 11.5 * map.TILE, 15 * map.TILE
map.doorX, map.doorY = map.width + 15, 11 * map.TILE

-- The letter at a column and row (counting from 1). Outside the map = fence.
function map.letter(col, row)
  local line = layout[row]
  if not line or col < 1 or col > #line then return "f" end
  return line:sub(col, col)
end

-- The column and row of the tile under game pixel (x, y)
function map.tileOf(x, y)
  return math.floor(x / map.TILE) + 1, math.floor(y / map.TILE) + 1
end

-- Returns the letter for the tile under game pixel (x, y).
function map.tileAt(x, y)
  return map.letter(map.tileOf(x, y))
end

-- Fences and the well block walking. Everything else is walkable.
function map.isSolid(x, y)
  local ch = map.tileAt(x, y)
  return ch == "f" or ch == "w"
end

-- Every tile with this letter, as a list of { col, row }
function map.find(letter)
  local found = {}
  for row, line in ipairs(layout) do
    for col = 1, #line do
      if line:sub(col, col) == letter then table.insert(found, { col = col, row = row }) end
    end
  end
  return found
end

-- Which fence piece fits at (col, row)? It depends on whether its
-- neighbours are fences too, so rails join up and corners look right.
local function fenceTile(col, row)
  local function isFence(c, r) return layout[r] ~= nil and layout[r]:sub(c, c) == "f" end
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

-- Draw the tiles the camera can see. fieldTile(col, row) says which
-- sprite a field tile uses right now (hard, loosened, raked, wet...).
function map.draw(camX, camY, viewW, viewH, fieldTile)
  love.graphics.setColor(1, 1, 1)   -- white = draw tiles in their own colours
  local c1, r1 = map.tileOf(camX, camY)
  local c2, r2 = map.tileOf(camX + viewW - 1, camY + viewH - 1)
  for row = math.max(1, r1), math.min(map.rows, r2) do
    for col = math.max(1, c1), math.min(map.cols, c2) do
      local ch = map.letter(col, row)
      local name
      if ch == "g" or ch == "w" then name = grassTile(col, row)
      elseif ch == "d" then name = "path"
      elseif ch == "h" then name = fieldTile(col, row)
      else name = fenceTile(col, row) end
      sprites.drawTile(name, (col - 1) * map.TILE, (row - 1) * map.TILE)
    end
  end
end

return map
