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
  overworld.trail = {}
  overworld.arrived = nil
  overworld.from = placeId
  lastCol = nil
  lookAround()
end

-- dx, dy = the stick or D-pad, like on the farm
function overworld.update(dt, dx, dy)
  -- The county uses different coordinates. Keep a short trail on dry land
  -- so the follower can round bends without cutting across the water.
  local trail = overworld.trail
  if trail and (not trail[1] or math.abs(trail[1].x-overworld.x)+math.abs(trail[1].y-overworld.y) >= 4) then
    table.insert(trail,1,{x=overworld.x,y=overworld.y})
    trail[6] = nil
  end
  local speed = data.speed * (letterAt(overworld.x, overworld.y) == "=" and data.roadSpeed or 1)
  local nx, ny = overworld.x + dx * speed * dt, overworld.y + dy * speed * dt
  if walkable(nx, overworld.y) then overworld.x = nx end
  if walkable(overworld.x, ny) then overworld.y = ny end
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
local function hash(c, r) return (c * 73856093 + r * 19349663) % 1000 end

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
  if ch == "f" or ch == "R" or ch == "Q" or ch == "S" then return "grass_dark" end   -- fences: too thin to see
  if ch == "d" then return "soil_light" end
  if ch == "w" then return "limestone" end
  local plot = farm.plotAt(col, row)
  if not plot then return "grass" end              -- the yard, under the house and trees
  if plot.height < 0 then return "lake" end
  if plot.crop then return farm.isReady(plot) and "carrot" or "leaf" end
  if plot.vineOf then return "leaf" end
  if plot.soil == "fallow" then return "grass_dark" end
  if plot.soil == "meadow" then return "grass" end   -- (wildflowers are too small to see from up here)
  if plot.soil == "grass" then return "grass_light" end
  if plot.soil == "loose" then return "soil" end
  if plot.soil == "bed" then return "soil_dark" end
  return "soil_light"                               -- the old packed field
end

-- A little picture of a place seen from far above: one pixel for each of
-- its tiles, in that tile's colour (with a touch of variation, like brush
-- strokes), drawn with smooth filtering so neighbouring tiles blend softly
-- into each other instead of showing as blocky squares (Hans, 2026-12-09:
-- "it's pixelly right now"). One small image, one draw call.
-- colourAt(col, row) gives a palette name for the tile at (col, row).
local function patchImage(cols, rows, colourAt)
  local data = love.image.newImageData(cols, rows)
  for row = 1, rows do
    for col = 1, cols do
      local r, g, b = palette.get(colourAt(col, row))
      local v = 0.94 + (hash(col, row) % 13) / 100          -- 0.94 to 1.06
      data:setPixel(col - 1, row - 1, math.min(1, r * v), math.min(1, g * v), math.min(1, b * v), 1)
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
                      ["~"] = "lake", ["="] = "fence", b = "sand_light", L = "sand_light", ["*"] = "grass_dark", v = "leaf" }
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
    return TOWN_GROUND[map.letter(col, b.first + row - 1)] or "grass"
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
local MIST_RATE = 1 / 15     -- the puffs are moved 15 times a second (they drift slowly)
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
  local tint = { palette.get("fur_grey") }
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
        local strength = 0                                  -- 1 over the fog, 0.5 just inside its edge
        if not seenAt(fc, fr) then strength = 1
        elseif not (seenAt(fc + 2, fr) and seenAt(fc - 2, fr) and seenAt(fc, fr + 2)
                    and seenAt(fc, fr - 2)) then strength = 0.5 end
        if strength > 0 then
          local a = math.sin(phase * math.pi) * 0.38 * strength   -- fades in and out
          local size = 1.8 + (h % 7) / 8
          mistBatch:setColor(tint[1], tint[2], tint[3], a)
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
-- (fa..fd: how clear of fog each corner is, 0 to 1, so the water fades into the fog)
-- Returns { verts = its six triangle corners, at = which map corner each one is }
local LAKE, LAKE_LIGHT = { palette.get("lake") }, { palette.get("lake_light") }
local function waterSquare(col, row, sx, sy, a, b, c, d, fa, fb, fc, fd)
  emitted = {}
  local r, g, bl = LAKE[1], LAKE[2], LAKE[3]
  local k = row * 4096 + col
  local top, right, bottom, left = k, k + 1, k + 4097, k + 4096
  emit(sx, sy - a, 0, 0, r, g, bl, fa); emit(sx + 16, sy + 8 - b, 0, 0, r, g, bl, fb)
  emit(sx, sy + 16 - d, 0, 0, r, g, bl, fd)
  emit(sx, sy - a, 0, 0, r, g, bl, fa); emit(sx, sy + 16 - d, 0, 0, r, g, bl, fd)
  emit(sx - 16, sy + 8 - c, 0, 0, r, g, bl, fc)
  return { verts = emitted, at = { top, right, bottom, top, bottom, left } }
