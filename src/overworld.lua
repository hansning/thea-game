-- src/overworld.lua: the area map, the county seen from far above
-- (data/overworld.lua). Thea walks across it, small, from one place to
-- another. Stepping onto a place (the farm, the village) zooms back in.
-- World time keeps running while she travels.
--
-- Positions here are "map pixels": 24 to a square, like the farm's tiles,
-- but drawn at half size, so the whole county feels far below.

local data = require("data.overworld")
local chunks = require("src.chunks")
local iso = require("src.iso")
local sprites = require("src.sprites")
local palette = require("data.palette")
local player = require("src.player")
local day = require("src.day")
local map = require("src.map")
local farm = require("src.farm")
local stills = require("src.stills")           -- draws the trees in groups
local softGround = require("src.soft_ground")
local coast = require("src.coast")              -- rounded shores and fields
local fog = require("src.fog")                 -- the white cloud over land she hasn't seen

local overworld = {
  x = 0, y = 0,        -- where Thea is, in map pixels (at her feet)
  arrived = nil,       -- the place she just stepped onto (main.lua zooms in)
}

local T = 24
overworld.ZOOM = 0.75  -- drawn smaller: everything looks far away
local LEVEL = 8        -- screen pixels per level of height

-- The letter at a square anywhere on the big map (src/chunks.lua makes the
-- land as it's needed)
function overworld.letter(col, row) return chunks.letter(col, row) end
local function letterAt(x, y) return overworld.letter(math.floor(x / T) + 1, math.floor(y / T) + 1) end
local function walkable(x, y) return letterAt(x, y) ~= "~" end

-- The farm's block of squares on the map, in map pixels
local farmBlock
do
  local b = data.places["base.farm"].block
  local c1, r1 = b.col, b.row
  local w, h = b.w * T, b.h * T
  -- the whole farm (120 x 96 tiles) shrunk to fit, centred in the block
  local scale = math.min(w / map.farmCols, h / map.farmRows)
  farmBlock = { x = (c1 - 1) * T + (w - scale * map.farmCols) / 2, y = (r1 - 1) * T + (h - scale * map.farmRows) / 2,
                s = scale, col = c1, row = r1 }
end

-- The same for the main town: Bramblewick's streets and buildings, shrunk
local townBlock
do
  local b = data.places["base.village"].block
  local reg = map.regions.village
  local tw, th = reg.cols, reg.last - reg.first + 1        -- the town in tiles
  local w, h = b.w * T, b.h * T
  local scale = math.min(w / tw, h / th)
  townBlock = { x = (b.col - 1) * T + (w - scale * tw) / 2, y = (b.row - 1) * T + (h - scale * th) / 2,
                s = scale, col = b.col, row = b.row, w = tw, h = th, first = reg.first }
end

-- Smooth ground. Each square has one height (chunks.height), but the land is
-- drawn through the corners of the squares: a corner sits at the average
-- height of the four squares that meet there. So a hill is a soft slope
-- that rises and falls, not a stack of blocks, and shores slope gently into
-- the water. (The same idea as the farm's ground in src/world_draw.lua.)
-- (Remembered: the land never changes. forgetFar, below, lets go of far ones.)
local lifts = {}
local function cornerLift(col, row)       -- the top corner of square (col, row), in screen pixels
  local k = row * 4096 + col
  local h = lifts[k]
  if h then return h end
  h = (chunks.height(col - 1, row - 1) + chunks.height(col, row - 1)
     + chunks.height(col - 1, row) + chunks.height(col, row)) / 4 * LEVEL
  lifts[k] = h
  return h
end
-- How high the ground is under any map point, blended between the corners
local function liftAt(x, y)
  local col, row = math.floor(x / T) + 1, math.floor(y / T) + 1
  local fx, fy = x / T - (col - 1), y / T - (row - 1)
  local a, b = cornerLift(col, row), cornerLift(col + 1, row)
  local c, d = cornerLift(col, row + 1), cornerLift(col + 1, row + 1)
  local top, bottom = a + (b - a) * fx, c + (d - c) * fx
  local ground = top + (bottom - top) * fy
  -- on a bridge over a gorge she's up on its deck, not down on the river
  local deck = chunks.deck(col, row)
  if deck then return math.max(ground, deck * LEVEL) end
  return ground
end

-- The square Thea is on
local function squareOf(x, y) return math.floor(x / T) + 1, math.floor(y / T) + 1 end
local lastCol, lastRow

-- Lift the fog around her and keep the chunks around her loaded, each
-- time she steps onto a new square
local function lookAround()
  local col, row = squareOf(overworld.x, overworld.y)
  chunks.update(col, row)
  if col ~= lastCol or row ~= lastRow then
    chunks.reveal(col, row)
    lastCol, lastRow = col, row
  end
end

-- The square just outside a place where Thea comes out: on its road if
-- one touches it, otherwise any dry square beside it
function overworld.doorstep(placeId)
  local b = data.places[placeId].block
  -- best: the road by the middle of its north side (the way out of the farm
  -- is in its top fence, so she comes out there)
  local mc, mr = b.col + math.floor(b.w / 2), b.row - 1
  if overworld.letter(mc, mr) == "=" then return mc, mr end
  local spare
  for row = b.row - 1, b.row + b.h do
    for col = b.col - 1, b.col + b.w do
      local inside = col >= b.col and col < b.col + b.w and row >= b.row and row < b.row + b.h
      if not inside then
        local ch = overworld.letter(col, row)
        if ch == "=" then return col, row end
        if ch ~= "~" and not spare then spare = { col, row } end
      end
    end
  end
  return spare[1], spare[2]
end

-- Put Thea on the map, coming out of a place ("base.farm", "base.village")
function overworld.enter(placeId)
  local col, row = overworld.doorstep(placeId)
  overworld.x, overworld.y = (col - 0.5) * T, (row - 0.5) * T
  overworld.lift = liftAt(overworld.x, overworld.y)
  overworld.arrived = nil
  overworld.from = placeId
  fog.reset()
  lastCol = nil
  lookAround()
end

-- dx, dy = the stick or D-pad, and run = 0 to 1, like on the farm
function overworld.update(dt, dx, dy, run)
  local speed = data.speed * (letterAt(overworld.x, overworld.y) == "=" and data.roadSpeed or 1)
  player.runWith(dt, run, dx ~= 0 or dy ~= 0, function(times)
    local x, y, step = overworld.x, overworld.y, speed * times * dt
    if walkable(x + dx * step, y) then overworld.x = x + dx * step end
    if walkable(overworld.x, y + dy * step) then overworld.y = y + dy * step end
    return overworld.x ~= x or overworld.y ~= y
  end)
  lookAround()
  -- she rises and dips smoothly with the ground
  overworld.lift = liftAt(overworld.x, overworld.y)
  -- stepped onto a place? (not the one she just left, until she steps off it)
  local here = letterAt(overworld.x, overworld.y)
  local onPlace
  for id, p in pairs(data.places) do if p.letter == here then onPlace = id end end
  if onPlace and onPlace ~= overworld.from then overworld.arrived = onPlace end
  if not onPlace then overworld.from = nil end
end

-- The name of the place Thea is next to or on (for the HUD), or nil
function overworld.placeName()
  local here = letterAt(overworld.x, overworld.y)
  for _, p in pairs(data.places) do if p.letter == here then return p.name end end
  -- by the broken bridge
  local b = data.brokenBridge
  local col, row = squareOf(overworld.x, overworld.y)
  if math.abs(col - b.at[1]) <= b.near and math.abs(row - b.at[2]) <= b.near then return b.note end
end

-- ---------------------------------------------------------------- drawing
local sheet, quads
local CELL = 32           -- the ground sheet's cell size (32, or 64 for the painted one)
local GROUND = { g = { 22, 23 }, t = { 33, 34 }, f = { 26, 25 }, h = { 22, 23 }, ["="] = { 0 }, b = { 9 },
                 F = { 22 }, V = { 22 }, ["~"] = { 96, 99 },
                 W = { 25, 26 }, G = { 11 }, H = { 33, 34 }, P = { 9 }, m = { 22, 23, 22, 63 },
                 r = { 35, 36 }, O = { 33 }, A = { 61 }, C = { 61 } }
-- (two rolls of the map's own dice: the old sum here repeated along slanting
-- lines, so lone trees stood in rows)
local function hash(c, r)
  c, r = math.floor(c), math.floor(r)
  return (math.floor(chunks.dice(c, r, 21) * 255 + 0.5) * 256 + math.floor(chunks.dice(c, r, 22) * 255 + 0.5)) % 1000
end

local function loadQuads()
  -- Gemini's painted ground when it's loaded (laid out like scrabling's
  -- sheet, at 2x, with no outlines round each tile: Hans, 2026-12-08), else
  -- scrabling's tiles
  sheet = sprites.groundImage or sprites.isoTilesImage
  CELL = sheet:getWidth() / 11
  quads = {}
  for i = 0, 120 do
    quads[i] = love.graphics.newQuad((i % 11) * CELL, math.floor(i / 11) * CELL, CELL, CELL, sheet:getDimensions())
  end
end

-- The colour of one farm tile, seen from far above (the real farm right now)
local TREES = { M = true, P = true, Y = true, O = true }
local function farmColour(col, row)
  local ch = map.letter(col, row)
  if ch == "f" or ch == "R" or ch == "Q" or ch == "S" then return nil end   -- fences: too thin to see
  if ch == "d" then return "soil_light" end
  if ch == "w" then return "limestone" end
  local plot = farm.plotAt(col, row)
  if not plot then return nil end                  -- the yard, under the house and trees
  if plot.height < 0 then return "lake" end
  if plot.crop then return farm.isReady(plot) and "carrot" or "leaf" end
  if plot.vineOf then return "leaf" end
  if plot.soil == "fallow" or plot.soil == "meadow" or plot.soil == "grass" then return nil end
  if plot.soil == "loose" then return "soil" end
  if plot.soil == "bed" then return "soil_dark" end
  return "soil_light"                               -- the old packed field
end

-- A little picture of a place seen from far above: one pixel for each of
-- its tiles, in that tile's colour (with a touch of variation, like brush
-- strokes), drawn with smooth filtering so neighbouring tiles blend softly
-- into each other instead of showing as blocky squares (Hans, 2026-12-09:
-- "it's pixelly right now"). One small image, one draw call.
-- colourAt(col, row) gives a palette name for the tile at (col, row), or nil
-- for plain grass: that stays see-through, so the map's own painted grass shows
-- and the place sits in the land instead of on a green mat (Hans, 2026-12-24).
local PATCH_SOLID, PATCH_EDGE = 0.8, 5      -- how solid its colours are; tiles over which they fade at the block's edge
local function patchImage(cols, rows, colourAt)
  local data = love.image.newImageData(cols, rows)
  for row = 1, rows do
    for col = 1, cols do
      local name = colourAt(col, row)
      local r, g, b = palette.get(name or "grass_dark")
      local v = 0.94 + (hash(col, row) % 13) / 100          -- 0.94 to 1.06
      local rim = math.min(1, math.min(col, row, cols + 1 - col, rows + 1 - row) / PATCH_EDGE)
      data:setPixel(col - 1, row - 1, math.min(1, r * v), math.min(1, g * v), math.min(1, b * v), name and PATCH_SOLID * rim or 0)
    end
  end
  local img = love.graphics.newImage(data)
  img:setFilter("linear", "linear")
  return img
end
-- draw a patchImage over its block (x0, y0 = its top-left in map pixels;
-- size = map pixels per tile), on the flat ground
local function drawPatch(img, x0, y0, size)
  iso.flat(function()
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(img, x0, y0, 0, size, size)
  end)
end
local farmPatch, farmPatchVersion, farmPatchAt = nil, -1, -100
local FARM_PATCH_TIME = 120   -- seconds between looks at the farm's ripening crops (tiny from up here)
local farmTrees = {}
local townPatch

-- The farm on the map: a tiny copy of the real one, with its fields, crops,
-- pond, house and trees as they are today
local function drawMiniFarm(standing, season, world, lift)
  local function add(depth, fn)
    table.insert(standing, { depth = depth, draw = function()
      love.graphics.push()
      love.graphics.translate(0, -lift)
      fn()
      love.graphics.pop()
    end })
  end
  local b = farmBlock
  -- one little square for every 2 x 2 tiles (the farm is 120 x 96 tiles:
  -- one per tile would be too many on the handheld). Worked out again when
  -- the farm changes, and now and then for crops ripening.
  local now = love.timer.getTime()
  if not farmPatch or farmPatchVersion ~= farm.version or now - farmPatchAt > FARM_PATCH_TIME then
    if farmPatch then farmPatch:release() end
    farmPatch = patchImage(map.farmCols, map.farmRows, farmColour)
    farmPatchVersion, farmPatchAt = farm.version, now
    farmTrees = {}                                  -- the trees still standing
    -- (every fourth one, drawn twice as big: the farm is so big that all of
    -- them would be specks, and a lot of extra drawing)
    local n = 0
    for _, t in ipairs(map.trees) do
      if t.row <= map.farmRows then
        n = n + 1
        if n % 4 == 0 and not farm.isStump(t.col, t.row) then table.insert(farmTrees, t) end
      end
    end
  end
  drawPatch(farmPatch, b.x, b.y, b.s)
  local k = b.s / map.TILE                          -- how much smaller than the real farm
  -- the house
  local h = map.house
  add(b.x + (h.x + h.w / 2) * k + b.y + (h.y + h.h / 2) * k, function()
    -- Gemini's painted farmhouse, small (the old picture if it's missing)
    -- (twice its real size, so it can be picked out on such a big farm)
    if world.drawBuildingArt("farmhouse", false, b.x + (h.x - h.w / 2) * k, b.y + (h.y - h.h / 2) * k,
        b.x + (h.x + h.w * 1.5) * k, b.y + (h.y + h.h * 1.5) * k) then return end
    local px, py = iso.point(b.x, b.y)
    local o = world.HOUSE_ISO_ORIGIN
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(sprites.houseIsoImage, px - o[1] * k, py - o[2] * k, 0, k, k)
  end)
