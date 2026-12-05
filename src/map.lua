-- src/map.lua: the farm map, made of 24x24 tiles.
-- Each letter in the layout below is one tile:
--   f = fence          d = dirt path        w = the well
--   g = yard grass     m = tall fallow grass (mow it first)
--   h = an old field of packed soil
--   X = the house seen from outside (solid; the house picture covers it)
--   D = the front door: step on it to go inside
--   M = a sugar maple       P = an eastern white pine (the trunk tile is solid;
--       the leaves are drawn over the tiles above). On windy days they drop
--       branches nearby (see src/pickups.lua).
-- The farm is the top 24 rows: 30 tiles wide, 24 tall (720x576 game pixels),
-- bigger than the screen, so a camera follows Thea around (see src/camera.lua).
--
-- Below the farm, out of sight, is the inside of the house. It's bigger
-- than the house looks from outside (like in a storybook), so Thea has room
-- to move. Walking through the front door zooms into it.
--   W = inside wall    H = floor            E = the way out
--   B = the bed        T = the table        K = the stove (for cooking)
--   n = nothing (never seen)
-- Thea can plant into g, m and h tiles (see src/farm.lua).

local sprites = require("src.sprites")

local map = {}

map.TILE = 24

local layout = {
  "ffffffffffffffffffffffffffffff",
  "fgXXXXXXgggmmmmmmmmmmmmmmmmmmf",
  "fgXXXXXXgggmmmmmmmmmmmmmmmPmmf",
  "fgXXXXXXgggmmmmMmmmmmmmmmmmmmf",
  "fgXXXXXXgggmmmmmmmmmmmmmmmmmmf",
  "fgXXXDXXgggmmmmmmmmmmmmmmmmmmf",
  "fggggdggwggmmmmmmmmmmmmmmmmmmf",
  "fggggdgggggmmmmmmmmmmmmmmmmmmf",
  "fggggdgggggmmmmmmmmmmmmmmmmmmf",
  "fddddddddddddddddddddddddddddf",
  "fmmmmmmmmmddddddddddmmmmmmmmmm",  -- gap in the fence on the right:
  "fmmmmmmmmmdhhhhhhhhdmmmmmmmmmm",  -- the raccoon's way in
  "fmmmmmmmmmdhhhhhhhhdmmmmmmmmmf",
  "fmmmmmMmmmdhhhhhhhhdmmmmmmmmmf",
  "fmmmmmmmmmdhhhhhhhhdmmmmmmmPmf",
  "fmmmmmmmmmdhhhhhhhhdmmmmmmmmmf",
  "fmmmmmmmmmddddddddddmmmmmmmmmf",
  "fmmmmmmmmmmmmmmmmmmmmmmmmmmmmf",
  "fmmmmmmmmmmmmmmmmmmmmmmmmmmmmf",
  "fmmmmmmmmmmmmmmmmmmmmmmMmmmmmf",
  "fmPmmmmmmmmmmmmmmmmmmmmmmmmmmf",
  "fmmmmmmmmmmmmmmmmmmmmmmmmmmmmf",
  "fmmmmmmmmmmmmmmmmmmmmmmmmmmmmf",
  "ffffffffffffffffffffffffffffff",
  -- a gap of nothing, so the farm is never seen from inside
  "nnnnnnnnnnnnnnnnnnnnnnnnnnnnnn",
  "nnnnnnnnnnnnnnnnnnnnnnnnnnnnnn",
  "nnnnnnnnnnnnnnnnnnnnnnnnnnnnnn",
  "nnnnnnnnnnnnnnnnnnnnnnnnnnnnnn",
  "nnnnnnnnnnnnnnnnnnnnnnnnnnnnnn",
  "nnnnnnnnnnnnnnnnnnnnnnnnnnnnnn",
  "nnnnnnnnnnnnnnnnnnnnnnnnnnnnnn",
  -- inside the house
  "WWWWWWWWWWWWnnnnnnnnnnnnnnnnnn",
  "WBHHHHHHKHHWnnnnnnnnnnnnnnnnnn",
  "WBHHHHHHHHHWnnnnnnnnnnnnnnnnnn",
  "WHHHHHHHHHHWnnnnnnnnnnnnnnnnnn",
  "WHHHTHHHHHHWnnnnnnnnnnnnnnnnnn",
  "WHHHHHHHHHHWnnnnnnnnnnnnnnnnnn",
  "WHHHHHHHHHHWnnnnnnnnnnnnnnnnnn",
  "WWWWWEWWWWWWnnnnnnnnnnnnnnnnnn",
}