end
-- Work out the water's colours for this moment. Four squares share each map
-- corner, so each corner's shade is worked out once and used by all of them.
local shades = {}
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
        k = math.max(0, math.min(1, k * 0.6))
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
local shoreCut, addHalf, roadUnder, roadList, addRoads       -- (below)
local WIDE = 2.2      -- the map's edges fade out further: its squares stand for far more land
local function setupPainted()
  for _, def in ipairs(data.paintedGround or {}) do
    local pic = sprites.groundWorldByFile and sprites.groundWorldByFile[def.file]
    if pic then
      local tint = def.tint or { 1, 1, 1 }
      local k = def.scale or 1
      local list = { texture = pic.image, pw = 32 * pic.tiles * k, ph = 16 * pic.tiles * k,
                     wide = def.wide or WIDE, tr = tint[1], tg = tint[2], tb = tint[3] }
      table.insert(painted, list)
      for ch in def.letters:gmatch(".") do paintedOf[ch] = list end
    end
  end
end
local UP, LIGHTS, ALPHAS = { 0, 0, 0, 0 }, { 1, 1, 1, 1 }, { 1, 1, 1, 1 }
-- one square of painted land: a, b, c, d = the lift of its top, right, left
-- and bottom corners; la..ld = the light at those corners; fringe = fade out
-- past the edges (only where a neighbour is a different ground)
-- fa..fd = how clear of fog each corner is (0 = the land fades away into the fog)
local function addPainted(list, sx, sy, a, b, c, d, la, lb, lc, ld, fringe, fa, fb, fc, fd)
  UP[1], UP[2], UP[3], UP[4] = a, b, d, c
  LIGHTS[1], LIGHTS[2], LIGHTS[3], LIGHTS[4] = la, lb, ld, lc
  ALPHAS[1], ALPHAS[2], ALPHAS[3], ALPHAS[4] = fa, fb, fd, fc
  softGround.tile(emit, sx, sy, UP, LIGHTS, list.tr, list.tg, list.tb, list.pw, list.ph, fringe, nil, ALPHAS, list.wide)
end