end
-- The little farm's trees (felled ones are left out), as still things that
-- are drawn in a group with the map's own trees. Made again with the patch above.
local farmTreeThings = { trees = nil }
local function miniFarmTrees(season, world, lift)
  local kept = farmTreeThings
  if kept.trees == farmTrees and kept.season == season then return kept end
  farmTreeThings = { trees = farmTrees, season = season }
  local b = farmBlock
  local k = b.s / map.TILE
  for _, t in ipairs(farmTrees) do
    local tx, ty = b.x + (t.col - 0.5) * b.s, b.y + (t.row - 0.5) * b.s
    table.insert(farmTreeThings, { depth = tx + ty, still = true, draw = function()
      local px, py = iso.point(tx, ty)
      love.graphics.push()
      love.graphics.translate(0, -lift)
      love.graphics.setColor(1, 1, 1)
      -- Gemini's painted tree, small; the old pixel one if it's missing
      if not world.drawPaintedTree(t.letter, season, nil, px, py, 0, k * 2, true) then
        local img, q = world.treePicture(t.letter, season)
        stills.sprite(img, q, px, py, 0, k * 3.2, k * 3.2, 24, 70)
      end
      love.graphics.pop()
    end })
  end
  return farmTreeThings
end

-- The main town on the map: a tiny copy of Bramblewick, with its streets,
-- square, lawns and every building in its own colours (src/map.lua, data/village.lua)
local TOWN_GROUND = { c = "sand_light", Z = "sand_light", s = "limestone", N = "limestone", ["!"] = "limestone",
                      ["~"] = "lake", ["="] = "fence", b = "sand_light", L = "sand_light" }
