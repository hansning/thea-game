-- src/map.lua: the farm map, made of 24x24 tiles.
-- Each letter in the layout below is one tile:
--   f = fence          d = dirt path        w = the well
--   g = yard grass     m = tall fallow grass (mow it first)
--   h = an old field of packed soil
--   W = house wall     D = house door       H = house floor
--   B = the bed        T = the table
-- Thea can plant into g, m and h tiles (see src/farm.lua).
-- The map is 30 tiles wide and 24 tall (720x576 game pixels), bigger than
-- the 360x360 screen, so a camera follows Thea around (see src/camera.lua).

local sprites = require("src.sprites")

local map = {}

map.TILE = 24

local layout = {
  "ffffffffffffffffffffffffffffff",
  "fgWWWWWWgggmmmmmmmmmmmmmmmmmmf",
  "fgWBHHTWgggmmmmmmmmmmmmmmmmmmf",
  "fgWBHHHWgggmmmmmmmmmmmmmmmmmmf",
  "fgWHHHHWgggmmmmmmmmmmmmmmmmmmf",
  "fgWWWDWWgggmmmmmmmmmmmmmmmmmmf",
  "fggggdggwggmmmmmmmmmmmmmmmmmmf",
  "fggggdgggggmmmmmmmmmmmmmmmmmmf",
  "fggggdgggggmmmmmmmmmmmmmmmmmmf",
  "fddddddddddddddddddddddddddddf",
  "fmmmmmmmmmddddddddddmmmmmmmmmm",  -- gap in the fence on the right:
  "fmmmmmmmmmdhhhhhhhhdmmmmmmmmmm",  -- the raccoon's way in
  "fmmmmmmmmmdhhhhhhhhdmmmmmmmmmf",
  "fmmmmmmmmmdhhhhhhhhdmmmmmmmmmf",
  "fmmmmmmmmmdhhhhhhhhdmmmmmmmmmf",
  "fmmmmmmmmmdhhhhhhhhdmmmmmmmmmf",
  "fmmmmmmmmmddddddddddmmmmmmmmmf",
  "fmmmmmmmmmmmmmmmmmmmmmmmmmmmmf",
  "fmmmmmmmmmmmmmmmmmmmmmmmmmmmmf",
  "fmmmmmmmmmmmmmmmmmmmmmmmmmmmmf",
  "fmmmmmmmmmmmmmmmmmmmmmmmmmmmmf",
  "fmmmmmmmmmmmmmmmmmmmmmmmmmmmmf",
  "fmmmmmmmmmmmmmmmmmmmmmmmmmmmmf",
  "ffffffffffffffffffffffffffffff",
}

map.cols = #layout[1]
map.rows = #layout
map.width = map.cols * map.TILE
map.height = map.rows * map.TILE

-- Where Thea starts (in pixels, at her feet): just outside the front door
map.startX, map.startY = 5.5 * map.TILE, 6.6 * map.TILE
-- Where she wakes up: beside the bed
map.bedsideX, map.bedsideY = 4.5 * map.TILE, 3.7 * map.TILE
-- Where the raccoon comes in: the gap in the right-hand fence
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

-- Fences, the well, house walls and furniture block walking.
local SOLID = { f = true, w = true, W = true, B = true, T = true }
function map.isSolid(x, y)
  return SOLID[map.tileAt(x, y)] == true
end

-- Is this tile part of the inside of the house?
local INSIDE = { H = true, D = true, B = true, T = true }
function map.isInside(col, row)
  return INSIDE[map.letter(col, row)] == true
end

-- The house's outline in pixels (its walls included), found from the layout
do
  local c1, r1, c2, r2 = 99, 99, 0, 0
  for row, line in ipairs(layout) do
    for col = 1, #line do
      if line:sub(col, col) == "W" then
        c1, r1 = math.min(c1, col), math.min(r1, row)
        c2, r2 = math.max(c2, col), math.max(r2, row)
      end
    end
  end
  map.house = { x = (c1 - 1) * map.TILE, y = (r1 - 1) * map.TILE,
                w = (c2 - c1 + 1) * map.TILE, h = (r2 - r1 + 1) * map.TILE }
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
-- sprite a field tile uses right now (fallow, mowed, loosened, raked...).
-- inside = true when Thea is in the house, so its floor and walls show.
function map.draw(camX, camY, viewW, viewH, fieldTile, inside)
  love.graphics.setColor(1, 1, 1)   -- white = draw tiles in their own colours
  local c1, r1 = map.tileOf(camX, camY)
  local c2, r2 = map.tileOf(camX + viewW - 1, camY + viewH - 1)
  for row = math.max(1, r1), math.min(map.rows, r2) do
    for col = math.max(1, c1), math.min(map.cols, c2) do
      local ch = map.letter(col, row)
      local name
      if ch == "w" then name = grassTile(col, row)
      elseif ch == "d" then name = "path"
      elseif ch == "g" or ch == "m" or ch == "h" then name = fieldTile(col, row, grassTile(col, row))
      elseif ch == "W" then name = inside and "wall" or grassTile(col, row)
      elseif ch == "H" or ch == "D" or ch == "B" or ch == "T" then name = inside and "floor" or grassTile(col, row)
      else name = fenceTile(col, row) end
      sprites.drawTile(name, (col - 1) * map.TILE, (row - 1) * map.TILE)
    end
  end
end

return map
