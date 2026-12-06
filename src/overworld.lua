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

local overworld = {
  x = 0, y = 0,        -- where Thea is, in map pixels (at her feet)
  arrived = nil,       -- the place she just stepped onto (main.lua zooms in)
}

local T = 24
overworld.ZOOM = 0.75  -- drawn smaller: everything looks far away
local rows, cols = #data.layout, #data.layout[1]

-- The letter at a square anywhere on the big map (src/chunks.lua makes the
-- land outside the hand-made county as it's needed)
function overworld.letter(col, row) return chunks.letter(col, row) end
local function letterAt(x, y) return overworld.letter(math.floor(x / T) + 1, math.floor(y / T) + 1) end
local function walkable(x, y) return letterAt(x, y) ~= "~" end

-- The farm's block of squares on the map (the F letters), in map pixels
local farmBlock
do
  local c1, r1, c2, r2 = 99, 99, 0, 0
  for row = 1, rows do
    for col = 1, cols do
      if overworld.letter(col, row) == "F" then
        c1, r1 = math.min(c1, col), math.min(r1, row)
        c2, r2 = math.max(c2, col), math.max(r2, row)
      end
    end
  end
  local w, h = (c2 - c1 + 1) * T, (r2 - r1 + 1) * T
  -- the whole farm (60 x 48 tiles) shrunk to fit, centred in the block
  local scale = math.min(w / map.cols, h / map.farmRows)
  farmBlock = { x = (c1 - 1) * T + (w - scale * map.cols) / 2, y = (r1 - 1) * T + (h - scale * map.farmRows) / 2,
                s = scale }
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

-- Put Thea on the map, coming out of a place ("base.farm", "base.village")
function overworld.enter(placeId)
  local a = data.places[placeId].square
  overworld.x, overworld.y = (a.col - 0.5) * T, (a.row - 0.5) * T
  overworld.arrived = nil
  overworld.from = placeId
  lastCol = nil
  lookAround()
end

-- dx, dy = the stick or D-pad, like on the farm
function overworld.update(dt, dx, dy)
  local speed = data.speed * (letterAt(overworld.x, overworld.y) == "=" and data.roadSpeed or 1)
  local nx, ny = overworld.x + dx * speed * dt, overworld.y + dy * speed * dt
  if walkable(nx, overworld.y) then overworld.x = nx end
  if walkable(overworld.x, ny) then overworld.y = ny end
  lookAround()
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
end

-- ---------------------------------------------------------------- drawing
local sheet, quads
local GROUND = { g = { 22, 23 }, t = { 33, 34 }, f = { 26, 25 }, ["="] = { 0 }, b = { 9 },
                 F = { 22 }, V = { 61 }, ["~"] = { 96, 99 },
                 W = { 25, 26 }, G = { 11 }, H = { 33, 34 }, P = { 9 }, m = { 63, 22 } }
local function hash(c, r) return (c * 73856093 + r * 19349663) % 1000 end

local function loadQuads()
  sheet = sprites.isoTilesImage
  quads = {}
  for i = 0, 120 do
    quads[i] = love.graphics.newQuad((i % 11) * 32, math.floor(i / 11) * 32, 32, 32, sheet:getDimensions())
  end
end

-- The colour of one farm tile, seen from far above (the real farm right now)
local TREES = { M = true, P = true, Y = true, O = true }
local function farmColour(col, row)
  local ch = map.letter(col, row)
  if ch == "f" or ch == "R" or ch == "Q" or ch == "S" then return "fence_dark" end
  if ch == "d" then return "soil_light" end
  if ch == "w" then return "limestone" end
  local plot = farm.plotAt(col, row)
  if not plot then return "grass" end              -- the yard, under the house and trees
  if plot.height < 0 then return "lake" end
  if plot.crop then return farm.isReady(plot) and "carrot" or "leaf" end
  if plot.vineOf then return "leaf" end
  if plot.soil == "fallow" then return "grass_dark" end
  if plot.soil == "meadow" then return "lavender" end
  if plot.soil == "grass" then return "grass_light" end
  if plot.soil == "loose" then return "soil" end
  if plot.soil == "bed" then return "soil_dark" end
  return "soil_light"                               -- the old packed field
end

-- The farm on the map: a tiny copy of the real one, with its fields, crops,
-- pond, house and trees as they are today
local function drawMiniFarm(standing, season, world)
  local b = farmBlock
  iso.flat(function()
    -- one little square for every 2 x 2 tiles (the farm is 60 x 48 tiles:
    -- one per tile would be too many to draw every frame on the handheld)
    for row = 1, map.farmRows, 2 do
      for col = 1, map.cols, 2 do
        love.graphics.setColor(palette.get(farmColour(col, row)))
        love.graphics.rectangle("fill", b.x + (col - 1) * b.s, b.y + (row - 1) * b.s, b.s * 2, b.s * 2)
      end
    end
  end)
  local k = b.s / map.TILE                          -- how much smaller than the real farm
  -- the house
  local h = map.house
  table.insert(standing, { depth = b.x + (h.x + h.w / 2) * k + b.y + (h.y + h.h / 2) * k, draw = function()
    local px, py = iso.point(b.x, b.y)
    local o = world.HOUSE_ISO_ORIGIN
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(sprites.houseIsoImage, px - o[1] * k, py - o[2] * k, 0, k, k)
  end })
  -- the trees (felled ones are left out)
  for _, t in ipairs(map.trees) do
    if not farm.isStump(t.col, t.row) then
      local tx, ty = b.x + (t.col - 0.5) * b.s, b.y + (t.row - 0.5) * b.s
      table.insert(standing, { depth = tx + ty, draw = function()
        local img, q = world.treePicture(t.letter, season)
        local px, py = iso.point(tx, ty)
        love.graphics.setColor(1, 1, 1)
        love.graphics.draw(img, q, px, py, 0, k * 1.6, k * 1.6, 24, 70)
      end })
    end
  end
end

-- Stand-in pictures for the neighbours' farms and the wild areas, made of
-- boxes like the village. x, y = the top corner of the place's first square
-- (each place is a block of squares on the map; the picture spans it).
local worldRef
local function drawPlaceIcon(ch, x, y)
  local box = worldRef.box
  if ch == "W" then
    -- Willowbend: a cream farmhouse and a red barn among green rows
    box(x + 6, y + 6, x + 18, y + 16, 8, 0, "cream", "sand_light", "driftwood")
    box(x + 5, y + 5, x + 19, y + 17, 3, 8, "leaf_dark", "leaf_dark", "grass_dark")
    box(x + 26, y + 8, x + 38, y + 20, 9, 0, "barn_red", "barn_red", "barn_dark")
    box(x + 25, y + 7, x + 39, y + 21, 3, 9, "fence_dark", "fence_dark", "bark")
  elseif ch == "G" then
    -- Greystone: a big grey machine shed and two grain bins
    box(x + 4, y + 8, x + 30, y + 22, 9, 0, "fur_grey", "fur_grey", "fur_dark")
    box(x + 3, y + 7, x + 31, y + 23, 2, 9, "fur_dark", "fur_dark", "ink")
    box(x + 34, y + 4, x + 40, y + 10, 16, 0, "limestone", "limestone", "fur_grey")
    box(x + 34, y + 13, x + 40, y + 19, 16, 0, "limestone", "limestone", "fur_grey")
  elseif ch == "H" then
    -- Heron Marsh: a still pool ringed with reeds
    iso.flat(function()
      love.graphics.setColor(palette.get("lake"))
      love.graphics.ellipse("fill", x + 24, y + 24, 16, 14)
    end)
    for i, p in ipairs({ { 8, 14 }, { 12, 34 }, { 38, 12 }, { 36, 36 }, { 24, 6 } }) do
      box(x + p[1], y + p[2], x + p[1] + 2, y + p[2] + 2, 7 + i % 3, 0, "wheat", "wheat_dark", "leaf_dark")
    end
  elseif ch == "P" then
    -- Sandbar Point: two driftwood logs on the beach
    box(x + 6, y + 6, x + 22, y + 10, 3, 0, "driftwood", "limestone", "driftwood")
    box(x + 28, y + 12, x + 42, y + 15, 3, 0, "driftwood", "limestone", "driftwood")
  end
end

-- camX, camY = the top-left of the view (in screen pixels before zooming);
-- view = how wide the view is. world = src/world_draw.lua (for boxes and trees)
function overworld.draw(camX, camY, view, world)
  if not sheet then loadQuads() end
  worldRef = world
  love.graphics.clear(palette.get("ink"))           -- the fog over unexplored land
  local season = ({ spring = 1, summer = 2, autumn = 3, winter = 4 })[day.season().key]
  local standing = {}
  local fogs = {}          -- squares at the edge of the fog: drawn after the ground
  -- Only the squares near Thea can be on screen (about 27 each way at this
  -- zoom), so only those are looked at: the big map costs no more to draw
  -- than the small one did.
  local qc, qr = squareOf(overworld.x, overworld.y)
  local REACH = 28
  for row = qr - REACH, qr + REACH do
    for col = qc - REACH, qc + REACH do
      local x, y = (col - 1) * T, (row - 1) * T
      local sx, sy = iso.point(x, y)
      local onScreen = sx + 16 >= camX and sx - 16 <= camX + view and sy + 32 >= camY and sy - 60 <= camY + view
      local seen = onScreen and chunks.isSeen(col, row)
      local edge = onScreen and not seen and (chunks.isSeen(col - 1, row) or chunks.isSeen(col + 1, row)
        or chunks.isSeen(col, row - 1) or chunks.isSeen(col, row + 1))
      -- deep fog (a square she hasn't seen and isn't next to) is simply not
      -- drawn: the dark background shows through, which costs nothing
      if onScreen and (seen or edge) then
        local ch = overworld.letter(col, row)
        if edge then table.insert(fogs, { sx, sy }) end
        local pics = GROUND[ch] or GROUND.g
        local n = pics[hash(col, row) % #pics + 1]
        -- water shimmers gently
        local shade = ch == "~" and (0.92 + 0.06 * math.sin(love.timer.getTime() + col * 0.7 + row)) or 1
        love.graphics.setColor(shade, shade, shade)
        love.graphics.draw(sheet, quads[n], sx - 16, sy - 8)
        local cx, cy = x + T / 2, y + T / 2
        if edge then
          -- (nothing stands in the fog)
        elseif ch == "t" then
          -- a clump of trees, small because they're far away
          for k = 0, 1 do
            local h = hash(col + k * 5, row)
            local tx, ty = x + 6 + (h % 12), y + 6 + ((h / 12) % 12)
            table.insert(standing, { depth = tx + ty, draw = function()
              local img, q = world.treePicture(nil, season, h + k)
              local px, py = iso.point(tx, ty)
              love.graphics.setColor(1, 1, 1)
              love.graphics.draw(img, q, px, py, 0, 0.45, 0.45, 24, 70)
            end })
          end
        elseif (ch == "W" or ch == "G" or ch == "H" or ch == "P")
            and overworld.letter(col - 1, row) ~= ch and overworld.letter(col, row - 1) ~= ch then
          -- a farm or wild area: one little stand-in picture on its first
          -- square (ChatGPT will draw the real ones)
          table.insert(standing, { depth = x + y + T, draw = function() drawPlaceIcon(ch, x, y) end })
        elseif ch == "m" then
          -- a rocky hill: a couple of grey boulders
          local h = hash(col, row)
          table.insert(standing, { depth = cx + cy, draw = function()
            world.box(x + 4 + h % 6, y + 5, x + 13 + h % 6, y + 14, 6, 0, "limestone", "fur_grey", "fur_dark")
            world.box(x + 13, y + 12 + h % 5, x + 19, y + 18 + h % 5, 4, 0, "limestone", "fur_grey", "fur_dark")
          end })
        elseif ch == "V" then
          -- three little roofs huddled together
          table.insert(standing, { depth = cx + cy, draw = function()
            world.box(x + 2, y + 3, x + 10, y + 11, 6, 0, "barn_red", "limestone", "driftwood")
            world.box(x + 13, y + 2, x + 22, y + 9, 7, 0, "lake_dark", "cream", "limestone")
            world.box(x + 6, y + 14, x + 14, y + 22, 5, 0, "fence_dark", "sand_light", "limestone")
          end })
        end
      end
    end
  end
  -- the thin edge of the fog: see-through, so the land beyond shows faintly
  love.graphics.setColor(palette.get("ink", 0.6))
  for _, f in ipairs(fogs) do
    local sx, sy = f[1], f[2]
    love.graphics.polygon("fill", sx, sy, sx + 16, sy + 8, sx, sy + 16, sx - 16, sy + 8)
  end
  drawMiniFarm(standing, season, world)

  -- Thea, small, walking across the county
  table.insert(standing, { depth = overworld.x + overworld.y, draw = function()
    local sx, sy = iso.point(overworld.x, overworld.y)
    love.graphics.push()
    love.graphics.translate(math.floor(sx + 0.5), math.floor(sy + 0.5))
    love.graphics.scale(0.6)
    love.graphics.translate(-player.x, -player.y)
    player.draw()
    love.graphics.pop()
  end })
  table.sort(standing, function(a, b) return a.depth < b.depth end)
  for _, s in ipairs(standing) do s.draw() end
  -- evening and night: the same blue wash as on the farm
  local dark = day.darkness()
  if dark > 0 then
    love.graphics.setColor(palette.get("lake_dark", dark))
    love.graphics.rectangle("fill", camX, camY, view, view)
  end
end

return overworld