-- Shore corners. A square's diamond has four points: 1 top, 2 right,
-- 3 bottom, 4 left. Its sides face: top-right = north (the row above),
-- right-bottom = east, bottom-left = south, left-top = west.
-- For a land square with water on exactly two sides that meet at one point,
-- returns that point (it's cut off, so the shore runs straight past it).
local function isWater(col, row) return overworld.letter(col, row) == "~" end
shoreCut = function(col, row, ch)
  if ch == "~" or ch == "=" then return nil end      -- (bridges and roads keep their shape)
  local n, e, sth, w = isWater(col, row - 1), isWater(col + 1, row), isWater(col, row + 1), isWater(col - 1, row)
  if n and w and not sth and not e then return 1 end
  if n and e and not sth and not w then return 2 end
  if e and sth and not n and not w then return 3 end
  if sth and w and not n and not e then return 4 end
  return nil
end
-- What shows under a road square: the land beside it (the first neighbour
-- that isn't road), or "~" under a bridge (water on two sides or more)
roadUnder = function(col, row)
  if chunks.overWater(col, row) then return "~" end
  local wet, land = 0, nil
  for _, d in ipairs({ { 0, -1 }, { 1, 0 }, { 0, 1 }, { -1, 0 } }) do
    local ch = overworld.letter(col + d[1], row + d[2])
    if ch == "~" then wet = wet + 1
    elseif ch ~= "=" and not land and paintedOf[ch] then land = ch end
  end
  if wet >= 2 then return "~" end
  return land or "g"
end
-- Half a square of painted land: the triangle of the three points other than
-- "drop" (1 top, 2 right, 3 bottom, 4 left). a, b, c, d = the lifts of the
-- top, right, left and bottom points; la..ld their light, the same way.
local HX, HY = { 0, 16, 0, -16 }, { 0, 8, 16, 8 }
addHalf = function(list, drop, sx, sy, a, b, c, d, la, lb, lc, ld)
  local lifts, lights = { a, b, d, c }, { la, lb, ld, lc }
  for i = 1, 4 do
    if i ~= drop then
      local px, py = sx + HX[i], sy + HY[i]
      local l = lights[i]
      emit(px, py - lifts[i], px / list.pw, py / list.ph, list.tr * l, list.tg * l, list.tb * l, 1)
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
local function setupStretches()
  stretches = {}
  local STEP = T / 3                                  -- map pixels between points along the road
  for _, road in ipairs(data.roads) do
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
local function drawGround()
  drawBlocks(water)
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

-- How clear of fog a corner is: the share of the four squares meeting
-- there that Thea has seen. The land fades smoothly into the fog (the
-- dark background) by it, instead of stopping at a row of diamond edges.
local function clear(col, row)
  local n = 0
  if seenAt(col - 1, row - 1) then n = n + 1 end
  if seenAt(col, row - 1) then n = n + 1 end
  if seenAt(col - 1, row) then n = n + 1 end
  if seenAt(col, row) then n = n + 1 end
  return n / 4
end
-- the light at a corner, from the slope around it: land facing the light
-- (top left) a touch brighter, facing away a touch darker, high land a
-- little brighter. Worked out per corner, so the shading flows smoothly
-- over the hills instead of in one flat facet per square.
local function light(col, row)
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
-- (the picture of the hills' stones: paintStones, below)
local stones = {}
local STONE_W, STONE_H, STONE_X, STONE_Y = 24, 18, 9, 11      -- each one's box, and where its spot is in it
-- One or two round grey boulders, six different ones, painted once side by side
-- in a small picture (they were five shapes each, every frame, on every hill)
local function paintStones()
  local k = math.max(1, iso.res) * overworld.ZOOM
  local w, h = math.ceil(STONE_W * k), math.ceil(STONE_H * k)
  local canvas = love.graphics.newCanvas(w * 6, h)
  love.graphics.push("all")
  love.graphics.setCanvas(canvas)
  love.graphics.setShader()
  love.graphics.setBlendMode("alpha")
  love.graphics.clear(0, 0, 0, 0)
  stones.quads, stones.scale, stones.res = {}, k, iso.res
  for v = 0, 5 do
    stones.quads[v] = love.graphics.newQuad(v * w, 0, w, h, w * 6, h)
    love.graphics.origin()
    love.graphics.translate(v * w, 0)
    love.graphics.scale(k)
    local px, py, r = STONE_X, STONE_Y, 3 + v % 3
    love.graphics.setColor(palette.get("fur_dark", 0.5))
    love.graphics.ellipse("fill", px, py + 1, r + 1, (r + 1) * 0.5)          -- shadow
    love.graphics.setColor(palette.get("fur_grey"))
    love.graphics.ellipse("fill", px, py - r * 0.6, r, r * 0.75)               -- the stone
    love.graphics.setColor(palette.get("limestone"))
    love.graphics.ellipse("fill", px - r * 0.3, py - r * 0.9, r * 0.5, r * 0.35) -- its sunny top
    if v % 2 == 0 then
      local qx, qy = px + 6, py + 3
      love.graphics.setColor(palette.get("fur_grey"))
      love.graphics.ellipse("fill", qx, qy - 1.5, 2.5, 2)
      love.graphics.setColor(palette.get("limestone"))
      love.graphics.ellipse("fill", qx - 0.8, qy - 2.4, 1.2, 0.8)
    end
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
local cropOf = {}
for _, p in pairs(data.places) do
  if p.crop then
    for row = p.block.row - 4, p.block.row + p.block.h + 3 do
      for col = p.block.col - 4, p.block.col + p.block.w + 3 do cropOf[row * 4096 + col] = p.crop end
    end
  end
end
local function makeSquare(col, row, season, world)
  local seen = seenAt(col, row)
  local edge = not seen and (seenAt(col - 1, row) or seenAt(col + 1, row) or seenAt(col, row - 1) or seenAt(col, row + 1))
  -- deep fog (a square she hasn't seen and isn't next to) is simply not
  -- drawn: the dark background shows through, which costs nothing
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
  if ch == "~" then
    sq.water = waterSquare(col, row, sx, sy, a, b, c, d,
      clear(col, row), clear(col + 1, row), clear(col, row + 1), clear(col + 1, row + 1))
  end
  -- Smooth shores (Hans, 2026-12-09: "shorelines are jagged"): where
  -- the shore turns a corner, the square is cut in half along its
  -- diagonal, so the coast runs in a straight slant instead of a
  -- staircase of diamond points (see shoreCut)
  local cut = nil
  if not edge then cut = shoreCut(col, row, ch) end
  -- a road square: the land beside it shows through (the road itself
  -- is drawn as a smooth ribbon along its line, see addRoads), or
  -- the water under a bridge
  local under = ch
  if ch == "=" then under = roadUnder(col, row) end
  if cut then
    -- a land square with water on two sides: water underneath, and
    -- only the land half away from the water
    sq.water = waterSquare(col, row, sx, sy, a, b, c, d,
      clear(col, row), clear(col + 1, row), clear(col, row + 1), clear(col + 1, row + 1))
    if paintedOf[ch] then
      sq.list, emitted = paintedOf[ch], {}
      sq.verts = emitted
      addHalf(paintedOf[ch], cut, sx, sy, a, b, c, d,
        light(col, row), light(col + 1, row), light(col, row + 1), light(col + 1, row + 1))
    end
  elseif under == "~" and ch == "=" then
    sq.water = waterSquare(col, row, sx, sy, a, b, c, d,
      clear(col, row), clear(col + 1, row), clear(col, row + 1), clear(col + 1, row + 1))
  end
  if ch == "~" or cut or under == "~" then
    -- (done above)
  elseif paintedOf[under] then
    -- painted ground; it fades out past its edges only where the
    -- ground beside it is different (cheaper inside a big field)
    local list = paintedOf[under]
    local fringe = paintedOf[overworld.letter(col - 1, row)] ~= list or paintedOf[overworld.letter(col + 1, row)] ~= list
      or paintedOf[overworld.letter(col, row - 1)] ~= list or paintedOf[overworld.letter(col, row + 1)] ~= list
    sq.list, emitted = list, {}
    sq.verts = emitted
    addPainted(list, sx, sy, a, b, c, d, light(col, row), light(col + 1, row), light(col, row + 1),
      light(col + 1, row + 1), fringe or edge,
      clear(col, row), clear(col + 1, row), clear(col, row + 1), clear(col + 1, row + 1))
  else
    local shade = 0.86 + lift / LEVEL * 0.03 + (((b + d) - (a + c)) * 0.16 + ((c + d) - (a + b)) * 0.10) / LEVEL
    sq.list, emitted = land, {}
    sq.verts = emitted
    addTile(n, sx, sy, a, b, c, d, shade)
  end
  local cx, cy = x + T / 2, y + T / 2
  if edge then
    -- (nothing stands in the fog)
  elseif ch == "t" or (ch == "g" and hash(col, row) % 10 == 0) then
    -- trees, small because they're far away: two to a woods square, but
    -- only one (or none) at the woods' edge, so the edge looks ragged
    -- rather than square, and here and there a lone tree in the grass (1 in 10)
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
  elseif ch == "m" and hash(col, row) % 5 < 3 then
    -- a rocky hill: one or two round grey boulders, scattered
    local h = hash(col, row)
    add(cx + cy, lift, function()
      local px, py = iso.point(x + 6 + h % 10, y + 6 + (h / 10) % 10)
      stills.sprite(stones.image, stones.quads[h % 6], px, py, 0, 1 / stones.scale, 1 / stones.scale, STONE_X * stones.scale, STONE_Y * stones.scale)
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
  for _, kept in ipairs({ squares, lifts }) do
    for k in pairs(kept) do
      if math.abs(k % 4096 - qc) > reach or math.abs(math.floor(k / 4096) - qr) > reach then kept[k] = nil end
    end
  end
  squareCount = 0
  for _ in pairs(squares) do squareCount = squareCount + 1 end
end
-- The squares whose triangles are in the meshes now (k -> square), and how many
local shown, shownCount = {}, 0
local MOST_SHOWN = 2600                   -- more than this and the ones out of view are let go
local function hide(k)
  local sq = shown[k]
  if sq.first then unplace(sq.list, sq.first); sq.first = nil end
  if sq.water and sq.water.first then unplace(water, sq.water.first); sq.water.first = nil end
  shown[k], shownCount = nil, shownCount - 1
end
local function show(k, sq)
  if sq.list and #sq.verts > 0 then sq.first = place(sq.list, sq.verts) end
  if sq.water then sq.water.first = place(water, sq.water.verts) end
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
  else
    for i = 1, #lifted, 2 do
      for row = lifted[i + 1] - 1, lifted[i + 1] + 1 do
        for col = lifted[i] - 1, lifted[i] + 1 do squares[row * 4096 + col] = nil end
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
  wipe(water)
  wipe(land)
  for _, list in ipairs(painted) do wipe(list) end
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
  if townSeason ~= day.season().key or townRes ~= iso.res then paintTown(world) end
  if stones.res ~= iso.res then
    paintStones()
    squaresSeason = nil                    -- (squares made with the old picture are made again)
  end
  love.graphics.clear(palette.get("ink"))           -- the fog over unexplored land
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
    coming.stopAt = must and math.huge or love.timer.getTime() + MAKE_TIME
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
  -- (The fog's edge used to be see-through diamonds over the edge squares;
  -- now the land itself fades into the fog corner by corner (clear()
  -- above) and the mist puffs drift over it.)
  qc, qr = built.qc, built.qr      -- (the area worked out is centred where Thea was then)
  drawMist(qc, qr, REACH, camX, camY, view, now, viewW, rebuild)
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

  local pets = require("src.critters")
  local companion = pets.follower()
  local trail = overworld.trail
  if companion and trail and trail[1] then
    local p = trail[#trail]
    local pose = { x=0, y=0, id=companion.id, def=companion.def, tame=true,
      look=companion.look, shiny=companion.shiny, bond=companion.bond, state="follow", moving=player.animTime > 0,
      dirX=overworld.x-p.x, dirY=overworld.y-p.y }
    table.insert(standing, {depth=p.x+p.y, draw=function()
      local sx,sy = iso.point(p.x,p.y)
      love.graphics.push()
      love.graphics.translate(sx,sy-liftAt(p.x,p.y))
      love.graphics.scale(0.6)
      pets.drawOne(pose)
      love.graphics.pop()
    end})
  end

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
  -- evening and night: the same blue wash as on the farm
  local dark = day.darkness()
  if dark > 0 then
    love.graphics.setColor(palette.get("lake_dark", dark))
    love.graphics.rectangle("fill", camX, camY, viewW, view)
  end
end

return overworld