map.cols = #layout[1]
map.rows = #layout
map.width = map.cols * map.TILE
map.height = map.rows * map.TILE
map.farmRows = 24                         -- the farm part (the house inside is below)
map.farmHeight = map.farmRows * map.TILE

-- Where Thea starts (in pixels, at her feet): just outside the front door
map.startX, map.startY = 5.5 * map.TILE, 6.6 * map.TILE
-- (Where she wakes up and where she comes in are worked out further down,
-- from where the bed and the way out are in the layout.)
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

-- How high the ground is at a tile: 0 = level, above = raised, below 0 =
-- water. src/farm.lua fills this in once the farm exists.
function map.heightAt(col, row) return 0 end

-- Fences, the well, the house, trees, walls and furniture block walking.
local SOLID = { M = true, P = true, f = true, w = true, X = true, W = true, B = true, T = true, K = true, n = true }
function map.isSolid(x, y)
  return SOLID[map.tileAt(x, y)] == true
end

-- Is this tile inside the house? (Everything below the farm is.)
function map.isInside(col, row)
  return row > map.farmRows
end

-- The outline, in pixels, of every tile with one of these letters
local function outline(letters)
  local c1, r1, c2, r2 = 99, 99, 0, 0
  for row, line in ipairs(layout) do
    for col = 1, #line do
      if letters:find(line:sub(col, col), 1, true) then
        c1, r1 = math.min(c1, col), math.min(r1, row)
        c2, r2 = math.max(c2, col), math.max(r2, row)
      end
    end
  end
  return { x = (c1 - 1) * map.TILE, y = (r1 - 1) * map.TILE,
           w = (c2 - c1 + 1) * map.TILE, h = (r2 - r1 + 1) * map.TILE }
end
map.house = outline("XD")      -- the house from outside

map.room = outline("WE")       -- the room inside, walls included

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

-- Every tree on the farm: { col, row, kind = "maple" or "pine" }
map.trees = {}
for _, letter in ipairs({ "M", "P" }) do
  for _, t in ipairs(map.find(letter)) do
    t.kind = letter == "M" and "maple" or "pine"
    table.insert(map.trees, t)
  end
end

-- Where she wakes up: beside the lower half of the bed
do
  local bed = map.find("B")[2]
  map.bedsideX, map.bedsideY = (bed.col + 0.5) * map.TILE, (bed.row - 0.4) * map.TILE
  -- Where she stands after coming in the front door: just above the way out
  local exit = map.find("E")[1]
  map.entryX, map.entryY = (exit.col - 0.5) * map.TILE, (exit.row - 1.4) * map.TILE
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

-- Draw the fence piece for one fence tile (at its flat world position)
function map.drawFence(col, row)
  sprites.drawTile(fenceTile(col, row), (col - 1) * map.TILE, (row - 1) * map.TILE)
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
function map.draw(camX, camY, viewW, viewH, fieldTile)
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
      elseif ch == "M" or ch == "P" then name = grassTile(col, row)     -- grass under a tree
      elseif ch == "X" or ch == "D" then name = grassTile(col, row)   -- under the house picture
      elseif ch == "W" then name = "wall"
      elseif ch == "H" or ch == "E" or ch == "B" or ch == "T" or ch == "K" then name = "floor"
      elseif ch == "n" then name = nil                                 -- nothing: stays dark
      else name = fenceTile(col, row) end
      if name then sprites.drawTile(name, (col - 1) * map.TILE, (row - 1) * map.TILE) end
    end
  end
end

return map