-- The town's buildings, small, painted side by side into one picture
-- (Hans, 2026-12-22). Drawn straight from their big paintings they were some
-- fifty separate pictures a frame, which was half the map's drawing work.
-- Done again when the season (and so the paintings) or the sharpness changes.
local townSheet, townSmall, townSeason, townRes, townScale
-- The same for the farms and smaller towns, by place ID, and where in its
-- block (map pixels) each of a place's first three buildings stands
local placesSmall = {}
local SPOTS = { { 1, 3, 21, 19 }, { 26, 5, 46, 21 }, { 14, 30, 30, 43 } }
local TOWN_SHEET = 1024                    -- the picture's size in pixels
local function paintTown(world)
  local b = townBlock
  townSeason, townRes = day.season().key, iso.res
  townScale = math.max(1, iso.res) * overworld.ZOOM         -- picture pixels per screen unit: as sharp as it's shown
  townSmall = {}
  if townSheet then townSheet:release() end
  townSheet = love.graphics.newCanvas(TOWN_SHEET, TOWN_SHEET)
  townSheet:setFilter("linear", "linear")
  love.graphics.push("all")
  love.graphics.setCanvas(townSheet)
  love.graphics.setShader()
  love.graphics.clear(0, 0, 0, 0)
  local px, py, tall = 0, 0, 0             -- the next free spot, and how tall this row of pictures is
  -- paint one building, small, into the next free spot, and add it to "list"
  local function paintSmall(list, def, x1, y1, x2, y2)
    local t = { depth = (x1 + x2) / 2 + (y1 + y2) / 2, def = def, x1 = x1, y1 = y1, x2 = x2, y2 = y2 }
    local left, top, right, bottom = world.buildingArtBox(def.art, def.art_flip, x1, y1, x2, y2)
    if left then
      -- whole units, with one spare all round so neighbours never touch
      left, top = math.floor(left) - 1, math.floor(top) - 1
      local w = math.ceil((math.ceil(right) + 1 - left) * townScale)
      local h = math.ceil((math.ceil(bottom) + 1 - top) * townScale)
      if px + w > TOWN_SHEET then px, py, tall = 0, py + tall, 0 end
      if py + h <= TOWN_SHEET then       -- (no room left: it falls back to boxes)
        love.graphics.origin()
        love.graphics.translate(px, py)
        love.graphics.scale(townScale)
        love.graphics.translate(-left, -top)
        world.drawBuildingArt(def.art, def.art_flip, x1, y1, x2, y2)
        t.quad = love.graphics.newQuad(px, py, w, h, TOWN_SHEET, TOWN_SHEET)
        t.x, t.y = left, top
        px, tall = px + w, math.max(tall, h)
      end
    end
    list[#list + 1] = t
  end
  for _, bd in ipairs(map.buildings) do
    if bd.region == "village" then
      paintSmall(townSmall, bd.def,
        b.x + (bd.col1 - 1) * b.s + 1, b.y + (bd.row1 - b.first) * b.s + 1,
        b.x + bd.col2 * b.s - 1, b.y + (bd.row2 - b.first + 1) * b.s - 1)
    end
  end
  -- the neighbours' farms and the smaller towns: two or three of their own
  -- buildings each, bigger than life so they can be told apart (2026-12-22)
  placesSmall = {}
  for placeId, p in pairs(data.places) do
    if p.region and p.region ~= "village" then
      local x, y, list = (p.block.col - 1) * T, (p.block.row - 1) * T, {}
      for _, bd in ipairs(map.buildings) do
        local spot = SPOTS[#list + 1]
        if bd.region == p.region and spot then
          paintSmall(list, bd.def, x + spot[1], y + spot[2], x + spot[3], y + spot[4])
        end
      end
      if #list > 0 then placesSmall[placeId] = list end
    end
  end
  love.graphics.pop()
end
-- Put a list of small buildings (from paintTown) with the standing things
local function drawSmall(standing, world, list, lift)
  for _, t in ipairs(list) do
    table.insert(standing, { depth = t.depth, premul = t.quad ~= nil, draw = function()
      if t.quad then
        love.graphics.setColor(1, 1, 1)
        love.graphics.draw(townSheet, t.quad, t.x, t.y - lift, 0, 1 / townScale, 1 / townScale)
        return
      end
      -- (no painting for this one: plain boxes)
      love.graphics.push()
      love.graphics.translate(0, -lift)
      local def, x1, y1, x2, y2 = t.def, t.x1, t.y1, t.x2, t.y2
      world.box(x1, y1, x2, y2, 7, 0, def.wall, def.wall, "limestone")            -- walls
      world.box(x1 - 1, y1 - 1, x2 + 1, y2 + 1, 3, 7, def.roof, def.roof, def.trim) -- roof
      love.graphics.pop()
    end })
  end
end
local function drawMiniTown(standing, world, lift)
  local b = townBlock
  -- one little square for every 2 x 2 tiles, worked out once (the town's
  -- streets never change)
  townPatch = townPatch or patchImage(b.w, b.h, function(col, row)
    return TOWN_GROUND[map.letter(col, b.first + row - 1)]
  end)
  drawPatch(townPatch, b.x, b.y, b.s)
  drawSmall(standing, world, townSmall, lift)
end

-- Stand-in pictures for the neighbours' farms and the wild areas, made of
-- boxes like the village. x, y = the top corner of the place's first square
-- (each place is a block of squares on the map; the picture spans it).
local worldRef
local function drawPlaceIcon(ch, x, y)
  local box = worldRef.box
  if ch == "H" then
    -- Heron Marsh: a still pool ringed with reeds
    iso.flat(function()
      love.graphics.setColor(palette.get("lake"))
      love.graphics.ellipse("fill", x + 24, y + 24, 16, 14)
    end)
    for i, p in ipairs({ { 8, 14 }, { 12, 34 }, { 38, 12 }, { 36, 36 }, { 24, 6 } }) do
      box(x + p[1], y + p[2], x + p[1] + 2, y + p[2] + 2, 7 + i % 3, 0, "wheat", "wheat_dark", "leaf_dark")
    end
  elseif ch == "O" then
    -- Cedar Hollow: a dark, tight stand of tall cedars
    for i, p in ipairs({ { 10, 10 }, { 26, 8 }, { 18, 22 }, { 36, 20 }, { 8, 34 }, { 28, 34 }, { 40, 38 } }) do
      box(x + p[1], y + p[2], x + p[1] + 4, y + p[2] + 4, 4, 0, "bark", "bark", "ink")
      box(x + p[1] - 2, y + p[2] - 2, x + p[1] + 6, y + p[2] + 6, 14 + i % 3 * 3, 4, "leaf_dark", "grass_dark", "ink")
    end
  elseif ch == "N" then
    -- the North Woods: a tight stand of Gemini's painted trees, a little
    -- bigger than the woods around them, so the way in stands out
    local season = ({ spring = 1, summer = 2, autumn = 3, winter = 4 })[day.season().key]
    for i, p in ipairs({ { 14, 10 }, { 40, 8 }, { 26, 24 }, { 52, 22 }, { 10, 40 }, { 38, 42 }, { 60, 50 }, { 24, 60 }, { 50, 64 } }) do
      local px, py = iso.point(x + p[1], y + p[2])
      love.graphics.setColor(1, 1, 1)
      if not (worldRef and worldRef.drawPaintedTree(nil, season, i * 3, px, py, i, 0.38)) then
        box(x + p[1], y + p[2], x + p[1] + 4, y + p[2] + 4, 18, 0, "leaf", "leaf_dark", "ink")
      end
    end
  elseif ch == "P" then
    -- Sandbar Point: two driftwood logs on the beach
    box(x + 6, y + 6, x + 22, y + 10, 3, 0, "driftwood", "limestone", "driftwood")
    box(x + 28, y + 12, x + 42, y + 15, 3, 0, "driftwood", "limestone", "driftwood")
  elseif ch == "J" then
    -- Whistling Dunes: clumps of dune grass on the sand
    for i, p in ipairs({ { 8, 10 }, { 30, 6 }, { 20, 26 }, { 42, 24 }, { 10, 42 }, { 34, 44 } }) do
      local px, py = iso.point(x + p[1], y + p[2])
      love.graphics.setColor(1, 0.95, 0.7)
      sprites.drawPainted("base.tufts", "tuft" .. (i % 3 + 1), 0, px, py, i % 2 == 0, 0.6)
    end
  elseif ch == "I" then
    -- Ironwood Bluffs: big slabs of limestone
    for i, p in ipairs({ { 8, 8, 0.4 }, { 38, 12, 0.3 }, { 12, 38, 0.32 }, { 42, 42, 0.42 } }) do
      local px, py = iso.point(x + p[1], y + p[2])
      love.graphics.setColor(1, 1, 1)
      if not sprites.drawPainted("base.boulder", "still", 0, px, py, i % 2 == 0, p[3]) then
        box(x + p[1] - 5, y + p[2] - 4, x + p[1] + 5, y + p[2] + 4, 6, 0, "limestone", "fur_grey", "fur_dark")
      end
    end
  end
end

-- The way into the North Woods (Hans, 2026-12-09: "the wilderness area
-- needs an entrance"): a log gateway over the lane where it reaches the
-- trees, and a signpost beside it. x, y = the top corner of the woods' first
-- square; the lane from home arrives in the middle of its bottom edge.
local function woodsGate(x, y)
  return x + 60, y + 98, function()
    local box = worldRef.box
    local gx, gy = x + 60, y + 98
    local sx, sy = iso.point(gx, gy)
    love.graphics.setColor(1, 1, 1)
    local winter = require("src.day").season().key == "winter"
    if sprites.drawPainted("base.town_signs", winter and "gate_winter" or "gate", 0, sx, sy, true) then
      box(gx + 14, gy + 5, gx + 15, gy + 6, 9, 0, "fence_dark", "fence_dark", "bark")    -- the signpost
      box(gx + 11, gy + 4.5, gx + 19, gy + 6.5, 4, 7, "cream", "sand_light", "fence")    -- its board
      return
    end
    box(gx - 9, gy - 2, gx - 6, gy + 1, 16, 0, "bark", "bark", "fence_dark")           -- left post
    box(gx + 6, gy - 2, gx + 9, gy + 1, 16, 0, "bark", "bark", "fence_dark")           -- right post
    box(gx - 11, gy - 1.5, gx + 11, gy + 0.5, 3, 15, "fence", "fence_dark", "bark")    -- the log across the top
    box(gx + 14, gy + 5, gx + 15, gy + 6, 9, 0, "fence_dark", "fence_dark", "bark")    -- the signpost
    box(gx + 11, gy + 4.5, gx + 19, gy + 6.5, 4, 7, "cream", "sand_light", "fence")    -- its board
  end
end

-- Drifting mist over the fog of war. Puffs sit on a fixed grid of the map
-- (every MIST_STEP squares), each drifting slowly with the breeze across its
-- own little patch, fading in, then out, then starting again. A puff only
-- shows over land Thea hasn't seen (and, fainter, just inside its edge), so
-- the mist rolls along the fog's edge and over the unknown. All puffs go in one sprite batch: one draw call,
-- cheap enough for the handheld.
-- Has Thea seen this square? Remembered between frames (the mist asks about
-- the same squares again and again); forgotten when she reaches a new
-- square, since that's when more fog lifts.
local seenMemo = {}
local function seenAt(col, row)
  local k = row * 4096 + col
  local v = seenMemo[k]
  if v == nil then v = chunks.isSeen(col, row); seenMemo[k] = v end
  return v
end
local MIST_STEP = 3          -- squares between puffs
local MIST_TIME = 14         -- seconds for one puff to drift across its patch
local mistBatch, mistAt = nil, -1
local MIST_RATE = 1 / 8      -- the puffs are moved 8 times a second (they drift slowly)
local function drawMist(qc, qr, reach, camX, camY, view, now, viewW, force)
  if not sprites.mistImage then return end
  mistBatch = mistBatch or love.graphics.newSpriteBatch(sprites.mistImage, 800, "stream")
  -- working out every puff each frame was one of the map's biggest costs;
  -- in between, the same batch is simply drawn again
  if not force and now - mistAt < MIST_RATE then
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(mistBatch)
    return
  end
  mistAt = now
  -- (puffs a little outside the view too, since the batch is kept a few frames)
  camX, camY, view, viewW = camX - 16, camY - 16, view + 32, (viewW or view) + 32
  mistBatch:clear()
  local bright, hollow = { palette.get("cream", 0.8) }, { palette.get("lake_light", 0.55) }
  local mw, mh = sprites.MIST_W, sprites.MIST_H
  local c0 = math.floor((qc - reach) / MIST_STEP) * MIST_STEP
  local r0 = math.floor((qr - reach) / MIST_STEP) * MIST_STEP
  for ar = r0, qr + reach, MIST_STEP do
    for ac = c0, qc + reach, MIST_STEP do
      local h = hash(ac, ar)
      local phase = (now / MIST_TIME + h / 1000) % 1      -- 0..1 through its drift
      -- where the puff is now, in squares: drifting east and a little south
      local c = ac + phase * MIST_STEP * 1.5
      local r = ar + phase * MIST_STEP * 0.5 + (h % 3) - 1
      local fc, fr = math.floor(c), math.floor(r)
      local sx, sy = iso.point((c - 1) * T, (r - 1) * T)
      -- (on screen is checked first: it's quicker than asking about the fog)
      if sx + mw * 2 >= camX and sx - mw * 2 <= camX + (viewW or view) and sy + mh * 2 >= camY and sy - mh * 2 <= camY + view then
        -- 1 over the cloud, 0.6 just inside its edge, and in between while it clears
        local strength = fog.thickness(fc, fr, seenAt)
        if strength < 0.6 then
          strength = math.max(strength, 0.6 * math.max(fog.thickness(fc + 2, fr, seenAt), fog.thickness(fc - 2, fr, seenAt),
            fog.thickness(fc, fr + 2, seenAt), fog.thickness(fc, fr - 2, seenAt)))
        end
        if strength > 0.02 then
          local a = math.sin(phase * math.pi) * strength          -- fades in and out
          local size = 1.8 + (h % 7) / 8
          -- two bright puffs for each soft blue one, which gives the cloud its hollows
          local tint = h % 3 == 0 and hollow or bright
          sy = sy - cornerLift(fc, fr)
          mistBatch:setColor(tint[1], tint[2], tint[3], a * tint[4])
          mistBatch:add(sx, sy, 0, size, size, mw / 2, mh / 2)
        end
      end
    end
  end
  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(mistBatch)
end

-- All the ground on screen goes into a few meshes (lists of triangles: land
-- with the tile pictures on it, painted land, and water), drawn with one call
-- each. Each square's triangles are worked out once and kept (squareOnMap,
-- below), so moving the view only gathers up the lists again.
-- two lists of triangles: the land (with tile pictures) and the water
-- (plain colour, so it can be any shade of the palette's lake blues)
local land = {}
local water = {}
local foam = {}            -- the white line where the water meets the land (plain colour too)
-- Every triangle corner goes into the list "emitted" points at
local emitted
local function emit(x, y, u, v, r, g, b, a)
  emitted[#emitted + 1] = { x, y, u, v, r, g, b, a }
end
-- Each square keeps its own place in the graphics chip's list of triangles
-- (its "block"), so when the view slides or fog lifts only the squares that
-- are new are handed over. Handing over all of them (some 20,000 corners) each
-- time froze the handheld for a moment, over and over (Hans, 2026-12-24).
-- list.mesh = the triangles; used = how many corners are in use so far;
-- blocks[first] = the corners placed there; free[n] = places for n corners
-- that nobody uses; wipe[first] = n: let go, but still showing the old square
local BLANKS = {}                         -- n -> n corners that draw nothing
local function newMesh(list, corners)
  local old = list.mesh
  list.mesh = love.graphics.newMesh(corners, "triangles", "dynamic")
  if list.texture then list.mesh:setTexture(list.texture) end
  for first, verts in pairs(list.blocks) do list.mesh:setVertices(verts, first) end
  if old then old:release() end
end
local function place(list, verts)
  local n = #verts
  if not list.blocks then list.blocks, list.free, list.wipe, list.used = {}, {}, {}, 0 end
  local spare = list.free[n]
  local first = spare and table.remove(spare)
  if not first then first = list.used + 1; list.used = list.used + n end
  list.wipe[first] = nil
  list.blocks[first] = verts
  if not list.mesh or list.used > list.mesh:getVertexCount() then newMesh(list, math.max(20000, list.used * 2))
  else list.mesh:setVertices(verts, first) end
  return first
end
local function unplace(list, first)
  local n = #list.blocks[first]
  list.blocks[first], list.wipe[first] = nil, n
  list.free[n] = list.free[n] or {}
  table.insert(list.free[n], first)
end
-- Clear away the let-go squares whose places weren't used again
local function wipe(list)
  if not list.wipe then return end
  for first, n in pairs(list.wipe) do
    if not BLANKS[n] then
      BLANKS[n] = {}
      for i = 1, n do BLANKS[n][i] = { 0, 0, 0, 0, 0, 0, 0, 0 } end
    end
    list.mesh:setVertices(BLANKS[n], first)
    list.wipe[first] = nil
  end
end
-- one square of land: n = which tile picture; a, b, c, d = the lift of its
-- top, right, left and bottom corners (screen pixels); shade = how bright
local function addTile(n, sx, sy, a, b, c, d, shade)
  local W, H = sheet:getDimensions()
  local k = CELL / 32                                 -- (the sheet's cells are 32 or 64 wide)
  local u0, v0 = (n % 11) * CELL, math.floor(n / 11) * CELL
  local tu, tv = (u0 + 16 * k) / W, (v0 + 8.5 * k) / H        -- the picture's diamond: top,
  local ru, rv = (u0 + 31.5 * k) / W, (v0 + 16 * k) / H       -- right,
  local bu, bv = (u0 + 16 * k) / W, (v0 + 23.5 * k) / H       -- bottom
  local lu, lv = (u0 + 0.5 * k) / W, (v0 + 16 * k) / H        -- and left points
  local tx, ty = sx, sy - a
  local rx, ry = sx + 16, sy + 8 - b
  local bx, by = sx, sy + 16 - d
  local lx, ly = sx - 16, sy + 8 - c
  local s = shade
  emit(tx, ty, tu, tv, s, s, s, 1); emit(rx, ry, ru, rv, s, s, s, 1); emit(bx, by, bu, bv, s, s, s, 1)
  emit(tx, ty, tu, tv, s, s, s, 1); emit(bx, by, bu, bv, s, s, s, 1); emit(lx, ly, lu, lv, s, s, s, 1)
end
-- one square of water. Each corner has its own shade of blue, rippling
-- slowly with time (rippleWater), so the lake shimmers instead of looking tiled.
-- Returns { verts = its six triangle corners, at = which map corner each one is }
local LAKE, LAKE_LIGHT = { palette.get("lake") }, { palette.get("lake_light") }
local function waterSquare(col, row, sx, sy, a, b, c, d)
  emitted = {}
  local r, g, bl = LAKE[1], LAKE[2], LAKE[3]
  local k = row * 4096 + col
  local top, right, bottom, left = k, k + 1, k + 4097, k + 4096
  emit(sx, sy - a, 0, 0, r, g, bl, 1); emit(sx + 16, sy + 8 - b, 0, 0, r, g, bl, 1)
  emit(sx, sy + 16 - d, 0, 0, r, g, bl, 1)
  emit(sx, sy - a, 0, 0, r, g, bl, 1); emit(sx, sy + 16 - d, 0, 0, r, g, bl, 1)
  emit(sx - 16, sy + 8 - c, 0, 0, r, g, bl, 1)
  return { verts = emitted, at = { top, right, bottom, top, bottom, left } }
end
-- Work out the water's colours for this moment. Four squares share each map
-- corner, so each corner's shade is worked out once and used by all of them.
local shades = {}
local onLand                    -- the mask of the land (src/coast.lua), made below
local function shallows(col, row) return math.min(0.55, coast.at(onLand, col - 1, row - 1) * 1.1) end
local function rippleWater(waters, now, from, to)
  for k in pairs(shades) do shades[k] = nil end
  local dr, dg, db = LAKE_LIGHT[1] - LAKE[1], LAKE_LIGHT[2] - LAKE[2], LAKE_LIGHT[3] - LAKE[3]
  for i = from, to do
    local w = waters[i]
    for j = 1, 6 do
      local at = w.at[j]
      local k = shades[at]
      if not k then
        local cc, rr = at % 4096, math.floor(at / 4096)
        k = 0.35 + 0.25 * math.sin(now * 0.9 + cc * 0.8 + rr * 0.55) + 0.15 * math.sin(now * 1.7 - cc * 0.3 + rr)
        -- (and paler in the shallows)
        k = math.max(0, math.min(1, k * 0.6 + shallows(cc, rr)))
        shades[at] = k
      end
      local v = w.verts[j]
      v[5], v[6], v[7] = LAKE[1] + dr * k, LAKE[2] + dg * k, LAKE[3] + db * k
    end
    water.mesh:setVertices(w.verts, w.first)
  end
end
-- Painted ground (data/overworld.lua paintedGround): one list of triangles
-- per big ground painting, drawn in the listed order, each square its slice
-- of the painting with a soft ragged edge where the ground changes
-- (src/soft_ground.lua). paintedOf[letter] = its list.
local painted, paintedOf = {}, {}
local addShore, addFields, roadUnder, roadList, addRoads, light       -- (below)
local FOAM = { palette.get("cream") }
local WIDE = 2.2      -- the map's edges fade out further: its squares stand for far more land
local function setupPainted()
  for _, def in ipairs(data.paintedGround or {}) do
    local pic = sprites.groundWorldByFile and sprites.groundWorldByFile[def.file]
    if pic then
      local tint = def.tint or { 1, 1, 1 }
      local k = def.scale or 1
      local list = { texture = pic.image, pw = 32 * pic.tiles * k, ph = 16 * pic.tiles * k,
                     wide = def.wide or WIDE, tr = tint[1], tg = tint[2], tb = tint[3] }
      if def.young then
        list.young = { pw = list.pw, ph = list.ph, tr = def.young[1], tg = def.young[2], tb = def.young[3] }
      end
      table.insert(painted, list)
      for ch in def.letters:gmatch(".") do paintedOf[ch] = list end
    end
  end
end
local UP, LIGHTS = { 0, 0, 0, 0 }, { 1, 1, 1, 1 }
-- one square of painted land: a, b, c, d = the lift of its top, right, left
-- and bottom corners; la..ld = the light at those corners; fringe = fade out
-- past the edges (only where a neighbour is a different ground)
local function addPainted(list, sx, sy, a, b, c, d, la, lb, lc, ld, fringe)
  UP[1], UP[2], UP[3], UP[4] = a, b, d, c
  LIGHTS[1], LIGHTS[2], LIGHTS[3], LIGHTS[4] = la, lb, ld, lc
  softGround.tile(emit, sx, sy, UP, LIGHTS, list.tr, list.tg, list.tb, list.pw, list.ph, fringe, nil, nil, list.wide)
end

-- What shows under a road square: the land beside it (the first neighbour
-- that isn't road), or "~" under a bridge
roadUnder = function(col, row)
  if chunks.overWater(col, row) then return "~" end
  for _, d in ipairs({ { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 } }) do
    local ch = overworld.letter(col + d[1], row + d[2])
    if ch ~= "=" and ch ~= "~" and paintedOf[ch] then return ch end
  end
  return "g"
end

-- Rounded outlines (src/coast.lua): the land against the water, and the
-- fields against the grass
onLand = coast.mask(function(col, row)
  local ch = overworld.letter(col, row)
  return not (ch == "~" or ch == "=" and chunks.overWater(col, row))
end, 0.05)
local inField = { f = coast.mask(function(col, row) return overworld.letter(col, row) == "f" end, 0.03),
                  h = coast.mask(function(col, row) return overworld.letter(col, row) == "h" end, 0.03) }
-- how solid the grass (or woods, or fields) is at a point: it thins out to
-- bare sand just before the water
local function awayFromShore(v) return math.max(0, math.min(1, (v - 0.58) / 0.2)) end
-- Emit one point of the ground, given in squares (src/coast.lua), at its own
-- height and light, both blended between its square's corners (cornerLight)
local LIT = {}
local function cornerLight(col, row)
  LIT[1], LIT[2], LIT[3], LIT[4] = light(col, row), light(col + 1, row), light(col, row + 1), light(col + 1, row + 1)
  LIT[5], LIT[6], LIT[7], LIT[8] = cornerLift(col, row), cornerLift(col + 1, row), cornerLift(col, row + 1), cornerLift(col + 1, row + 1)
  LIT.x, LIT.y = col - 1, row - 1
end
-- blend the four corners' values, from place "i" on in LIT
local function blend(i, x, y)
  local fx, fy = x - LIT.x, y - LIT.y
  return (LIT[i] + (LIT[i + 1] - LIT[i]) * fx) * (1 - fy) + (LIT[i + 2] + (LIT[i + 3] - LIT[i + 2]) * fx) * fy
end
local function groundPoint(list, x, y, tint, a)
  local px, py = iso.point(x * T, y * T)
  local s = blend(1, x, y) * tint
  emit(px, py - blend(5, x, y), px / list.pw, py / list.ph, list.tr * s, list.tg * s, list.tb * s, a)
end
-- a letter that's the same kind as this one, here or right beside: which square has it
local BESIDE = { { 0, 0 }, { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 }, { 1, 1 }, { -1, -1 }, { 1, -1 }, { -1, 1 } }
local function nearest(ch, col, row)
  for _, d in ipairs(BESIDE) do
    if overworld.letter(col + d[1], row + d[2]) == ch then return col + d[1], row + d[2] end
  end
end
-- The shore's part of a square: sand (or bare rock) up to a rounded, wet
-- edge, and a line of foam past it. parts = where its triangles go
addShore = function(parts, col, row)
  local list = nearest("k", col, row) and paintedOf.k or paintedOf.b
  cornerLight(col, row)
  emitted = {}
  coast.fill(onLand, col, row, 0.5, nil, 0.64, function(x, y, v)
    groundPoint(list, x, y, 0.74 + 0.26 * math.min(1, (v - 0.5) / 0.14), 1)
  end)
  if #emitted > 0 then parts[#parts + 1] = { list = list, verts = emitted } end
  emitted = {}
  coast.fill(onLand, col, row, 0.36, 0.52, nil, function(x, y, v)
    local px, py = iso.point(x * T, y * T)
    emit(px, py - blend(5, x, y), 0, 0, FOAM[1], FOAM[2], FOAM[3], math.max(0, math.min(1, (v - 0.36) / 0.13)) * 0.75)
  end)
  if #emitted > 0 then parts[#parts + 1] = { list = foam, verts = emitted } end
end
-- The fields' part of a square, each lot in its own shade
addFields = function(parts, col, row)
  for ch, mask in pairs(inField) do
    local _, most = coast.range(mask, col, row)
    if most > 0.4 then
      local fc, fr = nearest(ch, col, row)
      local list = paintedOf[ch]
      if fc and list then
        local dice = chunks.lotDice(fc, fr)
        local tint = 0.9 + (dice * 7 % 1) * 0.2
        -- (some ploughed lots are up already: young green rows)
        local look = ch == "f" and dice < 0.4 and list.young or list
        cornerLight(col, row)
        -- (by the shore the field thins out too, so it needs its little pieces)
        local fieldPlain = coast.range(onLand, col, row) > 0.8 and 0.5 or nil
        emitted = {}
        coast.fill(mask, col, row, 0.42, nil, fieldPlain, function(x, y, v)
          groundPoint(look, x, y, tint, math.min(1, (v - 0.42) / 0.08) * (fieldPlain and 1 or awayFromShore(coast.at(onLand, x, y))))
        end)
        if #emitted > 0 then parts[#parts + 1] = { list = list, verts = emitted } end
      end
    end
  end
end

-- The roads, as smooth ribbons along their lines (data/overworld.lua roads)
-- instead of a staircase of road squares (Hans, 2026-12-09: "roads should be
-- a bit more clear"). Each stretch is cut into short steps that follow the
-- ground's height; the middle of the ribbon is solid and its edges fade out,
-- so it lies softly on the land. Only the stretches near Thea are built,
-- when the rest of the ground is (one draw call).
-- data.roadPaint = { file, width (screen pixels), tint, bridge (tint over water) }
local function setupRoads()
  local def = data.roadPaint
  local pic = def and sprites.groundWorldByFile and sprites.groundWorldByFile[def.file]
  if not pic then return end
  roadList = { texture = pic.image, pw = 16 * pic.tiles, ph = 8 * pic.tiles,
               width = def.width or 5, tint = def.tint or { 1, 1, 1 }, bridge = def.bridge or def.tint or { 1, 1, 1 } }
end
-- One point along a road (kept with its stretch: the land never changes)
local function roadPoint(x, y)
  local col, row = math.floor(x / T) + 1, math.floor(y / T) + 1
  local px, py = iso.point(x, y)
  local wet = overworld.letter(col, row) == "=" and roadUnder(col, row) == "~"
  return { px, py, py - liftAt(x, y), wet and roadList.bridge or roadList.tint, col, row }
end
-- One step of ribbon between points p and q; sp, sq = how clear of fog they are
local function roadStep(list, nx, ny, p, q, sp, sq)
  local half, fade = list.width * 0.55, list.width
  emitted = {}
  -- three strips: faded edge, solid middle, faded edge
  local function v(e, seen, off, alpha)
    local qx, qy = e[1] + nx * off, e[2] + ny * off
    emit(qx, e[3] + ny * off, qx / list.pw, qy / list.ph, e[4][1], e[4][2], e[4][3], alpha * seen)
  end
  local function quad(o1, a1, o2, a2)
    v(p, sp, o1, a1); v(q, sq, o1, a1); v(q, sq, o2, a2)
    v(p, sp, o1, a1); v(q, sq, o2, a2); v(p, sp, o2, a2)
  end
  quad(-fade, 0, -half, 1)
  quad(-half, 1, half, 1)
  quad(half, 1, fade, 0)
  return emitted
end
local stretches            -- every straight stretch of road, with the points and steps worked out so far
-- A road's points with each bend turned into a curve: it leaves the straight
-- BEND squares before the corner and joins the next one as far after it.
-- (Corners where another road starts or ends stay put, so the roads still meet.)
local BEND, PIECES = 2.5, 6
local function isJunction(road, p)
  for _, other in ipairs(data.roads) do
    if other ~= road then
      for _, q in ipairs(other) do
        if math.abs(q[1] - p[1]) <= BEND and math.abs(q[2] - p[2]) <= BEND then return true end
      end
    end
  end
end
local function roundCorners(road)
  local out = { road[1] }
  for i = 2, #road - 1 do
    local a, b, c = road[i - 1], road[i], road[i + 1]
    local function toward(p)
      local dx, dy = p[1] - b[1], p[2] - b[2]
      local far = math.sqrt(dx * dx + dy * dy)
      local t = far > 0 and math.min(0.5, BEND / far) or 0
      return b[1] + dx * t, b[2] + dy * t
    end
    local px, py = toward(a)
    local qx, qy = toward(c)
    local pieces = PIECES
    if isJunction(road, b) then px, py, qx, qy, pieces = b[1], b[2], b[1], b[2], 0 end
    for k = 0, pieces do
      local t = pieces > 0 and k / pieces or 0
      local u = 1 - t
      out[#out + 1] = { u * u * px + 2 * u * t * b[1] + t * t * qx, u * u * py + 2 * u * t * b[2] + t * t * qy }
    end
  end
  out[#out + 1] = road[#road]
  return out
end
local function setupStretches()
  stretches = {}
  local STEP = T / 3                                  -- map pixels between points along the road
  for _, line in ipairs(data.roads) do
    local road = roundCorners(line)
    for k = 1, #road - 1 do
      local ax, ay = (road[k][1] - 0.5) * T, (road[k][2] - 0.5) * T
      local bx, by = (road[k + 1][1] - 0.5) * T, (road[k + 1][2] - 0.5) * T
      -- the ribbon's sideways direction on screen (flat), the same all along this stretch
      local sax, say = iso.point(ax, ay)
      local sbx, sby = iso.point(bx, by)
      local dx, dy = sbx - sax, sby - say
      local dl = math.sqrt(dx * dx + dy * dy)
      if dl > 0 then
        local len = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
        table.insert(stretches, { ax = ax, ay = ay, bx = bx, by = by, nx = -dy / dl, ny = dx / dl,
          steps = math.max(1, math.ceil(len / STEP)), points = {}, ribbon = {} })
      end
    end
  end
end
-- Which part of a stretch (from t0 to t1, each 0 to 1 along it) lies between
-- lo and hi, when it runs from a to b
local function clip(a, b, lo, hi, t0, t1)
  if a == b then
    if a < lo or a > hi then return 1, 0 end           -- (none of it)
    return t0, t1
  end
  local p, q = (lo - a) / (b - a), (hi - a) / (b - a)
  if p > q then p, q = q, p end
  return math.max(t0, p), math.min(t1, q)
end
addRoads = function(qc, qr, reach)
  local list = roadList
  if not list then return end
  if not stretches then setupStretches() end
  local x0, x1, y0, y1 = (qc - reach) * T, (qc + reach) * T, (qr - reach) * T, (qr + reach) * T
  for _, s in ipairs(stretches) do
    -- only the steps near Thea: a road can cross the whole county
    local t0, t1 = clip(s.ax, s.bx, x0, x1, 0, 1)
    t0, t1 = clip(s.ay, s.by, y0, y1, t0, t1)
    if t0 <= t1 then
      local points, ribbon = s.points, s.ribbon
      local prev, prevSeen
      for i = math.floor(t0 * s.steps), math.ceil(t1 * s.steps) do
        local p = points[i]
        if not p then
          local t = i / s.steps
          p = roadPoint(s.ax + (s.bx - s.ax) * t, s.ay + (s.by - s.ay) * t)
          points[i] = p
        end
        local seen = seenAt(p[5], p[6]) and 1 or 0
        if prev and (prevSeen > 0 or seen > 0) then
          -- (fog = which of its two ends were clear when it was made)
          local r, fog = ribbon[i], prevSeen * 2 + seen
          if not r or r.fog ~= fog then
            if r then unplace(list, r.first) end
            r = { fog = fog, verts = roadStep(list, s.nx, s.ny, prev, p, prevSeen, seen) }
            r.first = place(list, r.verts)
            ribbon[i] = r
          end
        end
        prev, prevSeen = p, seen
      end
    end
  end
  wipe(list)
end

-- (the land and water: only what's in use)
local function drawBlocks(list)
  if not list.mesh or list.used == 0 then return end
  list.mesh:setDrawRange(1, list.used)
  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(list.mesh)
end
local function wipeGround()
  wipe(water); wipe(foam); wipe(land)
  for _, list in ipairs(painted) do wipe(list) end
end
local function drawGround()
  drawBlocks(water)
  drawBlocks(foam)
  drawBlocks(land)
  for _, list in ipairs(painted) do drawBlocks(list) end
  if roadList then drawBlocks(roadList) end
end

local function byDepth(a, b) return a.depth < b.depth end
local TREE_SCALE = 0.3     -- the painted trees' size on the map (1 = their size on the farm)
-- something standing on the map, lifted up with the ground under it
-- (still = its drawing can be kept and drawn in a group: src/stills.lua)
local function put(list, depth, lift, fn, still)
  table.insert(list, { depth = depth, still = still, draw = function()
    love.graphics.push()
    love.graphics.translate(0, -lift)
    fn()
    love.graphics.pop()
  end })
end

-- the light at a corner, from the slope around it: land facing the light
-- (top left) a touch brighter, facing away a touch darker, high land a
-- little brighter. Worked out per corner, so the shading flows smoothly
-- over the hills instead of in one flat facet per square.
light = function(col, row)
  local h = cornerLift(col, row)
  local gx = cornerLift(col + 1, row) - cornerLift(col - 1, row)
  local gy = cornerLift(col, row + 1) - cornerLift(col, row - 1)
  -- (kept within limits, so steep mountainsides don't go black or burn out)
  return math.max(0.5, math.min(1.3, 0.86 + math.min(h / LEVEL, 5) * 0.03 + (gx * 0.16 + gy * 0.10) / LEVEL))
end

-- Everything about one square of the map: its triangles and what stands on
-- it. Returns { list = the mesh list its land goes in (nil: no land), verts =
-- the land's triangle corners, water = its water (or nil), things = what
-- stands there (or nil) }, or false when it's deep in the fog.
-- The squares near a farm with a crop to show (data/overworld.lua "crop")
-- (the picture of the hills' stones and crags: paintStones, below)
local stones = {}
local STONE_W, STONE_H, STONE_X, STONE_Y = 56, 48, 28, 42      -- each one's box, and where its foot is in it
-- { painting, pose, size } (data/painted.lua): 1 to 6 are the rocky hills'
-- stones, 7 to 9 the mountains' crags
local ROCKS = { { "base.rocks", "pale", 0.3 }, { "base.rocks", "loose", 0.34 }, { "base.rocks", "boulder", 0.28 },
                { "base.rocks", "mossy", 0.3 }, { "base.rocks", "ferny", 0.3 }, { "base.rocks", "stone", 0.34 },
                { "base.cave", "crag1", 0.3 }, { "base.cave", "crag2", 0.24 }, { "base.cave", "crag3", 0.19 } }
-- Painted once, small and side by side in one picture, so all of them on
-- screen go to the graphics chip together
local function paintStones()
  local k = math.max(1, iso.res) * overworld.ZOOM
  local w, h = math.ceil(STONE_W * k), math.ceil(STONE_H * k)
  local winter = day.season().key == "winter"
  local canvas = love.graphics.newCanvas(w * #ROCKS, h)
  love.graphics.push("all")
  love.graphics.setCanvas(canvas)
  love.graphics.setShader()
  love.graphics.setBlendMode("alpha")
  love.graphics.clear(0, 0, 0, 0)
  stones.quads, stones.scale, stones.res, stones.season = {}, k, iso.res, day.season().key
  for v, rock in ipairs(ROCKS) do
    stones.quads[v] = love.graphics.newQuad((v - 1) * w, 0, w, h, w * #ROCKS, h)
    love.graphics.origin()
    love.graphics.translate((v - 1) * w, 0)
    love.graphics.scale(k)
    if v > 6 then love.graphics.setColor(0.86, 0.84, 0.84) else love.graphics.setColor(1, 1, 1) end   -- (the crags are paler than the map's rock)
    local pose = rock[2]
    if winter and v > 6 then pose = pose .. "_winter" end
    sprites.drawPainted(rock[1], pose, 0, STONE_X, STONE_Y, false, rock[3])
  end
  love.graphics.pop()
  -- (a canvas's colours already have their see-through part multiplied in:
  -- undone here, so the stones blend like any other picture)
  local pixels = canvas:newImageData()
  pixels:mapPixel(function(_, _, r, g, b, a)
    if a > 0 then return math.min(1, r / a), math.min(1, g / a), math.min(1, b / a), a end
    return palette.get("fur_dark", 0)
  end)
  canvas:release()
  stones.image = love.graphics.newImage(pixels)
end
-- Which stone or crag stands on a square, or nil. They come in clusters, with
-- bare ground between, rather than one on every square.
local function rockOn(ch, col, row)
  local h = hash(col, row)
  if ch == "m" then
    if h < (chunks.drift(col, row, 5, 24) > 0.55 and 480 or 70) then return h % 6 + 1 end
  elseif ch == "k" or ch == "w" then
    if coast.range(onLand, col, row) > 0.7 and h < (chunks.drift(col, row, 6, 25) > 0.5 and 420 or 60) then return h % 3 + 7 end
  end
end
local cropOf = {}
for _, p in pairs(data.places) do
  if p.crop then
    for row = p.block.row - 4, p.block.row + p.block.h + 3 do
      for col = p.block.col - 4, p.block.col + p.block.w + 3 do cropOf[row * 4096 + col] = p.crop end
    end
  end
end
-- The chance (in 1000) of a tree on a square of grass: they line the hedgerows
-- between fields, gather in little groves, and are rare in the open
local function loneTrees(col, row)
  if coast.range(onLand, col, row) < 0.7 then return 0 end         -- (not on the beach)
  for i = 2, 5 do
    local n = overworld.letter(col + BESIDE[i][1], row + BESIDE[i][2])
    if n == "f" or n == "h" then return 230 end
    if n == "=" then return 30 end
  end
  return chunks.drift(col, row, 6, 23) > 0.66 and 420 or 25
end
local function makeSquare(col, row, season, world)
  local seen = seenAt(col, row)
  local edge = not seen and (seenAt(col - 1, row) or seenAt(col + 1, row) or seenAt(col, row - 1) or seenAt(col, row + 1))
  -- (the cloud drawn over it all hides the edge: src/fog.lua)
  -- deep fog (a square she hasn't seen and isn't next to) is simply not
  -- drawn: the fog colour shows through, which costs nothing
  if not seen and not edge then return false end
  local sq = {}
  local function add(depth, lift, fn, still)
    sq.things = sq.things or {}
    put(sq.things, depth, lift, fn, still)
  end
  local x, y = (col - 1) * T, (row - 1) * T
  local sx, sy = iso.point(x, y)
  local ch = overworld.letter(col, row)
  -- the edge of a wood: grass underneath and fewer trees (below), so
  -- the woods fade out raggedly instead of ending in a straight line
  local woodsEdge = ch == "t" and (overworld.letter(col - 1, row) ~= "t" or overworld.letter(col + 1, row) ~= "t"
    or overworld.letter(col, row - 1) ~= "t" or overworld.letter(col, row + 1) ~= "t")
  local pics = (woodsEdge and GROUND.g) or GROUND[ch] or GROUND.g
  local n = pics[hash(col, row) % #pics + 1]
  -- the square's four corners, each at its own height (see cornerLift)
  local a, b = cornerLift(col, row), cornerLift(col + 1, row)
  local c, d = cornerLift(col, row + 1), cornerLift(col + 1, row + 1)
  local lift = (a + b + c + d) / 4           -- things standing here sit at the middle
  -- water shimmers gently; land facing the light (top left) is a touch
  -- brighter, land facing away a touch darker, and high land a little brighter
  local wettest, driest = coast.range(onLand, col, row)
  local shore = wettest < 0.8                   -- (near enough to water to have an edge, or thin out to sand)
  if shore then
    sq.water = waterSquare(col, row, sx, sy, a, b, c, d)
    sq.parts = {}
    if driest > 0.3 then addShore(sq.parts, col, row) end
  end
  -- a road square: the land beside it shows through (the road itself
  -- is drawn as a smooth ribbon along its line, see addRoads), or
  -- the water under a bridge
  local under = ch
  if ch == "=" then under = roadUnder(col, row) end
  -- (fields lie on grass, with a rounded outline of their own: addFields)
  if inField[under] then under = "g" end
  if under == "~" or shore and (under == "b" or under == "k") then
    -- (all done above)
  elseif paintedOf[under] then
    -- painted ground; it fades out past its edges only where the
    -- ground beside it is different (cheaper inside a big field)
    local list = paintedOf[under]
    local function other(dc, dr)
      local n = overworld.letter(col + dc, row + dr)
      return paintedOf[inField[n] and "g" or n] ~= list
    end
    local fringe = other(-1, 0) or other(1, 0) or other(0, -1) or other(0, 1)
    sq.list, emitted = list, {}
    sq.verts = emitted
    addPainted(list, sx, sy, a, b, c, d, light(col, row), light(col + 1, row), light(col, row + 1),
      light(col + 1, row + 1), fringe or shore)
    if shore then
      -- it thins out to sand before the water (each point's place on the flat
      -- map is worked back from its place in the painting)
      for _, v in ipairs(sq.verts) do
        local px, py = v[3] * list.pw / 16, v[4] * list.ph / 8
        v[8] = v[8] * awayFromShore(coast.at(onLand, (px + py) / 2, (py - px) / 2))
      end
    end
  else
    local shade = 0.86 + lift / LEVEL * 0.03 + (((b + d) - (a + c)) * 0.16 + ((c + d) - (a + b)) * 0.10) / LEVEL
    sq.list, emitted = land, {}
    sq.verts = emitted
    addTile(n, sx, sy, a, b, c, d, shade)
  end
  if under ~= "~" then            -- (in the fog's edge too, or a field would end in steps there)
    sq.parts = sq.parts or {}
    addFields(sq.parts, col, row)
  end
  local cx, cy = x + T / 2, y + T / 2
  if edge then
    -- (nothing stands in the fog)
  elseif ch == "t" or (ch == "g" and hash(col, row) < loneTrees(col, row)) then
    -- trees, small because they're far away: two to a woods square, but
    -- only one (or none) at the woods' edge, so the edge looks ragged
    -- rather than square, and here and there one in the grass (loneTrees)
    local count = 2
    if ch == "g" then count = 1
    elseif woodsEdge then
      count = hash(col, row) % 3 == 0 and 0 or 1
    end
    for k = 0, count - 1 do
      local h = hash(col + k * 5, row)
      local fx, fy = (6 + (h % 12)) / T, (6 + ((h / 12) % 12)) / T
      local tx, ty = x + fx * T, y + fy * T
      -- the ground's height right under this tree, between the corners
      local tl = (a + (b - a) * fx) * (1 - fy) + (c + (d - c) * fx) * fy
      add(tx + ty, tl, function()
        local px, py = iso.point(tx, ty)
        love.graphics.setColor(1, 1, 1)
        -- Gemini's painted trees, small (the old pixel ones if missing)
        if not world.drawPaintedTree(nil, season, h + k, px, py, h + k, TREE_SCALE, true) then
          local img, q = world.treePicture(nil, season, h + k)
          stills.sprite(img, q, px, py, 0, 0.45, 0.45, 24, 70)
        end
      end, true)
    end
  elseif (ch == "H" or ch == "P" or ch == "O" or ch == "N" or ch == "I" or ch == "J")
      and overworld.letter(col - 1, row) ~= ch and overworld.letter(col, row - 1) ~= ch then
    -- a farm or wild area: one little stand-in picture on its first
    -- square (ChatGPT will draw the real ones)
    add(x + y + T, lift, function() drawPlaceIcon(ch, x, y) end)
    if ch == "N" then
      local gx, gy, draw = woodsGate(x, y)
      add(gx + gy, lift, draw)
    end
  elseif rockOn(ch, col, row) then
    -- a boulder on a rocky hill, or a crag up on the mountains
    local rock, h = rockOn(ch, col, row), hash(col, row)
    add(cx + cy, lift, function()
      local px, py = iso.point(x + 6 + h % 13, y + 6 + math.floor(h / 13) % 13)
      stills.sprite(stones.image, stones.quads[rock], px, py, 0, 1 / stones.scale, 1 / stones.scale, STONE_X * stones.scale, STONE_Y * stones.scale)
    end, true)
  elseif ch == "f" and cropOf[row * 4096 + col] then
    -- fields round a farm with a crop of its own: a few of its plants
    -- (one picture a square: each costs the handheld a drawing call)
    local crop = cropOf[row * 4096 + col]
    add(cx + cy, lift, function()
      local px, py = iso.point(cx, cy)
      love.graphics.setColor(1, 1, 1)
      sprites.drawPainted(crop[1], crop[2], 0, px, py + 5, false, crop[3] or 0.6)
    end, true)
  end
  return sq
end

-- The squares worked out so far, kept while they're near Thea (Hans,
-- 2026-12-22: 17 fps on the map). Every time the fog lifted or the view had
-- slid a little, all thousand squares in view were worked out again; now only
-- the ones just coming into view, or next to land just out of the fog, are.
local squares, squareCount, squaresSeason = {}, 0, nil
local KEEP = 4000                         -- when more than this many are kept, the far ones are let go
local function forgetFar(qc, qr, reach)
  for _, kept in ipairs({ squares, lifts, onLand.kept, inField.f.kept, inField.h.kept }) do
    for k in pairs(kept) do
      if math.abs(k % 4096 - qc) > reach or math.abs(math.floor(k / 4096) - qr) > reach then kept[k] = nil end
    end
  end
  squareCount = 0
  for _ in pairs(squares) do squareCount = squareCount + 1 end
end
-- The squares whose triangles are in the meshes now (k -> square), and how many
local shown, shownCount = {}, 0
local NONE = {}
local MOST_SHOWN = 2600                   -- more than this and the ones out of view are let go
local function hide(k)
  local sq = shown[k]
  if sq.first then unplace(sq.list, sq.first); sq.first = nil end
  if sq.water and sq.water.first then unplace(water, sq.water.first); sq.water.first = nil end
  for _, p in ipairs(sq.parts or NONE) do unplace(p.list, p.first) end
  shown[k], shownCount = nil, shownCount - 1
end
local function show(k, sq)
  if sq.list and #sq.verts > 0 then sq.first = place(sq.list, sq.verts) end
  if sq.water then sq.water.first = place(water, sq.water.verts) end
  for _, p in ipairs(sq.parts or NONE) do p.first = place(p.list, p.verts) end
  shown[k], shownCount = sq, shownCount + 1
end
-- Show this square at place k, instead of the one there now if that looks different
local function swapIn(k, sq)
  if shown[k] and shown[k] ~= sq then hide(k) end
  if sq and not shown[k] then show(k, sq) end
end
-- Drop the squares that look different now: all of them in a new season or
-- after loading a save, else those beside land that came out of the fog
local function freshenSquares(season)
  local lifted = chunks.lifted
  if lifted.all or season ~= squaresSeason then
    squares, squareCount, squaresSeason = {}, 0, season
    for k in pairs(shown) do hide(k) end
    if lifted.all then fog.reset() end
  else
    for i = 1, #lifted, 2 do
      fog.lift(lifted[i], lifted[i + 1], chunks.seenVersion)      -- (its cloud starts to clear)
      for row = lifted[i + 1] - 1, lifted[i + 1] + 1 do
        for col = lifted[i] - 1, lifted[i] + 1 do
          -- (the land beside it stays as it is: only deep fog next to it gets drawn now)
          local k = row * 4096 + col
          if squares[k] == false or row == lifted[i + 1] and col == lifted[i] then squares[k] = nil end
        end
      end
    end
  end
  chunks.lifted = {}
end
local function squareOnMap(col, row, season, world)
  local k = row * 4096 + col
  local sq = squares[k]
  if sq == nil then
    sq = makeSquare(col, row, season, world)
    squares[k] = sq
    squareCount = squareCount + 1
  end
  return sq
end

-- The map's ground and trees as last gathered up. It's done again only when
-- the view has slid more than MARGIN, the fog lifts or the season changes. In
-- between, each frame just draws the same triangles. Water still shimmers: a
-- few of its squares get new colours each frame (WATER_STEP), going round and
-- round, which is plenty for a slow ripple.
local built = { key = nil, camX = 0, camY = 0, statics = {}, waters = {}, waterNext = 1, batches = {} }
local MARGIN = 64          -- screen pixels of ground gathered beyond each edge of the view
local WATER_STEP = 60      -- water squares given new colours each frame

local MAKE_TIME = 0.004    -- seconds a frame for working out the next picture
-- Call fn(col, row) for each square in the view grown by MARGIN on every side
local function eachInView(camX, camY, view, viewW, qc, qr, reach, fn)
  local vx, vy, vw, vh = camX - MARGIN, camY - MARGIN, viewW + 2 * MARGIN, view + 2 * MARGIN
  for row = qr - reach, qr + reach do
    -- (a square is drawn (col - row) * 16 pixels across, so each row has
    -- only a short run of squares between the view's left and right edges)
    local from = math.max(qc - reach, row + math.ceil((vx - 16) / 16))
    local to = math.min(qc + reach, row + math.floor((vx + vw + 16) / 16))
    for col = from, to do
      -- where it's drawn: lifted by its height
      local sy = (col + row - 2) * 8 - cornerLift(col, row)
      if sy + 80 >= vy and sy - 60 <= vy + vh then fn(col, row) end
    end
  end
end

-- The cloud over what she hasn't seen (src/fog.lua), and the puffs drifting
-- along its edge. fresh = the view was put together again this frame.
local function drawCloud(reach, camX, camY, view, now, viewW, fresh)
  local qc, qr = squareOf(overworld.x, overworld.y)
  fog.follow(qc, qr, reach + 6, chunks.isSeen)
  fog.update(math.min(0.1, now - (built.drawnAt or now)), built.seen or 0)
  built.drawnAt = now
  fog.draw(now)
  drawMist(built.qc, built.qr, reach, camX, camY, view, now, viewW, fresh)
end

-- Work out everything that stands or lies in the view: the job's new squares
-- first, then the roads, then the lists of what to draw. It runs as a
-- coroutine (a function that can stop half-way and carry on next frame):
-- rest() stops it once this frame's time is used up.
local function assemble(job)
  local season, world, qc, qr, REACH = job.season, job.world, job.qc, job.qr, job.reach
  local statics, waters = job.statics, job.waters
  local function add(depth, lift, fn) put(statics, depth, lift, fn) end
  local function rest()
    if love.timer.getTime() > job.stopAt then coroutine.yield() end
  end
  seenMemo = {}
  land.texture = sheet
  freshenSquares(season)
  if squareCount > KEEP then forgetFar(qc, qr, REACH - 6) end
  -- 1. squares that are new, or look different now
  local new = {}
  eachInView(job.camX, job.camY, job.view, job.viewW, qc, qr, REACH, function(col, row)
    local k = row * 4096 + col
    local sq = squares[k]
    if sq == nil or shown[k] ~= (sq or nil) then new[#new + 1] = k end
  end)
  rest()
  for _, k in ipairs(new) do
    swapIn(k, squareOnMap(k % 4096, math.floor(k / 4096), season, world))
    rest()
  end
  -- 2. the roads
  addRoads(qc, qr, REACH)
  rest()
  -- 3. the water, and what stands on the land
  built.turn = (built.turn or 0) + 1       -- (marks the squares in view this time)
  local n = 0
  eachInView(job.camX, job.camY, job.view, job.viewW, qc, qr, REACH, function(col, row)
    local sq = shown[row * 4096 + col]
    if sq then
      sq.turn = built.turn
      if sq.water then waters[#waters + 1] = sq.water end
      if sq.things then
        for i = 1, #sq.things do statics[#statics + 1] = sq.things[i] end
      end
    end
    n = n + 1
    if n % 32 == 0 then rest() end
  end)
  -- the broken bridge: splintered planks at its end, and posts left in the water
  local bb = data.brokenBridge
  if math.abs(bb.at[1] - qc) < REACH and math.abs(bb.at[2] - qr) < REACH and chunks.isSeen(bb.at[1], bb.at[2]) then
    local bx, by = (bb.at[1] - 0.5) * T, (bb.at[2] - 0.5) * T
    add(bx + by, liftAt(bx, by), function()
      for i, long in ipairs({ 9, 3, 12, 6 }) do                -- planks of uneven length
        world.box(bx - 9 + i * 4, by + 8, bx - 6 + i * 4, by + 10 + long, 1.5, 0, "fence", "fence_dark", "bark")
      end
    end)
    for i, p in ipairs(bb.posts) do
      local px, py = (p[1] - 0.5) * T, (p[2] - 0.5) * T
      add(px + py, 0, function()
        world.box(px - 9, py - 1, px - 6, py + 2, 10 - i * 2, 0, "fence", "fence_dark", "bark")
        world.box(px + 6, py - 1, px + 9, py + 2, 5 + i, 0, "fence", "fence_dark", "bark")
        if i == 1 then world.box(px - 10, py - 1, px + 3, py + 2, 2, 7, "fence", "fence_dark", "bark") end   -- a beam still hanging on
      end)
    end
  end
  if shownCount > MOST_SHOWN then
    for k, sq in pairs(shown) do if sq.turn ~= built.turn then hide(k) end end
  end
  wipeGround()
  rest()
  fog.build(qc, qr, REACH, cornerLift, chunks.isSeen, job.camX - MARGIN, job.camY - MARGIN, job.viewW + 2 * MARGIN, job.view + 2 * MARGIN)       -- the cloud's cloth
  rest()
  job.farmTrees = farmTrees
  if math.abs(farmBlock.col - qc) < REACH and math.abs(farmBlock.row - qr) < REACH then
    for _, tree in ipairs(miniFarmTrees(season, world, chunks.height(farmBlock.col, farmBlock.row) * LEVEL)) do
      statics[#statics + 1] = tree
    end
  end
  table.sort(statics, byDepth)
  rest()
end

-- camX, camY = the top-left of the view (in screen pixels before zooming);
-- view = how wide the view is. world = src/world_draw.lua (for boxes and trees)
-- view = how tall the view is; viewW = how wide (a wide phone screen; else the same)
function overworld.draw(camX, camY, view, world, viewW)
  viewW = viewW or view
  if not sheet then loadQuads(); setupPainted(); setupRoads() end
  worldRef = world
  -- (as soon as she's on the map, while the screen is still fading in, not
  -- when the town first comes near: loading its paintings takes a moment)
  sprites.seasonLook(day.look())
  if townSeason ~= day.season().key or townRes ~= iso.res then paintTown(world) end
  if stones.res ~= iso.res or stones.season ~= day.season().key then
    paintStones()
    squaresSeason = nil                    -- (squares made with the old picture are made again)
  end
  love.graphics.clear(fog.colour())                 -- deep cloud over unexplored land
  local season = ({ spring = 1, summer = 2, autumn = 3, winter = 4 })[day.season().key]
  local standing = {}
  -- Only the squares near Thea can be on screen (about 27 each way at this
  -- zoom), so only those are looked at: the big map costs no more to draw
  -- than the small one did.
  local qc, qr = squareOf(overworld.x, overworld.y)
  -- (a few more from high up, where she looks out over the low land)
  local REACH = 34 + math.ceil((overworld.lift or 0) / 16)
  local now = love.timer.getTime()
  -- Worked out again only when the view nears the edge of what was worked
  -- out, the season changes, or new land comes out of the fog (at most a few
  -- times a second). It used to be every new square Thea stepped on, which
  -- made walking on the map slow (Hans, 2026-12-09: 31 fps in the browser).
  -- (Rebuilt too when the view grows or shrinks a lot: zooming in or out.)
  local fogChanged = built.seen ~= chunks.seenVersion and now - (built.at or 0) > 0.3
  local slid = math.max(math.abs(camX - built.camX), math.abs(camY - built.camY))
  -- The new picture is worked out a few milliseconds a frame (assemble, above)
  -- while the old one is still shown (built.coming = the work under way). If the
  -- view gets to the old one's edge first, the season changed or a save
  -- was loaded, it's all finished at once.
  local must = built.season ~= season or squaresSeason ~= season or chunks.lifted.all or slid > MARGIN - 8
    or math.abs(view - (built.view or view)) > MARGIN - 8 or viewW ~= (built.viewW or viewW)
  if built.coming and (squaresSeason ~= season or chunks.lifted.all) then built.coming = nil end
  if not built.coming and (must or fogChanged or slid > 24 or built.farmTrees ~= farmTrees) then
    built.coming = { season = season, seen = chunks.seenVersion, at = now, camX = camX, camY = camY, view = view, viewW = viewW,
                     qc = qc, qr = qr, reach = REACH, world = world, statics = {}, waters = {}, run = coroutine.create(assemble) }
  end
  local coming = built.coming
  local rebuild = false
  if coming then
    coming.stopAt = must and math.huge
      or love.timer.getTime() + MAKE_TIME * (0.7 + 2 * math.max(0, slid - 32) / 24)    -- (hurrying when the edge comes near, as when she runs)
    repeat
      local ok, err = coroutine.resume(coming.run, coming)
      if not ok then error(err, 0) end
      rebuild = coroutine.status(coming.run) == "dead"
    until rebuild or not must
  end
  overworld.busy = rebuild and "putting the map together" or coming and "making new map squares" or nil
  if rebuild then
    built.coming = nil
    for _, k in ipairs({ "season", "seen", "at", "camX", "camY", "view", "viewW", "qc", "qr", "statics", "waters", "farmTrees" }) do
      built[k] = coming[k]
    end
    stills.group(built.statics, built.batches)
  end   -- (rebuild)
  -- the water's shimmer: the next few squares of it
  if #built.waters > 0 then
    local from = built.waterNext <= #built.waters and built.waterNext or 1
    local to = math.min(#built.waters, from + WATER_STEP - 1)
    rippleWater(built.waters, now, from, to)
    built.waterNext = to + 1
  end
  drawGround()
  qc, qr = built.qc, built.qr      -- (the area worked out is centred where Thea was then)
  -- the little farm, when it's near enough to be seen
  if math.abs(farmBlock.col - qc) < REACH and math.abs(farmBlock.row - qr) < REACH then
    love.graphics.push()
    love.graphics.translate(0, -chunks.height(farmBlock.col, farmBlock.row) * LEVEL)
    drawMiniFarm(standing, season, world, chunks.height(farmBlock.col, farmBlock.row) * LEVEL)
    love.graphics.pop()
  end

  -- the little town, too
  if math.abs(townBlock.col - qc) < REACH and math.abs(townBlock.row - qr) < REACH then
    local lift = chunks.height(townBlock.col, townBlock.row) * LEVEL
    love.graphics.push()
    love.graphics.translate(0, -lift)
    drawMiniTown(standing, world, lift)
    love.graphics.pop()
  end

  -- and the farms and smaller towns she has found
  for placeId, list in pairs(placesSmall) do
    local at = data.places[placeId].block
    if math.abs(at.col - qc) < REACH and math.abs(at.row - qr) < REACH and seenAt(at.col, at.row) then
      drawSmall(standing, world, list, chunks.height(at.col, at.row) * LEVEL)
    end
  end

  -- (her pets stay behind on the map: Hans, 2026-12-24)
  -- Thea, small, walking across the county
  table.insert(standing, { depth = overworld.x + overworld.y, draw = function()
    local sx, sy = iso.point(overworld.x, overworld.y)
    sy = sy - (overworld.lift or 0)                 -- standing on the ground's height
    love.graphics.push()
    love.graphics.translate(math.floor(sx + 0.5), math.floor(sy + 0.5))
    love.graphics.scale(0.6)
    love.graphics.translate(-player.x, -player.y)
    player.draw()
    love.graphics.pop()
  end })
  -- Draw back to front. The trees and stones (built.statics) were put in
  -- order when they were worked out; the few things that change (Thea, the
  -- little farm and town) are sorted now and slotted in between them.
  table.sort(standing, byDepth)
  local statics, i = built.statics, 1
  local premul = false       -- (the little town's picture needs its own blend: switched only when it must)
  local function blendFor(on)
    if on == premul then return end
    premul = on
    if on then love.graphics.setBlendMode("alpha", "premultiplied") else love.graphics.setBlendMode("alpha") end
  end
  for _, s in ipairs(standing) do
    local to = i
    while statics[to] and statics[to].depth < s.depth do to = to + 1 end
    if to > i then blendFor(false); stills.draw(statics, i, to - 1); i = to end
    blendFor(s.premul or false)
    s.draw()
  end
  blendFor(false)
  if statics[i] then stills.draw(statics, i, #statics) end
  drawCloud(REACH, camX, camY, view, now, viewW, rebuild)
  -- evening and night: the same blue wash as on the farm
  local dark = day.darkness()
  if dark > 0 then
    love.graphics.setColor(palette.get("lake_dark", dark))
    love.graphics.rectangle("fill", camX, camY, viewW, view)
  end
end

return overworld
