-- src/world_draw.lua: draws the farm and the house in the isometric view.
--
-- Nothing in here changes the game; it only draws it. The rules still work
-- on a flat grid in "world" pixels (see src/iso.lua). Drawing happens in
-- three layers:
--   1. the ground: one isometric tile per grid square, back to front
--   2. flat things on the ground (wet patches, mulch, the cursor)
--   3. things that stand up (Thea, animals, trees, crops...), sorted so the
--      ones in front are drawn last

local iso = require("src.iso")
local map = require("src.map")
local farm = require("src.farm")
local player = require("src.player")
local raccoon = require("src.raccoon")
local critters = require("src.critters")
local catching = require("src.catching")
local villagers = require("src.villagers")
local pickups = require("src.pickups")
local effects = require("src.effects")
local insects = require("src.insects")
local weather = require("src.weather")
local paintedData = require("data.painted")   -- painted-art switches
local perf = require("data.perf")             -- handheld speed tests (Select)
local day = require("src.day")
local plants = require("src.plants")
local sprites = require("src.sprites")
local softGround = require("src.soft_ground")
local stills = require("src.stills")           -- draws the things that stay put in groups
local palette = require("data.palette")

local world = {}
world.furniture = require("src.furniture")     -- the painted furniture and outdoor things
world.caves = require("src.cave")               -- the sea cave: rock, dark and light
world.houseRooms = require("src.house_rooms")   -- the farmhouse's painted rooms (this file is at Lua's limit of 200 locals)
local T = map.TILE
local LEVEL = 6          -- screen pixels per level of raised ground
local lakeAt             -- is this tile open lake beyond a shore place? (set further down)
local drawRuin           -- a burnt-down building's foundation (written further down)
local drawBrokenShed     -- the garden shed before Thea clears it (further down)
local drawBaked          -- draw something once into a picture, then reuse it (further down)
local bakeArea           -- the same, for a world rectangle (further down)
local forgetOldRooms     -- lets go of rooms Thea has left (further down)
local LIFT_DATA = require("data.liftoff")   -- (the storey height, for the stairs)
local indoorName         -- the room Thea is in indoors: "house", "barn" or "greenhouse" (set by world.draw)

-- Smooth ground: the rules give each tile one height, but we draw the
-- ground through its corners. Each corner sits at the average height of
-- the four tiles that meet there, so a raised tile becomes a gentle slope,
-- wedge or ridge instead of a block. (Ponds count as level ground here;
-- the water is drawn a little lower on its own.)
-- Neighbouring tiles and standing objects share corners. Keep their heights
-- between frames for just the current place, until the farm changes.
local cornerCache = {}
local here       -- the outdoor place being drawn (set further down, and by world.draw)
local max, heightAt = math.max, nil
local function cornerHeight(col, row)      -- the top-left corner of this tile
  local key = row * 4096 + col
  local h = cornerCache[key]
  if h then return h end
  heightAt = heightAt or map.heightAt
  h = (max(0, heightAt(col - 1, row - 1)) + max(0, heightAt(col, row - 1))
     + max(0, heightAt(col - 1, row)) + max(0, heightAt(col, row))) / 4
  -- a wild place can draw its hills taller (data/places.lua "lift"); the
  -- walking rules still count plain levels
  h = h * (here.lift or 1)
  cornerCache[key] = h
  return h
end

-- How high the ground is at any world point, blended between the corners
local function groundLift(x, y)
  local col, row = map.tileOf(x, y)
  local fx, fy = x / T - (col - 1), y / T - (row - 1)          -- 0 to 1 across the tile
  local a, b = cornerHeight(col, row), cornerHeight(col + 1, row)
  local c, d = cornerHeight(col, row + 1), cornerHeight(col + 1, row + 1)
  local top = a + (b - a) * fx
  local bottom = c + (d - c) * fx
  return (top + (bottom - top) * fy) * LEVEL
end

-- Raised ground lifts whatever stands on it (measured at the tile's middle)
local function liftOf(col, row)
  return groundLift((col - 0.5) * T, (row - 0.5) * T)
end
iso.liftAt = groundLift
-- How much further below the view to look in a place with tall hills (its
-- "maxHeight"): ground lifted that high still reaches up into the picture.
local function tallReach()
  return here and here.maxHeight and max(0, here.maxHeight * (here.lift or 1) * LEVEL - 60) or 0
end

-- ------------------------------------------------------------ ground tiles
-- scrabling's sheet: 32x32 tiles, 11 to a row, numbered from 0. Each is a
-- diamond 32 wide and 16 tall on top, with 8 pixels of earth showing below.
local isoSheet, isoQuads
local ISO_TILE = {
  grass_1 = 22, grass_2 = 23, grass_flower = 24,  -- short yard grass
  mowed = 27,                                     -- cut grass, with stripes
  fallow = 33, fallow_2 = 34, fallow_3 = 38, fallow_4 = 39,  -- tall, wild grass (4 parts of one
                                                  -- picture: farm.fallowName)
  meadow = 30, meadow_2 = 31,                     -- left even longer: a weedy meadow
  path = 0,                                       -- dry dirt
  soil_hard = 11,                                 -- packed old field
  soil_loose = 17,                                -- loosened, dark soil
  plot = 25, plot_wet = 25,                       -- raked bed (darker when wet)
  cobble = 61, slab = 63, lawn = 22,              -- the village
  field_bare = 18,                                -- a neighbour's dried-out, empty field
  forest = 35, forest_2 = 29,                     -- the North Woods' shady floor
  house_boards = 102, house_lino = 103,           -- the farmhouse (only in data/painted.lua groundWorld)
  limestone = 104,                                -- the rocky shore (the same)
  sand = 105,                                     -- beaches and dunes (the same)
}
-- Tiles drawn a little darker than their picture (the shade under trees)
local TILE_SHADE = { forest = 0.85, forest_2 = 0.85 }
local WATER = 88          -- pond water
local EARTH = 0           -- the sides of raised ground
local FOREST_FLOOR = { 33, 34, 35, 22, 23, 29 }   -- outside the fence

local CELL, K = 32, 1     -- a cell's size in the sheet, and the scale that draws it 32 wide
-- Soft-edged painted ground (sprites.groundSoftImage): 92x64 cells, the
-- diamond's middle at (46, 32), painted on past the edges to GROW times the
-- tile and fading out, so neighbours blend. Must match tools/make_painted_ground.py.
local softSheet, softQuads
local SOFT_W, SOFT_H, GROW = 92, 64, 1.3
local function loadSoft()
  softSheet = sprites.groundSoftImage
  if not softSheet then return end
  softQuads = {}
  for n in pairs(sprites.groundSoftCells) do
    softQuads[n] = love.graphics.newQuad((n % 11) * SOFT_W, math.floor(n / 11) * SOFT_H,
      SOFT_W, SOFT_H, softSheet:getDimensions())
  end
end

local function loadTiles()
  loadSoft()
  -- loaded once, in src/sprites.lua: the painted ground (64x64 cells) if it's
  -- there, otherwise scrabling's (32x32)
  isoSheet = sprites.groundImage or sprites.isoTilesImage
  CELL = isoSheet:getWidth() / 11
  K = 32 / CELL
  isoQuads = {}
  for i = 0, 120 do
    isoQuads[i] = love.graphics.newQuad((i % 11) * CELL, math.floor(i / 11) * CELL, CELL, CELL,
      isoSheet:getDimensions())
  end
end

-- The name of the picture for a tile, the same names as the old top-down tiles
local function grassTile(col, row)
  local n = (col * 7 + row * 13) % 11
  if n == 0 then return "grass_flower" end
  if n % 2 == 0 then return "grass_2" end
  return "grass_1"
end
local function groundName(col, row)
  local ch = map.letter(col, row)
  -- the farmhouse's painted floors (src/house_rooms.lua)
  if sprites.groundWorld and sprites.groundWorld[ISO_TILE.house_boards] then
    local name = world.houseRooms.floor(col, row, ch)
    if name then return name end
  end
  if ch == "g" or ch == "m" or ch == "h" then
    -- (a hole, or bare earth out on the grass: grass, with a rounded patch on top: drawGroundLayer)
    local plot = here == map.regions.farm and farm.plotAt(col, row)
    if plot and (plot.dry or farm.isBare(plot)) then return grassTile(col, row) end
    return farm.tileName(col, row, grassTile(col, row))
  end
  if here.cave and ch == "X" then return nil end          -- solid rock: dark (src/cave.lua)
  if ch == "." or (here.rocky and (ch == "L" or ch == "e")) or (here.cave and ch == "E") then return "limestone" end
  if here.dunes then           -- dune grass, the buried tree, and trees standing out in the sand
    if ch == "r" or ch == "V" then return "sand" end
    if ch == "t" and map.letter(col, row + 1) ~= "a" and map.letter(col - 1, row) ~= "a" then return "sand" end
  end
  if ch == "d" then return "path" end
  if ch == "E" then
    -- (a town room's doorway shows the street under it: a dirt doorstep or a
    -- floor tile there jutted out past the walls, at the boathouse onto the
    -- water: Hans 2026-12-23 and 2026-12-24)
    local r = map.regions[map.regionOfRow(row)]
    if r and r.look then return nil end
    return "path"                                 -- the way out: a dirt doorstep
  end
  -- the town's rooms: the room's own floor runs under all its furniture
  local under = world.furniture.floorUnder(ch, map.regionOfRow(row))
  if under then ch = under end
  -- the farmhouse: wooden floors, and old checked lino in the kitchen
  if ch == "j" or ch == "K" or ch == "u" or ch == "i" or ch == "T" or ch == "C" then return "lino" end
  if ch == "H" or ch == "B" or ch == "y" or ch == "o" or ch == "z" or ch == "q" or ch == "A" then return "floor" end
  -- the bathroom's tiles (lino), and the stairs and rotten boards (wood)
  if ch == "{" or ch == "}" or ch == "|" or ch == '"' then return "lino" end
  if ch == "@" or ch == "(" or ch == ")" or ch == "?" or ch == "'" or ch == "\\" then return "floor" end   -- (and a shop's counter and shelves)
  if ch == "<" or ch == ">" or ch == "$" or ch == "`" then return "floor" end
  -- the barn: an earth floor (under its hay, trough and nesting boxes too);
  -- the greenhouse: stone flags (under its beds and bench too)
  if ch == "x" or ch == "%" or ch == "_" or ch == "#" then
    if map.regionOfRow(row) == "barn" or ch ~= "x" then return "field_bare" end
  end
  if ch == ":" or ch == ";" then return "slab" end
  if ch == "W" then                            -- walls are thin: floor runs under them
    local region = map.regionOfRow(row)
    -- (a walk-in building's walls hug its floor: nothing beyond them)
    -- (but a wall on the footprint's own edge, the front wall or a side
    -- door's wall, has room floor in front of it)
    if map.regions[region] and map.regions[region].look then
      for _, b in ipairs(map.wallStrips(col, row)) do
        if (b[2] == 18 and not b.top) or (b[1] == 18 and not b.left) then return "floor" end
      end
      return nil
    end
    if region == "barn" then return "field_bare" end
    if region == "greenhouse" then return "slab" end
    return "floor"
  end
  if ch == "n" then return nil end
  if ch == "c" or ch == "Z" then return "cobble" end     -- the village streets
  if ch == "s" or ch == "N" then return "slab" end       -- the village square
  -- village lawns (and under buildings and trees): the same short grass as the farm yard
  if ch == "l" or ch:match("%d") or ch == "&" or ch == "*" or ch == "-" then return grassTile(col, row) end
  if ch == "!" then return "slab" end                    -- market tables stand on the square
  if ch == "=" then return "dock" end                    -- the wooden dock over the bay
  if ch == "e" and map.regionOfRow(row) == "village" then return grassTile(col, row) end   -- the boulder on Lookout Hill
  -- the neighbours' farms and the wild areas (data/places.lua)
  if ch == "a" or ch == "r" or ch == "t" then           -- wild grass, under reeds and trees
    return (col * 5 + row * 3) % 4 == 0 and "meadow" or farm.fallowName(col, row)
  end
  if ch == "v" then return "plot" end                    -- someone else's vegetable rows
  if ch == "x" or ch == "J" or ch == "U" then return "field_bare" end
  if ch == "b" or ch == "L" or ch == "^" or ch == "/" or ch == "[" or ch == "]" then return "sand" end   -- (the playground's sand too)
  if ch == "~" then
    -- (the boathouse slip: its own water is drawn tile by tile over the
    -- room's floor (drawRoomFloor), since the painted water square spills
    -- onto the walkway beside it; its last row, the gap in the front wall, is
    -- left clear so the lake outside shows through: Hans 2026-12-23)
    local r = map.regions[map.regionOfRow(row)]
    if r and r.look then return nil end
  end
  if ch == "~" or ch == "F" then return "water" end     -- (F: the beaver lodge stands in the pond)
  -- the North Woods: shady forest floor (also under boulders, logs, the snag
  -- and the fox den), the trail in and out, and stepping stones on the creek
  if ch == "e" and map.letter(col - 1, row) == "l" then return grassTile(col, row) end      -- (a stone on a town's lawn)
  if ch == "," or ch == "e" or ch == "p" or ch == "V" or ch == "I" then
    return (col * 7 + row * 5) % 3 == 0 and "forest_2" or "forest"
  end
  if ch == "+" then return "stones" end
  if ch == "k" then return grassTile(col, row) end
  return grassTile(col, row)      -- under fences, the well, trees and the house
end

-- One painting across many tiles (Hans, 2026-12-09: the ground looked "very
-- tile like"). For ground listed in data/painted.lua groundWorld, a tile
-- doesn't show a whole picture of its own: it shows its slice of one big
-- repeating painting, picked by where the tile sits on screen (sx, sy are
-- fixed for a tile, whatever the camera does), so a field joins up into one
-- painting. Its edge fades out raggedly past the diamond (src/soft_ground.lua),
-- so different grounds melt into each other like brushwork.
-- Tiles are collected here and drawn many at a time (Hans, 2026-12-22): one
-- drawing job per tile made each new square of ground about 200 jobs, a
-- hiccup every few steps. The pile is drawn when the next tile uses another
-- painting, when it's full, or before anything else is drawn (pile.flush).
-- (Kept in one table because this file is near Lua's limit of local names.)
local pile = {
  -- a small, a middling and a big mesh: the graphics chip is handed a whole
  -- mesh each time, so a few tiles shouldn't go in the big one
  sizes = { 300, 1000, 3000 }, meshes = {},
  verts = {}, count = 0,
  image = nil,                   -- the painting the waiting tiles use (false = plain colour: water)
  max = 3000,                    -- triangle corners in one go
  ripples = {},                  -- the waiting water's pale strokes, drawn on top of it
}
local function emitWorld(x, y, u, v, r, g, b, a)
  pile.count = pile.count + 1
  local t = pile.verts[pile.count]
  if not t then t = {}; pile.verts[pile.count] = t end
  t[1], t[2], t[3], t[4], t[5], t[6], t[7], t[8] = x, y, u, v, r, g, b, a
end
function pile.flush()
  if pile.count == 0 then return end
  local size = 1
  while pile.sizes[size] < pile.count do size = size + 1 end
  local mesh = pile.meshes[size]
  if not mesh then
    mesh = love.graphics.newMesh(pile.sizes[size], "triangles", "stream")
    pile.meshes[size] = mesh
  end
  mesh:setTexture(pile.image or nil)
  mesh:setVertices(pile.verts, 1, pile.count)
  mesh:setDrawRange(1, pile.count)
  pile.count = 0
  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(mesh)
  if pile.ripples[1] then
    love.graphics.setColor(palette.get("cream", 0.55))
    love.graphics.setLineWidth(1)
    for i, line in ipairs(pile.ripples) do love.graphics.line(line); pile.ripples[i] = nil end
    love.graphics.setColor(1, 1, 1)
  end
end
-- Make room for one more tile using this painting
function pile.start(image)
  if image ~= pile.image or pile.count + softGround.MAX > pile.max then pile.flush() end
  pile.image = image
end
local UP = { 0, 0, 0, 0 }
-- The tile being drawn (drawGround sets it), so a tile can check its
-- neighbours: the soft, ragged fringe is only needed where the ground beside
-- it is a different painting. Inside a field it's skipped, which keeps
-- redrawing the ground picture quick on the handheld.
local curCol, curRow
-- (Each tile is asked about by its four neighbours too, so the answers are
-- remembered while one stretch of ground is being drawn: pile.names)
pile.names, pile.pictures, pile.lights = {}, {}, {}      -- (lights: how bright each corner is, shared by four tiles)
-- Is the ground under snow? (asked for outdoor ground only)
function pile.snowy() return not here.cave and day.season().key == "winter" end
-- The big painting for a ground cell: the snowy one while pile.snow is set
function pile.painting(n)
  return pile.snow and sprites.groundWinter[n] or sprites.groundWorld and sprites.groundWorld[n]
end
local function pictureAt(col, row)
  local k = row * 4096 + col
  local image = pile.pictures[k]
  if image == nil then
    local name = pile.names[k] or groundName(col, row)
    pile.names[k] = name
    local n = name and ISO_TILE[name]
    local t = n and pile.painting(n)
    image = t and t.image or false
    pile.pictures[k] = image
  end
  return image
end
local function needsFringe(image)
  if pile.fringe ~= nil then return pile.fringe end    -- (the woods around a place know their own edges)
  if not curCol then return true end
  local c, r = curCol, curRow
  return pictureAt(c - 1, r) ~= image or pictureAt(c + 1, r) ~= image
    or pictureAt(c, r - 1) ~= image or pictureAt(c, r + 1) ~= image
end
-- n = ground cell; sx, sy = the tile's top point when flat; a, b, c, d =
-- corner heights (top, right, left, bottom, as drawSlope); r, g, bl = colour;
-- lights = optional brightness per corner (top, right, bottom, left);
-- spread = the whole tile drawn this much bigger (a wild trail, 1.3).
-- Returns false if this ground has no big painting (draw it the old way).
local function drawWorldTile(n, sx, sy, a, b, c, d, r, g, bl, lights, spread)
  local tex = pile.painting(n)
  if not tex or perf.off.softGround then return false end
  pile.start(tex.image)
  UP[1], UP[2], UP[3], UP[4] = a * LEVEL, b * LEVEL, d * LEVEL, c * LEVEL
  -- one repeat of the painting covers tiles x tiles diamonds: 32*tiles across, 16*tiles down
  softGround.tile(emitWorld, sx, sy, UP, lights, r, g, bl, 32 * tex.tiles, 16 * tex.tiles,
    needsFringe(tex.image), spread)
  return true
end

-- A tile's top, bent over four corner heights. The diamond on scrabling's
-- tiles: top point (16, 8), right (32, 16), bottom (16, 24), left (0, 16).
local slopeMesh
local softMesh
local function drawSlope(n, sx, sy, a, b, c, d, light, wet, lights)
  if drawWorldTile(n, sx, sy, a, b, c, d, light, light, light * (wet and 1.05 or 1),
      lights and { lights[1], lights[2], lights[3], lights[4] }) then
    return
  end
  pile.flush()
  if softQuads and softQuads[n] and not perf.off.softGround then
    -- soft-edged: the same four corners pushed out GROW times from the middle,
    -- with the picture's corners pushed out the same way
    if not softMesh then
      softMesh = love.graphics.newMesh(4, "fan", "stream")
      softMesh:setTexture(softSheet)
    end
    local W, H = softSheet:getDimensions()
    local u0, v0 = (n % 11) * SOFT_W, math.floor(n / 11) * SOFT_H
    local mx, my = sx, sy + 8 - (a + b + c + d) / 4 * LEVEL     -- the middle, on screen
    -- lights: one brightness per corner (top, right, bottom, left), so the
    -- shading flows smoothly from tile to tile instead of in flat facets
    local la, lb, ld, lc = light, light, light, light
    if lights then la, lb, ld, lc = light * lights[1], light * lights[2], light * lights[3], light * lights[4] end
    local function corner(px, py, du, dv, l)
      return { mx + (px - mx) * GROW, my + (py - my) * GROW,
        (u0 + 46 + du * GROW) / W, (v0 + 32 + dv * GROW) / H, l, l, l * (wet and 1.05 or 1), 1 }
    end
    softMesh:setVertices({
      corner(sx,      sy - a * LEVEL,      0, -16, la),
      corner(sx + 16, sy + 8 - b * LEVEL,  32, 0, lb),
      corner(sx,      sy + 16 - d * LEVEL, 0, 16, ld),
      corner(sx - 16, sy + 8 - c * LEVEL,  -32, 0, lc),
    })
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(softMesh)
    return
  end
  if not slopeMesh then
    slopeMesh = love.graphics.newMesh(4, "fan", "stream")
    slopeMesh:setTexture(isoSheet)
  end
  local W, H = isoSheet:getDimensions()
  local u0, v0 = (n % 11) * CELL, math.floor(n / 11) * CELL
  local function uv(px, py) return (u0 + px / K) / W, (v0 + py / K) / H end   -- px, py in 32-cell units
  local r, g, bl = light, light, light * (wet and 1.05 or 1)
  -- corners: top = this tile's (x, y); right = (x+T, y); bottom = (x+T, y+T); left = (x, y+T)
  local tu, tv = uv(16, 8.5); local ru, rv = uv(31.5, 16)
  local bu, bv = uv(16, 23.5); local lu, lv = uv(0.5, 16)
  slopeMesh:setVertices({
    { sx,      sy - a * LEVEL,      tu, tv, r, g, bl, 1 },
    { sx + 16, sy + 8 - b * LEVEL,  ru, rv, r, g, bl, 1 },
    { sx,      sy + 16 - d * LEVEL, bu, bv, r, g, bl, 1 },
    { sx - 16, sy + 8 - c * LEVEL,  lu, lv, r, g, bl, 1 },
  })
  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(slopeMesh)
end

-- Pond water: plain colour, pale in the shallows by the bank, deeper
-- blue where it dips, with a slow shimmer so it doesn't look tiled
local function drawWater(sx, sy, a, b, c, d)
  pile.start(false)
  local t = love.timer.getTime()
  local r1, g1, b1 = palette.get("lake")
  local r2, g2, b2 = palette.get(here.shorePainting and "lake_deep" or "lake_dark")
  local function v(x, y, h)
    local deep = math.min(1, -h / 0.7)                    -- 0 at the bank, 1 in the middle
    local shimmer = 0.04 * math.sin(t * 1.5 + x * 0.3 + y * 0.2)
    emitWorld(x, y - h * LEVEL, 0, 0,
      r1 + (r2 - r1) * deep + shimmer, g1 + (g2 - g1) * deep + shimmer, b1 + (b2 - b1) * deep + shimmer, 1)
  end
  v(sx, sy, a); v(sx + 16, sy + 8, b); v(sx, sy + 16, d)
  v(sx, sy, a); v(sx, sy + 16, d); v(sx - 16, sy + 8, c)
  -- A few pale ripple strokes, like white paper left showing in a
  -- watercolour stream (Hans 2026-12-14). Picked by where the tile is, so
  -- they stay put; the ground squares are cached, so they cost nothing later.
  -- (scattered, not one to a tile: in rows they looked like a printed pattern)
  local loose = math.sin(sx * 12.9898 + sy * 78.233) * 43758.5453 % 1
  local pick = math.floor(loose * 7)
  if pick < (here.shorePainting and 1 or 3) then       -- (a painted shore has its own strokes)
    local y0 = sy + 5 + loose * 97 % 7 - (a + b + c + d) / 4 * LEVEL
    local x0 = sx - 9 + loose * 53 % 14
    pile.ripples[#pile.ripples + 1] = { x0 - 5, y0 - 1, x0 - 1, y0 - 2, x0 + 4, y0 - 1 }
    if pick == 1 then pile.ripples[#pile.ripples + 1] = { x0 + 2, y0 + 3, x0 + 6, y0 + 2, x0 + 9, y0 + 3 } end
  end
end

-- Water's edge helpers (Hans, 2026-12-11: "less tiley" ponds), kept in one
-- table because this file is near Lua's limit of local names.
local waterside = {}
-- Is this tile water? Open water letters, the lake beyond a shore, or a farm
-- pond (a plot dug below the water line)
-- (Asked for the same tiles over and over, so the answers are remembered
-- until the farm changes: wetAt and dipAt, emptied in world.draw)
waterside.wetAt, waterside.dipAt = {}, {}
function waterside.wet(c, r)
  local k = r * 4096 + c
  local w = waterside.wetAt[k]
  if w == nil then
    w = waterside.findWet(c, r)
    waterside.wetAt[k] = w
  end
  return w
end
function waterside.findWet(c, r)
  local ch = map.letter(c, r)
  if ch == "~" or ch == "+" or ch == "F" or ch == "=" then return true end
  if lakeAt(c, r) then return true end
  local plot = here == map.regions.farm and farm.plotAt(c, r)
  return farm.isWater(plot or nil)
end
-- The farm's river in the woods past the east fence (data/terrain.lua
-- "river"): worked out once into a set of tiles. Its banks wobble a little
-- so it doesn't look ruled. Only tiles outside the farm itself: the mouth
-- on the farm is drawn in the map.
function waterside.river(c, r)
  if here ~= map.regions.farm or (c >= 1 and c <= here.cols and r >= here.first and r <= here.last) then return false end
  local set = waterside.riverSet
  if not set then
    set = {}
    local pts = require("data.terrain").river or {}
    for i = 1, #pts - 1 do
      local a, b = pts[i], pts[i + 1]
      for rr = math.min(a[2], b[2]) - 4, math.max(a[2], b[2]) + 4 do
        for cc = math.min(a[1], b[1]) - 4, math.max(a[1], b[1]) + 4 do
          -- distance from the tile's middle to this stretch of the river
          local dx, dy = b[1] - a[1], b[2] - a[2]
          local t = math.max(0, math.min(1, ((cc - a[1]) * dx + (rr - a[2]) * dy) / (dx * dx + dy * dy)))
          local px, py = a[1] + dx * t - cc, a[2] + dy * t - rr
          local width = a[3] + (b[3] - a[3]) * t
          local wobble = 0.35 * math.sin(rr * 0.9 + cc * 0.4)
          if math.sqrt(px * px + py * py) <= width / 2 + wobble then set[rr * 4096 + cc] = true end
        end
      end
    end
    waterside.riverSet = set
  end
  return set[(r - here.first + 1) * 4096 + c] or false     -- (farm rows count from its top)
end

-- How deep a grid corner sits: the share of water in the 4 x 4 tiles
-- around it, so the deep blue fades in over two tiles from the bank and
-- follows its curves, instead of stepping tile by tile. 0 on the bank.
function waterside.dip(c, r)
  local k = r * 4096 + c
  local h = waterside.dipAt[k]
  if not h then
    h = waterside.findDip(c, r)
    waterside.dipAt[k] = h
  end
  return h
end
function waterside.findDip(c, r)
  local wet = waterside.wet
  if not (wet(c - 1, r - 1) and wet(c, r - 1) and wet(c - 1, r) and wet(c, r)) then return 0 end
  local n = 0
  for rr = r - 2, r + 1 do
    for cc = c - 2, c + 1 do
      if wet(cc, rr) then n = n + 1 end
    end
  end
  return -0.7 * ((n - 4) / 12) ^ 1.5
end

-- Draw one grid square's ground
local function drawGround(col, row)
  curCol, curRow = col, row
  local k = row * 4096 + col
  local name = pile.names[k] or groundName(col, row)
  pile.names[k] = name
  if not name then return end
  local x, y = (col - 1) * T, (row - 1) * T          -- the tile's top corner, in world pixels
  if name == "sand" and not (sprites.groundWorld and sprites.groundWorld[ISO_TILE.sand] and not perf.off.softGround) then
    pile.flush()
    -- the beach: scrabling's tiles have no sand, so a plain diamond in the
    -- palette's sand colour, a touch lighter or darker tile by tile
    local sx, sy = iso.point(x, y)
    local r, g, b = palette.get("sand_light")
    local r2, g2, b2 = palette.get("wheat_light")        -- warmed a little toward gold
    local k = 0.96 + ((col * 7 + row * 13) % 3) * 0.02
    love.graphics.setColor((r * 0.7 + r2 * 0.3) * k, (g * 0.7 + g2 * 0.3) * k, (b * 0.7 + b2 * 0.3) * k)
    -- a rounded patch a little bigger than the tile (not a diamond), so the
    -- beach's edge against the grass is wavy instead of a staircase
    local wob = (col * 5 + row * 3) % 4
    -- (raised with the ground under it: the playground's sand is on a hillside)
    love.graphics.ellipse("fill", sx, sy + 8 - liftOf(col, row), 17 + wob, 9 + wob / 2)
    return
  end
  if name == "water" or name == "stones" or name == "dock" then
    -- open water in a wild place: it dips softly away from its banks
    -- (how deep a corner is: the share of water in the 4 x 4 tiles around
    -- it, so the deep blue fades in over two tiles from the bank and follows
    -- its curves, instead of stepping tile by tile)
    local dip = waterside.dip
    local sx, sy = iso.point(x, y)
    drawWater(sx, sy, dip(col, row), dip(col + 1, row), dip(col, row + 1), dip(col + 1, row + 1))
    if name ~= "water" then pile.flush() end        -- (what's below goes on top of the water)
    if name == "dock" and not (sprites.structures and sprites.structures.dock_mended) then
      -- (the painted dock is drawn standing instead: standingThings)
      -- the dock: weathered planks across the tile, standing a little above
      -- the water on posts (the posts show at its edges)
      local x0, y0 = x, y
      local lift = 4
      -- Thea's old dock starts broken (data/repairs.lua): planks rotted
      -- away, more of them the further out it goes
      local _, far = map.brokenAt(col, row)
      local missing = far and ({ { [2] = true }, { [1] = true, [3] = true, [4] = true }, { [0] = true, [2] = true, [3] = true, [5] = true } })[far] or {}
      for i = 0, 5 do if not missing[i] then
        local px0, px1 = x0 + 1 + i * 4, x0 + 4 + i * 4
        local a1, b1 = iso.point(px0, y0)
        local a2, b2 = iso.point(px1, y0)
        local a3, b3 = iso.point(px1, y0 + 24)
        local a4, b4 = iso.point(px0, y0 + 24)
        love.graphics.setColor(palette.get(i % 2 == 0 and "driftwood" or "fence_light"))
        love.graphics.polygon("fill", a1, b1 - lift, a2, b2 - lift, a3, b3 - lift, a4, b4 - lift)
      end end
      love.graphics.setColor(palette.get("fence_dark"))
      for _, p in ipairs({ { 1, 23 }, { 23, 23 } }) do                  -- two posts at the front
        local px, py = iso.point(x0 + p[1], y0 + p[2])
        love.graphics.rectangle("fill", px - 1, py - lift, 2, lift + 3)
      end
    end
    if name == "stones" then
      -- stepping stones: three flat grey stones, each with a darker wet rim,
      -- placed a little differently on each tile
      local n = (col * 73856093 + row * 19349663) % 1000
      for i = 0, 2 do
        local ox = 5 + (n + i * 37) % 14
        local oy = 5 + (n * 3 + i * 53) % 14
        local px, py = iso.point(x + ox, y + oy)
        love.graphics.setColor(palette.get("fur_dark"))
        love.graphics.ellipse("fill", px, py + 1, 6, 3.2)
        love.graphics.setColor(palette.get("limestone"))
        love.graphics.ellipse("fill", px, py - 0.5, 5.2, 2.6)
      end
    end
    return
  end
  if name == "lino" then
    pile.flush()
    -- the kitchen's dated lino: big cream and wheat checks
    love.graphics.setColor(palette.get((col + row) % 2 == 0 and "sand_light" or "wheat_light"))
    iso.flat(function() love.graphics.rectangle("fill", x, y, T, T) end)
    return
  end
  local n = ISO_TILE[name]
  if n then
    local sx, sy = iso.point(x, y)
    local plot = farm.plotAt(col, row)
    local h = plot and plot.height or 0
    if h < 0 and not plot.dry then
      -- a pond: the water dips gently from the shore, the same way as the
      -- wild places' ponds (waterside.dip: smooth, following its curves)
      local dip = waterside.dip
      drawWater(sx, sy, dip(col, row), dip(col + 1, row), dip(col, row + 1), dip(col + 1, row + 1))
      return
    end
    local wet = plot and plot.wet > 0
    local shade = (wet and 0.75 or 1) * (TILE_SHADE[name] or 1)
    local a, b = cornerHeight(col, row), cornerHeight(col + 1, row)
    local c, d = cornerHeight(col, row + 1), cornerHeight(col + 1, row + 1)
    if a == 0 and b == 0 and c == 0 and d == 0 then
      -- flat ground: the plain picture (quick to draw)
      -- a wild place's trail spreads a little wider, so its bends look
      -- worn-in and rounded rather than stepped
      local spread = (name == "path" and not plot) and 1.3 or 1
      if drawWorldTile(n, sx, sy, 0, 0, 0, 0, shade, shade, wet and 0.8 or shade, nil, spread) then
        return       -- one painting across many tiles (piled up above)
      end
      pile.flush()
      love.graphics.setColor(shade, shade, wet and 0.8 or shade)
      if softQuads and softQuads[n] and not perf.off.softGround then
        -- the soft-edged picture: its middle on the tile's middle (sx, sy + 8),
        -- mirrored on about half the tiles so neighbours don't repeat
        local f = (col * 31 + row * 17) % 2 == 0 and 0.5 or -0.5
        -- a wild place's trail spreads a little wider, so its bends look
        -- worn-in and rounded rather than stepped
        local k = (name == "path" and not plot) and 1.3 or 1
        love.graphics.draw(softSheet, softQuads[n], sx, sy + 8, 0, f * k, 0.5 * k, SOFT_W / 2, SOFT_H / 2)
      else
        love.graphics.draw(isoSheet, isoQuads[n], sx - 16, sy - 8, 0, K, K)
      end
      return
    end
    -- sloped or raised ground: stretch the tile's top over its four corners.
    -- Slopes that face the light (top left) are a touch brighter.
    -- (the farm's plots were shaded one flat facet per tile; with its rolling
    -- hills (2026-12-08) they're shaded smoothly per corner like the wild places)
    do
      -- the wild places' hills: light worked out at each corner from the
      -- slope around it (smooth shading, no facets), a little stronger than
      -- on the farm so the hills read; higher ground is a touch lighter and
      -- valleys a touch darker
      local lights = pile.lights
      local function cornerLight(cc, rr, h)
        local key = rr * 4096 + cc
        if lights[key] then return lights[key] end
        local gx = cornerHeight(cc + 1, rr) - cornerHeight(cc - 1, rr)
        local gy = cornerHeight(cc, rr + 1) - cornerHeight(cc, rr - 1)
        local l = 1 + (gx * 0.16 + gy * 0.10) * (here.shade or 1.3)
        l = l * (0.94 + 0.025 * math.min(7, h))
        if pile.snow then l = 1 + (l - 1) * 0.5 end      -- (snow scatters light: gentler shade, or it looks dirty)
        l = math.max(0.55, math.min(1.35, l))
        lights[key] = l
        return l
      end
      drawSlope(n, sx, sy, a, b, c, d, shade, wet, {
        cornerLight(col, row, a), cornerLight(col + 1, row, b),
        cornerLight(col + 1, row + 1, d), cornerLight(col, row + 1, c) })
    end
  else
    pile.flush()
    -- no isometric picture yet (the house floor): squash the old tile flat
    love.graphics.setColor(1, 1, 1)
    iso.flat(function() sprites.drawTile(name, x, y) end)
  end
end

-- Draw the ground the camera can see, back to front so nearer tiles overlap
-- The forest beyond the fence: just for looks (Thea can't go there yet).
-- What grows where comes from the tile's position, so it never changes.
local FOREST = 8          -- how many tiles deep it reaches past the fence
-- (a place can ask for a deeper ring, data/places.lua "ring", so the view
-- never runs out of woods at its edges)
local function ringOf(r) return r.ring or FOREST end
local function hash(col, row) return (col * 73856093 + row * 19349663) % 1000 end
world.vegRows = { "base.corn", "base.bok_choy", "base.cauliflower", "base.tomato", "base.carrot" }   -- (the "v" letter, below)
-- The outdoor place being drawn (the farm or the village), set by world.draw.
-- Woods fill everything around it.
here = map.regions.farm
local function inFarm(col, row) return col >= 1 and col <= here.cols and row >= here.first and row <= here.last end
-- Open lake beyond a place on the shore (the farm, Sandbar Point): below its
-- last row, and beyond any other edge that's water, so the lake runs on
-- past the edges instead of stopping at the woods
lakeAt = function(col, row)
  if not here.shore and not here.northShore then return false end
  if waterside.river(col, row) then return true end
  if row > here.last then return here.shore or false end
  if row < here.first then              -- (a point of land can have water behind it too: the lighthouses)
    return map.letter(math.max(1, math.min(here.cols, col)), here.first) == "~"
  end
  if col < 1 or col > here.cols then
    return map.letter(math.max(1, math.min(here.cols, col)), row) == "~"
  end
  return false
end

-- The tiles that can be on screen right now (with a margin for tall things
-- standing below the bottom edge), worked out once a frame in world.draw.
-- The farm is 120 x 96 tiles, so the drawing loops only look at these
-- instead of every tile: that keeps the handheld at 60 fps.
local vis = { c1 = -100, c2 = 1000, r1 = -100, r2 = 1000 }
local function findVisible(ctx)
  local x0, y0 = ctx.camX - 40, ctx.camY - 40
  local x1, y1 = ctx.camX + (ctx.viewW or ctx.view) + 40, ctx.camY + ctx.view + 110 + tallReach()
  -- (the view's corners on the ground; its left corner is the lowest column,
  -- its right the highest, its top right the first row, its bottom left the last)
  local cmin = iso.toWorld(x0, y0)
  local cmax = iso.toWorld(x1, y1)
  local _, rmin = iso.toWorld(x1, y0)
  local _, rmax = iso.toWorld(x0, y1)
  vis.c1, vis.c2 = math.floor(cmin / T), math.floor(cmax / T) + 2
  vis.r1, vis.r2 = math.floor(rmin / T), math.floor(rmax / T) + 2
  -- the view's own edges on screen (with room at the bottom for raised ground)
  vis.x0, vis.y0, vis.x1, vis.y1 = x0, y0, x1, y1 + 60
end

-- Call fn(plot) for each farm plot that can be on screen
local function eachVisiblePlot(fn)
  -- The rows and columns above cover a diamond twice as big as the view (it's
  -- turned 45 degrees), so half of it is off screen: a plot's middle is drawn
  -- at x = (col - row) * 16, y = (col + row - 1) * 8, which gives each row
  -- only the run of columns that can really be seen (Hans, 2026-12-22)
  local left, right = math.ceil(vis.x0 / 16), math.floor(vis.x1 / 16)
  local top, bottom = math.ceil(vis.y0 / 8) + 1, math.floor(vis.y1 / 8) + 1
  for row = math.max(1, vis.r1), math.min(map.farmRows, vis.r2) do
    local from = math.max(1, vis.c1, row + left, top - row)
    local to = math.min(map.cols, vis.c2, row + right, bottom - row)
    for col = from, to do
      local plot = farm.plotAt(col, row)
      if plot then fn(plot) end
    end
  end
end

-- view = how tall the view is; viewW = how wide (only given on a wide phone screen)
local function onScreen(sx, sy, camX, camY, view, reach, viewW)
  return sx + reach >= camX and sx - reach <= camX + (viewW or view) and sy + 32 >= camY and sy - 80 - tallReach() <= camY + view
end

-- One tile of the woods' floor, a little shadier under the trees. Its ragged fringe is
-- only drawn where the woods meet something else. Returns false if there's no painting of it.
function pile.woods(col, row, sx, sy)
  local function other(c, r) return inFarm(c, r) or map.roadOut(c, r) or lakeAt(c, r) end
  pile.fringe = (other(col - 1, row) or other(col + 1, row) or other(col, row - 1) or other(col, row + 1)) and true or false
  local r, g, b = 0.85, 0.9, 0.85
  if pile.snow then r, g, b = 0.92, 0.94, 0.97 end
  local drawn = drawWorldTile(ISO_TILE.forest, sx, sy, 0, 0, 0, 0, r, g, b)
  pile.fringe = nil
  return drawn
end

local function drawGroundLayer(camX, camY, view, inside, viewW)
  local holes = {}
  local F = ringOf(here)
  local r1, r2, c1, c2 = here.first - F, here.last + F, 1 - F, here.cols + F
  if here.shore then   -- the lake reaches further than the woods would
    r2, c1, c2 = here.last + F + 12, c1 - 12, c2 + 12
  end
  if here.northShore or lakeAt(here.cols, here.first - 1) then r1, c2 = r1 - 12, here.cols + F + 12 end   -- (water behind it)
  if not here.cave then                -- the woods' floor runs on behind the last trees, so there's no dark corner
    r1, c2 = math.min(r1, here.first - F - 8), math.max(c2, here.cols + F + 8)
  end
  if inside then
    local h = map.regions[indoorName]
    r1, r2, c1, c2 = h.first, h.last, 1, h.cols
  end
  r1, r2 = math.max(r1, vis.r1), math.min(r2, vis.r2)
  c1, c2 = math.max(c1, vis.c1), math.min(c2, vis.c2)
  pile.snow = not inside and pile.snowy()
  pile.names, pile.pictures, pile.lights = {}, {}, {}       -- (the farm may have changed since last time)
  local waters = {}     -- creeks and ponds in a wild place, drawn last (below)
  -- (the view lies slantwise across the tiles, so each row only has a short run of columns in it: see
  -- eachVisiblePlot. A tile's top point is at x = (col - row) * 16, y = (col + row - 2) * 8.)
  local left, right = math.floor((camX - 16) / 16), math.ceil((camX + (viewW or view) + 16) / 16)
  local top, bottom = math.floor((camY - 32) / 8) + 2, math.ceil((camY + view + 80 + tallReach()) / 8) + 2
  for row = r1, r2 do
    for col = math.max(c1, row + left, top - row), math.min(c2, row + right, bottom - row) do
      local sx, sy = iso.point((col - 1) * T, (row - 1) * T)
      -- skip tiles off screen (a tile reaches 16 left and right, and 32 down).
      -- Below the view, only ground raised high enough to reach up into it is
      -- drawn (14 = its soft edge): that halves the work for a flat square.
      if onScreen(sx, sy, camX, camY, view, 16, viewW) and (sy - 14 <= camY + view
          or sy - 14 - LEVEL * max(cornerHeight(col, row), cornerHeight(col + 1, row),
               cornerHeight(col, row + 1), cornerHeight(col + 1, row + 1)) <= camY + view) then
        local ch = not inside and inFarm(col, row) and map.letter(col, row)
        if ch == "~" or ch == "+" or ch == "F" or ch == "=" then
          waters[#waters + 1] = { col, row, sx, sy }
        elseif ch and here == map.regions.farm and farm.isWater(farm.plotAt(col, row)) then
          -- a farm pond: drawn with the creeks and ponds (rounded, below)
          waters[#waters + 1] = { col, row, sx, sy }
        elseif inside or inFarm(col, row) then
          drawGround(col, row)
          local plot = ch and here == map.regions.farm and farm.plotAt(col, row)
          if plot and (plot.dry or farm.isBare(plot)) then holes[#holes + 1] = { sx, sy - liftOf(col, row), hash(col, row), plot } end
        elseif waterside.river(col, row) then
          waters[#waters + 1] = { col, row, sx, sy, river = true }   -- (rounded, below)
        elseif lakeAt(col, row) then
          -- beyond the beach: the open lake
          drawWater(sx, sy, -0.7, -0.7, -0.7, -0.7)
        elseif map.roadOut(col, row) then
          -- the road out through the woods (soft-edged, like the ground inside)
          local n = ISO_TILE[map.roadOut(col, row)]
          local piled = drawWorldTile(n, sx, sy, 0, 0, 0, 0, 1, 1, 1)     -- one painting across many tiles
          if not piled then pile.flush(); love.graphics.setColor(1, 1, 1) end
          if piled then
            -- (done)
          elseif softQuads and softQuads[n] and not perf.off.softGround then
            love.graphics.draw(softSheet, softQuads[n], sx, sy + 8, 0, 0.5, 0.5, SOFT_W / 2, SOFT_H / 2)
          else
            love.graphics.draw(isoSheet, isoQuads[n], sx - 16, sy - 8, 0, K, K)
          end
        elseif not here.cave and pile.woods(col, row, sx, sy) then
          -- (the woods' floor: one painting across many tiles, like the ground inside)
        elseif not here.cave then
          pile.flush()
          love.graphics.setColor(0.85, 0.9, 0.85)    -- a little shadier under the trees
          love.graphics.draw(isoSheet, isoQuads[FOREST_FLOOR[hash(col, row) % #FOREST_FLOOR + 1]], sx - 16, sy - 8, 0, K, K)
        end
        if pile.rest then pile.rest() end      -- (a ground square being painted bit by bit: paintSquare)
      end
    end
  end
  pile.flush()
  -- Turned earth out on the grass: a rounded patch, smaller each morning as the grass
  -- creeps back. A hole has the same rim, and is dark inside (all part of the cached
  -- ground picture too)
  for _, h in ipairs(holes) do
    local x, y, wob, plot = h[1], h[2] + 8, h[3] % 3 * 0.5, h[4]
    local left = plot.dry and 1 or 1 - 0.28 * math.min(2, plot.wild or 0)
    for i = 0, 4 do
      love.graphics.setColor(palette.get(i > 2 and "soil" or "soil_light", 0.34))
      love.graphics.ellipse("fill", x + (h[3] % 5 - 2) * 0.4, y, (15.5 + wob - i * 1.2) * left, (8.2 + wob / 2 - i * 0.7) * left)
    end
    if plot.dry then
      love.graphics.setColor(palette.get("soil_dark"))
      love.graphics.ellipse("fill", x, y + 0.6, 10.6 + wob, 5)
      love.graphics.setColor(palette.get("bark"))
      love.graphics.ellipse("fill", x, y + 1.6, 9 + wob, 3.8)
    end
  end
  love.graphics.setColor(1, 1, 1)
  -- Creeks and ponds go on top of the banks, with a rounded pool of shallow
  -- water under each tile first: the pools overlap into wavy, rounded banks
  -- instead of a staircase of diamonds (Hans doesn't like square shapes).
  -- (This all goes into the cached ground picture, so it costs nothing per frame.)
  if #waters > 0 then
    -- First a wobbly band of wet earth along the bank (Hans, 2026-12-11:
    -- the waterside needs undulation): a bigger, faint blob under each water
    -- tile that touches land, set a little off its middle so the band
    -- swells and narrows along the shore
    for _, w in ipairs(waters) do
      local c, r = w[1], w[2]
      local wet = waterside.wet
      if not (wet(c - 1, r) and wet(c + 1, r) and wet(c, r - 1) and wet(c, r + 1)) then
        local h = hash(c, r)
        local ox, oy = h % 7 - 3, (h / 7) % 5 - 2
        -- (wet stone instead of earth on a rocky shore: data/places.lua "rocky")
        if here.rocky then
          love.graphics.setColor(palette.get("limestone", 0.8))
          love.graphics.ellipse("fill", w[3] + ox, w[4] + 8 + oy * 0.5, 22 + h % 6, 12 + h % 4)
          love.graphics.setColor(palette.get("fur_grey", 0.6))
          love.graphics.ellipse("fill", w[3] - ox * 0.5, w[4] + 8, 19 + h % 4, 10.5 + h % 3)
        else
          -- many faint rings, so the ground gets damp little by little: two solid ones
          -- looked like a smooth brown rim (Hans, 2026-12-24: "a bit odd")
          love.graphics.setColor(palette.get("soil", 0.075))
          for i = 0, 6 do
            love.graphics.ellipse("fill", w[3] + ox * (1 - i / 6), w[4] + 8 + oy * 0.5 * (1 - i / 6),
              24 + h % 5 - i * 1.1, 13 + h % 3 - i * 0.6)
          end
        end
      end
    end
    love.graphics.setColor(palette.get("lake"))
    for _, w in ipairs(waters) do
      local wob = (hash(w[1], w[2]) % 5) * 0.6        -- each pool a slightly different size
      love.graphics.ellipse("fill", w[3], w[4] + 8, 17 + wob, 9.5 + wob / 2)
    end
    for _, w in ipairs(waters) do
      if w.river then
        -- the river in the woods has no map letter: just its water
        local c, r, dip = w[1], w[2], waterside.dip
        drawWater(w[3], w[4], dip(c, r), dip(c + 1, r), dip(c, r + 1), dip(c + 1, r + 1))
      else
        drawGround(w[1], w[2])
      end
      if pile.rest then pile.rest() end
    end
    pile.flush()
  end
end

-- The ground, kept as pictures instead of drawn tile by tile every frame:
-- the handheld's CPU couldn't keep up (Hans, 2026-12-08: 7 fps). The grass
-- clumps, meadow flowers and the woods' tree shadows are painted in too.
--
-- Squares (Hans, 2026-12-09: the browser dropped from 46 to 14 fps while
-- walking): the picture used to be one big canvas around the view, painted
-- all at once whenever Thea neared its edge or every 45 frames. Each repaint
-- froze the game for 60 to 290 ms in the browser. Now the ground is cut into
-- fixed squares SQUARE world units wide (like floor tiles under the world).
-- Each square is painted once and kept while it's near the view:
--   * squares the view needs and doesn't have yet are painted at once
--     (only when the game starts, or after a jump such as a door or a zoom);
--   * the ones just outside the view are painted ahead of time, a few
--     milliseconds a frame, so walking finds them ready;
--   * squares are repainted one at a time, oldest first, every REFRESH
--     seconds (drying soil, the sun's shadows moving);
--   * when the farm changes (till, water, dig...) only the squares around
--     that tile are repainted, first in the queue (farm.changes).
-- Painting one whole square takes the handheld about a tenth of a second, so
-- doing one a frame meant 10 fps whenever a few were due (Hans, 2026-12-24:
-- "random spots that drop to 10 fps"). Now a square is painted a bit at a
-- time on a spare picture (pile.job below) and copied over when it's done.
-- Only at normal zoom outdoors; indoors the room is drawn directly.
local SQUARE = 128            -- world units per square (256 canvas pixels at RES 2)
pile.AHEAD = { 112, 64 }       -- paint squares this far outside the view, ahead of time (the second on a big view)
-- seconds between repaints of each square (was 3: with ~25 squares kept that
-- was 8 repaints a second, which phones felt even standing still; Hans
-- 2026-12-10). The sun's shadows move slowly, so a lag of 40 s doesn't show.
local REFRESH = 40
local SHADOW_REACH = 160      -- tree shadows this far outside a square can fall into it
-- (a number for each square: joining "i,j" as text dozens of times a frame was slow)
function stills.squareKey(i, j) return i * 65536 + j end
local squares = {}            -- stills.squareKey(i, j) -> { canvas, i, j, at = when painted, stale }
-- All squares live side by side in ONE big picture (an atlas of 7x7 slots),
-- so the whole ground is drawn in a single batch: each separate picture
-- costs phones' browsers a lot (Hans, 2026-12-10: landscape iPhone drew
-- 18-24 squares a frame). Each slot has a 2-pixel border of the neighbouring
-- ground, so smoothing at a square's edge never picks up the next slot.
local SLOTS, PAD = 7, 2
local sqAtlas, sqAtlasRes     -- the atlas, and the sharpness it was made for
local freeSlots = {}          -- slot numbers (1..49) not in use
local slotQuads = {}          -- the part of the atlas each slot shows
local function slotCorner(slot, res)  -- its top-left inner corner, in atlas pixels
  local stride = SQUARE * res + 2 * PAD
  return ((slot - 1) % SLOTS) * stride + PAD, math.floor((slot - 1) / SLOTS) * stride + PAD
end
local squareFor = {}          -- what squareKey was put together from
local squareKey               -- the place and settings the squares were painted for
local plantsBaked = false
local squaresVersion = 0      -- goes up whenever the squares are all dropped
local addWildPlants      -- (written further down)
local bakeTreeShadows    -- (written further down)
local bakeBehind         -- (written further down)
local function byDepth(a, b) return a.depth < b.depth end

-- A soft watercolour wash over the ground (sprites.groundWash: ochre and
-- sage glaze pools; tools/make_painted_ground.py wash()), fixed to
-- the world like the ground, so neighbouring tiles of the same ground still
-- differ the way a painted field does. One picture, repeating, drawn once
-- over the cached ground picture: it costs nothing per frame.
local washQuad
local function drawWash(x, y, size, sizeW)
  sizeW = sizeW or size
  local img = sprites.groundWash
  if not img or perf.off.softGround then return end
  -- one repeat covers washTiles diamonds across (32 screen units each)
  local scale = (sprites.groundWashTiles or 16) * 32 / img:getWidth()
  if not washQuad then washQuad = love.graphics.newQuad(0, 0, 1, 1, img:getDimensions()) end
  washQuad:setViewport(x / scale, y / scale, sizeW / scale, size / scale, img:getDimensions())
  -- multiplied, like a see-through glaze: white leaves the ground as it is
  love.graphics.setColor(1, 1, 1)
  love.graphics.setBlendMode("multiply", "premultiplied")
  love.graphics.draw(img, washQuad, x, y, 0, scale, scale)
  love.graphics.setBlendMode("alpha")
end

-- How long to spend on ground squares each frame, in seconds: for one that's
-- only being freshened, for one Thea is walking toward, and for one that shows
-- something she just did (digging, watering). Squares ahead get more (up to
-- hurried) when she's going too fast for them: a few slightly longer frames
-- instead of one long stop when bare ground comes into view.
pile.TIME = { fresh = 0.002, stale = 0.005, ahead = 0.004, urgent = 0.008, hurried = 0.016 }
pile.cost = 0.05              -- how long one square takes on this machine (measured as we go)
pile.vx, pile.vy = 0, 0       -- how far the view moves each frame, evened out over a few

-- How many frames until a square comes into view, the way the view is moving
-- now (gapX, gapY = how far outside it is on each side, x0 to y1): math.huge = it isn't coming
function pile.framesUntil(sq_x, sq_y, camX, camY, viewW, viewH)
  local function axis(from, low, high, v)            -- one direction at a time
    if from > high then return v > 0.05 and (from - high) / v or math.huge end
    if from + SQUARE < low then return v < -0.05 and (low - from - SQUARE) / -v or math.huge end
    return 0
  end
  return max(axis(sq_x, camX, camX + viewW, pile.vx), axis(sq_y, camY, camY + viewH, pile.vy))
end

-- Get ready to paint a square with its top-left inner corner at px, py of a canvas
function pile.aim(sq, res, canvas, px, py)
  local size = SQUARE * res
  love.graphics.push("all")
  love.graphics.setCanvas(canvas)
  love.graphics.origin()
  -- only this slot (and its border) is touched
  love.graphics.setScissor(px - PAD, py - PAD, size + 2 * PAD, size + 2 * PAD)
  love.graphics.setBlendMode("alpha")
  love.graphics.setColor(1, 1, 1)
  love.graphics.translate(px, py)
  love.graphics.scale(res)
  love.graphics.translate(-sq.i * SQUARE, -sq.j * SQUARE)
end

-- Paint one square, from the ground up. rest() is called between the parts:
-- it does nothing when the square is painted all at once.
local function paintSquare(sq, res, canvas, px, py, rest)
  local x, y = sq.i * SQUARE, sq.j * SQUARE
  pile.aim(sq, res, canvas, px, py)
  -- wipe it, then paint
  love.graphics.setBlendMode("replace")
  love.graphics.setColor(0, 0, 0, 0)
  love.graphics.rectangle("fill", x - PAD, y - PAD, SQUARE + 2 * PAD, SQUARE + 2 * PAD)
  love.graphics.setBlendMode("alpha")
  love.graphics.setColor(1, 1, 1)
  local area = { camX = x, camY = y, view = SQUARE }
  findVisible(area)
  drawGroundLayer(x, y, SQUARE, false)
  local shore = require("src.shore_painting")
  if shore.has(here) then shore.draw(here, x, y, SQUARE)       -- (a whole shore in one painting: no glaze over it)
  elseif not here.cave and not pile.snow then drawWash(x, y, SQUARE) end      -- (the glaze would turn snow green)
  if here.first then require("src.kerbs").draw(here, vis.c1, vis.c2, vis.r1, vis.r2) end     -- the streets' edges
  rest()
  -- the clumps and flowers, back to front, on top of the ground
  local plants = {}
  local function addPlant(wx, wy, fn) plants[#plants + 1] = { depth = wx + wy, x = wx, draw = fn } end
  addWildPlants(addPlant, area)
  rest()
  waterside.addPlants(addPlant, area)
  rest()
  require("src.rock_edges").add(addPlant, here, waterside.tile, vis.c1 - 2, vis.c2 + 2, vis.r1 - 2, vis.r2 + 2)
  if not here.indoors then require("src.ground_dress").add(addPlant, here, waterside.tile, vis.c1 - 3, vis.c2 + 3, vis.r1 - 3, vis.r2 + 3, x, y, SQUARE, rest) end
  -- (x settles ties, so two squares that share a piece never disagree about what's in front)
  table.sort(plants, function(a, b) if a.depth ~= b.depth then return a.depth < b.depth end return a.x < b.x end)
  rest()
  for _, p in ipairs(plants) do p.draw(); rest() end
  -- the woods' tree shadows (long ones reach in from trees outside the square)
  local wide = { camX = x - SHADOW_REACH, camY = y - SHADOW_REACH, view = SQUARE + 2 * SHADOW_REACH, inside = false }
  findVisible(wide)
  bakeTreeShadows(wide)
  rest()
  findVisible(area)
  world.drawMulch()         -- straw lying on the plots
  findVisible(wide)
  bakeBehind(x, y)          -- the woods and fence behind the farm (see bakeBehind)
  love.graphics.pop()
  sq.at, sq.stale = love.timer.getTime(), false
end
function pile.noRest() end
function pile.paintNow(sq, res)
  if pile.job and pile.job.sq == sq then
    if sq.blank and pile.job.res == res and pile.job.key == squareKey then      -- (begun already: just finish it)
      pile.work(math.huge)
      return
    end
    pile.job = nil
  end
  local px, py = slotCorner(sq.slot, res)
  sq.urgent, sq.blank = nil, nil
  paintSquare(sq, res, sq.canvas, px, py, pile.noRest)
end

-- A square being painted a bit at a time, on a spare picture. It's a
-- coroutine: a function that can stop half-way (rest) and carry on from the
-- same spot next frame. While it's stopped the game draws everything else, so
-- what the painting was using is put aside and brought back.
function pile.start_job(sq, res)
  local size = SQUARE * res + 2 * PAD
  if not pile.spare or pile.spare:getWidth() ~= size then
    if pile.spare then pile.spare:release() end
    pile.spare = love.graphics.newCanvas(size, size)
  end
  sq.urgent = nil
  pile.job = { sq = sq, here = here, key = squareKey, res = res, run = coroutine.create(function()
    paintSquare(sq, res, pile.spare, PAD, PAD, pile.pause)
  end) }
end
function pile.pause()
  if love.timer.getTime() < pile.stopAt then return end
  pile.flush()
  love.graphics.pop()
  local job = pile.job
  local names, pictures, lights, snow = pile.names, pile.pictures, pile.lights, pile.snow
  local c1, c2, r1, r2, x0, y0, x1, y1 = vis.c1, vis.c2, vis.r1, vis.r2, vis.x0, vis.y0, vis.x1, vis.y1
  coroutine.yield()
  pile.names, pile.pictures, pile.lights, pile.snow = names, pictures, lights, snow
  vis.c1, vis.c2, vis.r1, vis.r2, vis.x0, vis.y0, vis.x1, vis.y1 = c1, c2, r1, r2, x0, y0, x1, y1
  pile.aim(job.sq, job.res, pile.spare, PAD, PAD)
end
-- Carry on painting for up to "time" seconds. Returns true when the square is done.
function pile.work(time)
  local job = pile.job
  local began = love.timer.getTime()
  pile.stopAt = began + time
  pile.rest = pile.pause
  local ok, err = coroutine.resume(job.run)
  pile.rest = nil
  job.spent = (job.spent or 0) + love.timer.getTime() - began
  if not ok then error(err, 0) end
  if coroutine.status(job.run) ~= "dead" then return false end
  -- done: copy it into its place in the big picture
  local px, py = slotCorner(job.sq.slot, job.res)
  love.graphics.push("all")
  love.graphics.setCanvas(job.sq.canvas)
  love.graphics.origin()
  love.graphics.setShader()
  love.graphics.setScissor()
  love.graphics.setColor(1, 1, 1)
  love.graphics.setBlendMode("replace", "premultiplied")
  love.graphics.draw(pile.spare, px - PAD, py - PAD)
  love.graphics.pop()
  job.sq.blank = nil
  pile.cost = pile.cost + (job.spent - pile.cost) * 0.2
  pile.job = nil
  return true
end

-- Which squares a farm tile's picture can reach into (its diamond, plus the
-- soft edges, clumps and flowers drawn around it). Marks them to repaint now.
local function markAround(col, row)
  local sx, sy = iso.point((col - 1) * T, (row - 1) * T)
  local mi, mj = math.floor(sx / SQUARE), math.floor((sy + 8 - liftOf(col, row)) / SQUARE)
  for j = math.floor((sy - 96) / SQUARE), math.floor((sy + 64) / SQUARE) do
    for i = math.floor((sx - 64) / SQUARE), math.floor((sx + 64) / SQUARE) do
      local sq = squares[stills.squareKey(i, j)]
      if sq then
        if i == mi and j == mj then sq.urgent = 2 else sq.urgent = sq.urgent or 1 end     -- (2 = the tile's own square: painted first)
        if pile.job and pile.job.sq == sq then pile.job = nil end                         -- (half painted already: start over)
      end
    end
  end
end

local function dropSquare(key)
  local sq = squares[key]
  squares[key] = nil
  if pile.job and pile.job.sq == sq then pile.job = nil end
  table.insert(freeSlots, sq.slot)
end

-- A round room (the lighthouse, Hans 2026-12-22): a round stone floor and
-- round walls, the back half tall and the front half low so we can see in.
-- Drawn once into the room's floor picture, under everything standing.
-- r = the room's region; look = its data/interiors.lua entry.
local function drawRoundRoom(r, look)
  local inner = r.cols - 2                                 -- floor tiles across
  local deep = r.last - r.first - 1                        -- and deep
  local cx, cy = (1 + inner / 2) * T, (r.first + deep / 2) * T
  local rx, ry = inner * T / 2, deep * T / 2
  local N = 32
  local function at(i, up)
    local a = i / N * math.pi * 2
    local sx, sy = iso.point(cx + math.cos(a) * rx, cy + math.sin(a) * ry)
    return sx, sy - (up or 0)
  end
  local walls = look.walls or { "cream", "limestone", "driftwood" }
  local glass = look.glass and 0.45 or 1
  -- the floor: flagstones in rings round the middle
  local pts = {}
  for i = 0, N - 1 do local x, y = at(i); pts[#pts + 1] = x; pts[#pts + 1] = y end
  love.graphics.setColor(palette.get("limestone"))
  love.graphics.polygon("fill", pts)
  love.graphics.setColor(palette.get("driftwood", 0.6))
  love.graphics.setLineWidth(1)
  love.graphics.polygon("line", pts)
  for k = 1, 2 do
    local ring = {}
    for i = 0, N - 1 do
      local a = i / N * math.pi * 2
      local x, y = iso.point(cx + math.cos(a) * rx * k / 3, cy + math.sin(a) * ry * k / 3)
      ring[#ring + 1] = x; ring[#ring + 1] = y
    end
    love.graphics.polygon("line", ring)
  end
  -- the walls, a strip at a time: back strips (toward the top of the screen) tall
  for pass = 1, 2 do
    for i = 0, N - 1 do
      local a = (i + 0.5) / N * math.pi * 2
      local back = math.cos(a) + math.sin(a) < 0             -- (x + y smaller = further back)
      if (pass == 1) == back then
        local h = back and 40 or 6
        local x1, y1 = at(i); local x2, y2 = at(i + 1)
        local x3, y3 = at(i + 1, h); local x4, y4 = at(i, h)
        -- lit from the left: strips facing right-down are darker
        local shade = math.cos(a) > 0 and walls[3] or walls[2]
        love.graphics.setColor(palette.get(shade, glass))
        love.graphics.polygon("fill", x1, y1, x2, y2, x3, y3, x4, y4)
        love.graphics.setColor(palette.get(look.glass and walls[1] or "ink", 1))   -- (the cut top: see the town rooms' walls)
        love.graphics.line(x4, y4, x3, y3)                    -- the wall's top edge
        if look.glass and back and i % 4 == 0 then            -- the lamp room's window frames
          love.graphics.setColor(palette.get("fence_dark"))
          love.graphics.line(x1, y1, x4, y4)
        end
      end
    end
  end
  love.graphics.setColor(1, 1, 1)
end

local function drawGroundCached(ctx)
  -- (a phone draws the world at res 1, but its ground picture at 2: the soft
  -- ground tiles show their diamond edges when painted at 1)
  local res = ctx.groundRes or ctx.res or 1
  plantsBaked = false
  if ctx.inside then
    -- a room's floor never moves: drawn once, whole, into a picture
    -- (tile by tile it cost as much as half the town)
    local h = map.regions[indoorName]
    forgetOldRooms(indoorName)
    bakeArea("room:" .. indoorName .. ":floor", farm.version, 0, (h.first - 1) * T, h.cols * T, h.last * T + 12, 48, 1, function()
      if h.look and h.look.round then drawRoundRoom(h, h.look); return end
      local r1, r2, c1, c2 = vis.r1, vis.r2, vis.c1, vis.c2
      vis.r1, vis.r2, vis.c1, vis.c2 = h.first, h.last, 1, h.cols
      drawGroundLayer(-100000, -100000, 200000, ctx.inside, 200000)
      vis.r1, vis.r2, vis.c1, vis.c2 = r1, r2, c1, c2
      -- the boathouse slip: one run of the bay's own water between the planks
      -- (the same colour as the lake outside, no edges between tiles, so it
      -- reads as the lake coming in). The gap in the front wall (the last
      -- row) is half see-through, so it fades into the lake outside.
      for row = h.first, h.last do
        for col = 1, h.cols do
          -- (the gap in the front wall, the last row, is left to the lake
          -- outside: a second coat there made a pale square, Hans 2026-12-23)
          if map.letter(col, row) == "~" and row < h.last then
            local fade = 1
            local x, y = (col - 1) * T, (row - 1) * T
            local ax, ay = iso.point(x, y); local bx, by = iso.point(x + T, y)
            local cx, cy = iso.point(x + T, y + T + 1); local dx, dy = iso.point(x, y + T + 1)
            love.graphics.setColor(palette.get("lake", fade))
            love.graphics.polygon("fill", ax, ay, bx, by, cx, cy, dx, dy)
            love.graphics.setColor(palette.get("cream", 0.6 * fade))
            local mx, my = iso.point(x + 12, y + 12)
            love.graphics.line(mx - 5, my, mx - 1, my - 1, mx + 4, my)     -- a ripple
            -- depth (Hans 2026-12-23: "show some depth between the indoor dock
            -- and water"): the water sits below the boards, so the walkway's
            -- edge shows its plank side (a shadow band on the water looked wrong, Hans)
            if map.letter(col + 1, row) ~= "~" then
              local function at(wx, wy, down) local px, py = iso.point(wx, wy); return px, py + (down or 0) end
              local e1x, e1y = at(x + T, y); local e2x, e2y = at(x + T, y + T + 1)
              love.graphics.setColor(palette.get("fence_dark"))           -- the boards' side, dipping to the water
              love.graphics.polygon("fill", e1x, e1y, e2x, e2y, e2x - 2, e2y + 3, e1x - 2, e1y + 3)
              love.graphics.setColor(palette.get("ink", 0.6))
              love.graphics.line(e1x - 2, e1y + 3, e2x - 2, e2y + 3)
            end
          end
        end
      end
      -- the boathouse stands out over the bay on stilts (Hans 2026-12-23:
      -- "maybe we need stilts"): posts under its front edge, into the water
      if h.look and h.look.slip then
        local function post(wx, wy)
          local px, py = iso.point(wx, wy)
          love.graphics.setColor(palette.get("fence_dark"))
          love.graphics.rectangle("fill", px - 1.5, py, 3, 9)
          love.graphics.setColor(palette.get("ink", 0.7))
          love.graphics.line(px - 1.5, py, px - 1.5, py + 9)
          love.graphics.setColor(palette.get("cream", 0.55))
          love.graphics.line(px - 4, py + 9.5, px + 4, py + 9.5)       -- where it meets the water
        end
        for _, p in ipairs(require("src.boathouse_view").posts(h)) do post(p[1], p[2]) end
      end
      love.graphics.setColor(1, 1, 1)
    end)
    return
  end
  -- a new place or season (snow!), or other settings: start again
  -- (the speed tests that change what's baked into the squares count too)
  -- (the text is only put together again when one of its parts changed)
  local off = perf.off
  local key = squareKey
  if squareFor.here ~= here or squareFor.res ~= res or squareFor.off ~= off or squareFor.season ~= day.look() then
    squareFor.here, squareFor.res, squareFor.off, squareFor.season = here, res, off, day.look()
    key = tostring(here) .. "|" .. res .. "|" .. tostring(off.softGround) .. tostring(off.forest)
    .. tostring(off.shadows) .. tostring(off.plants) .. tostring(off.shrubs)
    .. squareFor.season
  end
  if key ~= squareKey then
    for k in pairs(squares) do dropSquare(k) end
    squareKey = key
    squaresVersion = squaresVersion + 1
  end
  if sqAtlasRes ~= res then       -- (first time, or another sharpness)
    if sqAtlas then sqAtlas:release() end
    sqAtlas = love.graphics.newCanvas(2048, 2048)    -- room for 7 x 7 slots at sharpness 2
    sqAtlas:setFilter("linear", "linear")
    sqAtlasRes, freeSlots, slotQuads = res, {}, {}
    for slot = SLOTS * SLOTS, 1, -1 do
      freeSlots[#freeSlots + 1] = slot
      local qx, qy = slotCorner(slot, res)
      slotQuads[slot] = love.graphics.newQuad(qx, qy, SQUARE * res, SQUARE * res, 2048, 2048)
    end
  end
  -- what changed on the farm since last frame
  if farm.changes.all then
    for _, sq in pairs(squares) do sq.stale = true end
  end
  for _, c in ipairs(farm.changes) do markAround(c[1], c[2]) end
  farm.clearChanges()

  local now = love.timer.getTime()
  local viewW = ctx.viewW or ctx.view       -- (wider than tall on a phone held sideways)
  local i1, i2 = math.floor(ctx.camX / SQUARE), math.floor((ctx.camX + viewW) / SQUARE)
  local j1, j2 = math.floor(ctx.camY / SQUARE), math.floor((ctx.camY + ctx.view) / SQUARE)
  local a1, a2, b1, b2 = i1, i2, j1, j2
  -- stepped back on a wide phone, the view alone nearly fills the atlas: then
  -- look less far ahead (or not at all), or squares would be dropped and
  -- repainted every frame
  for _, far in ipairs(pile.AHEAD) do
    local c1, c2 = math.floor((ctx.camX - far) / SQUARE), math.floor((ctx.camX + viewW + far) / SQUARE)
    local d1, d2 = math.floor((ctx.camY - far) / SQUARE), math.floor((ctx.camY + ctx.view + far) / SQUARE)
    if (c2 - c1 + 1) * (d2 - d1 + 1) <= SLOTS * SLOTS then a1, a2, b1, b2 = c1, c2, d1, d2; break end
  end
  -- how far a square is from the middle of the view
  local midX, midY = ctx.camX + viewW / 2, ctx.camY + ctx.view / 2
  local function away(i, j)
    return max(math.abs((i + 0.5) * SQUARE - midX) - viewW / 2, math.abs((j + 0.5) * SQUARE - midY) - ctx.view / 2)
  end
  local function make(i, j)
    if #freeSlots == 0 then
      -- all slots in use: give up the farthest square that isn't in view
      local oldKey, oldAway
      for k, sq in pairs(squares) do
        local inView = sq.i >= i1 and sq.i <= i2 and sq.j >= j1 and sq.j <= j2
        local d = away(sq.i, sq.j)
        if not inView and (not oldAway or d > oldAway) then oldKey, oldAway = k, d end
      end
      if not oldKey then return nil end
      dropSquare(oldKey)
    end
    -- blank = its slot still holds an older picture: not to be shown yet
    local sq = { canvas = sqAtlas, slot = table.remove(freeSlots), i = i, j = j, at = now, blank = true }
    squares[stills.squareKey(i, j)] = sq
    return sq
  end
  world.busy = nil                           -- (what the slow-moment log says: src/slow_log.lua)
  local rushed
  -- (a jump, like coming through a door, isn't a speed)
  local movedX, movedY = ctx.camX - (pile.camX or ctx.camX), ctx.camY - (pile.camY or ctx.camY)
  pile.camX, pile.camY = ctx.camX, ctx.camY
  if math.abs(movedX) + math.abs(movedY) > 32 then movedX, movedY = 0, 0 end
  pile.vx, pile.vy = pile.vx + (movedX - pile.vx) * 0.15, pile.vy + (movedY - pile.vy) * 0.15
  -- 1. squares in view that have no picture yet are painted now
  for j = j1, j2 do
    for i = i1, i2 do
      local sq = squares[stills.squareKey(i, j)] or make(i, j)
      if sq and sq.blank then pile.paintNow(sq, res); rushed = true end
    end
  end
  -- 2. a few milliseconds a frame for the others: first what Thea just
  --    changed, then squares just outside the view (the nearest first, so
  --    they're ready before she gets there), then the oldest one due a repaint
  if pile.job and (pile.job.key ~= squareKey or pile.job.res ~= res) then pile.job = nil end
  local job = pile.job
  if not job or job.kind ~= "urgent" then
    local best, kind, score = nil, nil, 0
    for j = b1, b2 do
      for i = a1, a2 do
        local sq = squares[stills.squareKey(i, j)]
        local n, what
        if sq and sq.urgent and not sq.blank then n, what = 2e6 + sq.urgent, "urgent"
        elseif not sq or sq.blank then       -- (what she'll reach first, then the nearest)
          n, what = 1e6 - 100 * math.min(5000, pile.framesUntil(i * SQUARE, j * SQUARE, ctx.camX, ctx.camY, viewW, ctx.view)) - away(i, j), "ahead"
        elseif sq.stale then n, what = 2e5 - away(i, j), "stale"           -- (rain, frost: nearest first)
        elseif now - sq.at > REFRESH then n, what = now - sq.at, "fresh" end
        if n and n > score and not (job and job.sq == sq and sq) then best, kind, score = sq or { i, j }, what, n end
      end
    end
    -- (one that's under way is only put aside for something more pressing)
    if best and (not job or kind == "urgent" or kind == "ahead" and job.kind == "fresh") then
      if not best.slot then best = make(best[1], best[2]) end
      if best then pile.start_job(best, res); pile.job.kind = kind end
    end
  end
  if pile.job then
    world.busy = "painting ground (" .. pile.job.kind .. ")"
    local time = pile.TIME[pile.job.kind]
    if pile.job.kind == "ahead" then
      -- enough each frame to have every square done by the time it's needed
      local missing, last = 0, 1
      for j = b1, b2 do
        for i = a1, a2 do
          local sq = squares[stills.squareKey(i, j)]
          if not sq or sq.blank then
            local frames = pile.framesUntil(i * SQUARE, j * SQUARE, ctx.camX, ctx.camY, viewW, ctx.view)
            if frames < math.huge then
              local left = sq and pile.job.sq == sq and max(0.2 * pile.cost, pile.cost - (pile.job.spent or 0)) or pile.cost
              missing = missing + left
              time = max(time, left / max(1, frames))
              last = max(last, frames)
            end
          end
        end
      end
      time = math.min(max(time, missing / last * 1.2), pile.TIME.hurried)
    end
    pile.work(time)
  end
  if rushed then world.busy = "painting ground in a hurry" end
  findVisible(ctx)
  -- 3. squares far from the view are let go
  --    (only looked at when the view has moved on to other squares)
  if squareFor.a1 ~= a1 or squareFor.a2 ~= a2 or squareFor.b1 ~= b1 or squareFor.b2 ~= b2 then
    squareFor.a1, squareFor.a2, squareFor.b1, squareFor.b2 = a1, a2, b1, b2
    for k, sq in pairs(squares) do
      if sq.i < a1 - 1 or sq.i > a2 + 1 or sq.j < b1 - 1 or sq.j > b2 + 1 then dropSquare(k) end
    end
  end
  -- 4. draw the squares in view
  plantsBaked = true
  love.graphics.setColor(1, 1, 1)
  love.graphics.setBlendMode("alpha", "premultiplied")
  for j = j1, j2 do
    for i = i1, i2 do
      local sq = squares[stills.squareKey(i, j)]
      if sq then love.graphics.draw(sqAtlas, slotQuads[sq.slot], sq.i * SQUARE, sq.j * SQUARE, 0, 1 / res, 1 / res) end
    end
  end
  love.graphics.setBlendMode("alpha")
end

-- Something tall standing in front of Thea fades so she can be seen behind
-- it (Hans, 2026-12-05). sx, sy = where its base is on screen; depth = its
-- iso depth; w, h = roughly how wide and tall it is on screen.
-- Returns the alpha to draw it with.
local drawFarmhouse       -- (below, with the furniture)
local drawPorchRail      -- (below: the porch railing alone, over Thea)
local farmhouseBox        -- the farmhouse picture's screen box { x, y, w, h } (set as it's drawn)
--
-- Soft circle (Hans, 2026-12-09: the whole tree going see-through looked
-- jagged): only a round patch around Thea fades, soft at its edge, and the
-- rest stays solid. A tiny shader does that, pixel by pixel (FADE_CODE). If a
-- device can't run it, the old way is used: the whole thing at 0.4.
local FADE_INNER, FADE_SOFT, FADE_MIN = 26, 30, 0.3   -- screen units; how see-through at the middle
-- A tall U, not a circle (Hans, 2026-12-10: show more of Thea's top): above
-- her middle the clear patch keeps its width for FADE_UP more units
local FADE_UP = 34
local FADE_CODE = [[
uniform vec2 centre;      // Thea's middle, in canvas pixels
uniform float inner;      // most see-through inside this distance...
uniform float soft;       // ...back to solid over this much more
uniform float least;      // how solid it is at the middle
uniform float premul;     // 1 for baked pictures (colours already times alpha)
uniform float up;         // the U's straight sides reach this far above the middle
vec4 effect(vec4 colour, Image tex, vec2 tc, vec2 pc) {
  vec4 c = Texel(tex, tc) * colour;
  vec2 d = pc - centre;
  if (d.y < 0.0) d.y = min(0.0, d.y + up);    // (above her: measured from a straight line up)
  float k = mix(least, 1.0, smoothstep(inner, inner + soft, length(d)));
  c.a = c.a * k;
  c.rgb = c.rgb * mix(1.0, k, premul);
  return c;
}
]]
local fadeShader, fadeTried, fadeOn = nil, false, false
-- Called once a frame by world.draw: where Thea is on the canvas
local function setFadeCentre(camX, camY, scale)
  if not fadeTried then
    fadeTried = true
    local ok, shader = pcall(love.graphics.newShader, FADE_CODE)
    if ok then fadeShader = shader end
  end
  if not fadeShader then return end
  local px, py = iso.point(player.x, player.y)
  py = py - iso.liftAt(player.x, player.y) - 20          -- her middle, not her feet
  fadeShader:send("centre", { (px - camX) * scale, (py - camY) * scale })
  fadeShader:send("inner", FADE_INNER * scale)
  fadeShader:send("soft", FADE_SOFT * scale)
  fadeShader:send("up", FADE_UP * scale)
  fadeShader:send("least", FADE_MIN)
end

local function seeThrough(sx, sy, depth, w, h)
  if stills.listening then stills.tall(sx, sy, depth, w, h); return 1 end   -- (being recorded: src/stills.lua)
  if depth <= iso.depth(player.x, player.y) then return 1 end   -- it's behind her
  local px, py = iso.point(player.x, player.y)
  -- something tall in front of her, overlapping her picture: draw her ghost on top
  -- afterwards (world.draw, player.drawGhost)
  if math.abs(px - sx) < w / 2 and py > sy - h and py - 40 < sy then player.covered = true end
  if fadeShader and not perf.off.fade then
    -- anything the soft circle can reach (it stays solid away from her)
    local reach = FADE_INNER + FADE_SOFT
    if math.abs(px - sx) < w / 2 + reach and py - 20 > sy - h - reach and py - 20 < sy + reach then
      love.graphics.setShader(fadeShader)
      fadeOn = true            -- (world.draw turns it off after this thing)
    end
    return 1
  end
  local overlaps = math.abs(px - sx) < w / 2 + 6 and py > sy - h and py - 40 < sy
  return overlaps and 0.4 or 1
end

-- Must this tall thing be drawn see-through right now? box = what it gave
-- seeThrough: sx, sy, depth, w, h. (Asked for every tall thing each frame.)
function stills.near(box)
  if box[3] <= stills.depth then return false end
  local reach = FADE_INNER + FADE_SOFT
  local sx, sy = box[1], box[2]
  return math.abs(stills.px - sx) < box[4] / 2 + reach and stills.py - 20 > sy - box[5] - reach and stills.py - 20 < sy + reach
end
function stills.after()
  if fadeOn then love.graphics.setShader(); fadeOn = false end
end

-- Every forest tree around a place, worked out once per place and kept:
-- the woods never change, and checking each tile every frame was slow on
-- the handheld. Each tree: { col, row, wx, wy, n }.
local forestCache = {}
local function forestTrees()
  local list = forestCache[here]
  if list then return list end
  list = {}
  if here.cave then forestCache[here] = list; return list end      -- (no woods underground)
  local F = ringOf(here)
  -- (by a lake the ground is drawn 12 tiles further, drawGroundLayer, so the
  -- woods on the right go as far: the wide view would show a bare field)
  local right = here.cols + F + (here.shore and 12 or 0)
  for row = here.first - F, here.last + F do
    for col = 1 - F, right do
      local n = hash(col, row)
      -- not inside the farm, not hard against the fence, and only some tiles
      local nearFence = col >= 0 and col <= here.cols + 1 and row >= here.first - 1 and row <= here.last + 1
      -- (no trees on the road out, or right beside it)
      local onRoad = map.clearOfTrees(col, row)
      local lake = (here.shore and row > here.last - 1) or lakeAt(col, row) or lakeAt(col, row + 1)
      -- a tree just in front of the river (below or right of it) would hide
      -- it under its crown: leave its near bank open
      for _, d in ipairs({ { 1, 0 }, { 2, 0 }, { 0, 1 }, { 0, 2 }, { 1, 1 }, { 2, 1 }, { 1, 2 } }) do
        if waterside.river(col - d[1], row - d[2]) then lake = true end
      end
      -- (a crown is about four tiles tall straight up the screen)
      for d = 3, 5 do
        if waterside.river(col - d, row - d) or waterside.river(col - d, row - d + 1) then lake = true end
      end
      -- Sizes vary (Hans, 2026-12-08: "much larger, of varied sizes"):
      -- younger trees at the wood's edge, old giants deeper in. out = how
      -- many tiles from the place's edge. The big ones stand further apart.
      local out = math.max(1 - col, col - here.cols, here.first - row, row - here.last)
      local scale = 1.2 + 0.16 * math.min(out, 6) + (n % 9) * 0.07     -- about 1.4 to 2.7
      if n % 23 == 0 then scale = scale + 0.5 end                        -- now and then a giant
      -- the woods on the right and below stand in front of the place on
      -- screen, and tall crowns there would hide Thea: keep them smaller
      if col > here.cols or row > here.last then scale = 0.95 + 0.06 * math.min(out, 6) + (n % 5) * 0.05 end
      local room = out >= 3 and n % 5 < 1 or out < 3 and n % 5 < 2       -- fewer, bigger trees deeper in
      if not inFarm(col, row) and not nearFence and not onRoad and not lake and room then
        list[#list + 1] = { col = col, row = row, n = n, scale = scale,
          wx = (col - 0.5) * T + (n % 7) - 3, wy = (row - 0.5) * T + (n % 5) - 2 }
      end
    end
  end
  forestCache[here] = list
  return list
end

-- Where the forest trees on screen stand (for their shadows)
local function forestSpots(ctx)
  local spots = {}         -- (soft = fainter: many of them overlap in the woods)
  for _, t in ipairs(forestTrees()) do
    if t.row >= vis.r1 and t.row <= vis.r2 and t.col >= vis.c1 and t.col <= vis.c2 then
      local sx, sy = iso.point(t.wx, t.wy)
      if onScreen(sx, sy, ctx.camX, ctx.camY, ctx.view, 60, ctx.viewW) then
        spots[#spots + 1] = { x = t.wx, y = t.wy, height = 100 * t.scale, r = 18 * t.scale, soft = 0.4 }
      end
    end
  end
  -- the wild trees inside a neighbour's farm or a wild area
  for row = math.max(here.first, vis.r1), math.min(here.last, vis.r2) do
    for col = math.max(1, vis.c1), math.min(here.cols, vis.c2) do
      if map.letter(col, row) == "t" then
        local wx, wy = (col - 0.5) * T, (row - 0.5) * T
        local sx, sy = iso.point(wx, wy)
        if onScreen(sx, sy, ctx.camX, ctx.camY, ctx.view, 60, ctx.viewW) then
          table.insert(spots, { x = wx, y = wy, height = 60, r = 12 })
        end
      end
    end
  end
  return spots
end

-- Forest trees on the screen right now, added to the standing list
local treeKinds = require("data.trees")
local market = require("src.market")
local deterrents = require("src.deterrents")
local crops = require("data.crops")
local FOREST_KINDS = { "P", "M", "P", "Y", "M", "O" }
local treeArt = require("data.tree_art")
local villageData = require("data.village")
local placesData = require("data.places")

-- The picture for a tree: its sheet and frame. letter = its kind on the map;
-- forestN = a number for a tree in the woods (picks a species from the mix).
local function treePicture(letter, season, forestN)
  if treeArt.art == "native" then
    local row = forestN and treeArt.forest[forestN % #treeArt.forest + 1] or treeArt.rows[letter]
    return sprites.nativeTreesImage, sprites.nativeTrees[row][season]
  end
  if forestN then letter = FOREST_KINDS[forestN % #FOREST_KINDS + 1] end
  return sprites.treesImage, sprites.trees[treeKinds[letter].frames[season]]
end
-- Gemini's painted trees (data/painted.lua). Draws one with its foot at
-- (sx, sy) and returns true, or returns false if painted trees aren't loaded
-- so the caller draws the old picture. On windy days the crown flips between
-- its two pictures about once a second (chunky, on purpose); n staggers them.
local SEASON_KEYS = { "spring", "summer", "autumn", "winter" }
-- fruit = true: it has something to pick (only the pawpaw shows it).
local function drawPaintedTree(letter, season, forestN, sx, sy, n, scale, still, fruit)
  local kind = forestN and treeArt.paintedForest[forestN % #treeArt.paintedForest + 1]
    or treeArt.painted[letter]
  if not kind then return false end
  local key = SEASON_KEYS[season]
  local own = treeArt.own[kind]
  if own then
    if key == "winter" then
      if sprites.drawPainted("base.trees_bare", kind, 0, sx, sy, false, scale) then return true end
      return sprites.drawPainted("base.trees_winter", "bare", 0, sx, sy, false, (scale or 1) * own.winter)
    end
    return sprites.drawPainted(own.sheet, fruit and own.fruit or own[key] or own.leaves, 0, sx, sy, false, scale)
  end
  if stills.listening and weather.today and weather.today.wind and not still then stills.refuse(); return true end   -- it sways
  if kind == "willow" then
    -- (its picture for the time of year is copied over this one: data/painted.lua "looks";
    -- on windy days it flips between its still and windy rows about once a second)
    local windy = weather.today and weather.today.wind and not still
    local swing = windy and math.floor(love.timer.getTime() + (n or 0) * 0.37) % 2 == 1
    return sprites.drawPainted("base.willow", swing and "willow_wind" or "willow", 0, sx, sy, false, (scale or 1) * 1.2)
  end
  -- the white pine keeps its needles; in winter it uses the snowy conifer
  if kind == "pine" and key ~= "winter" then
    local windy = weather.today and weather.today.wind and not still
    local swing = windy and math.floor(love.timer.getTime() + (n or 0) * 0.37) % 2 == 1
    return sprites.drawPainted("base.white_pine", swing and "pine_wind" or "pine", 0, sx, sy, false, (scale or 1) * 1.2)
  end
  local sheet, pose = "base.trees_summer", kind
  -- (in early spring the just-opening trees lie where the autumn ones do: data/painted.lua "looks")
  if (key == "autumn" or day.look() == "early") and not treeArt.evergreen[kind] then sheet = "base.trees_autumn"
  elseif key == "winter" then sheet, pose = "base.trees_winter", treeArt.evergreen[kind] and "snowy" or "bare"
    if pose == "bare" and sprites.drawPainted("base.trees_bare", kind, 0, sx, sy, false, scale) then return true end
  end
  local windy = weather.today and weather.today.wind
  -- time 0 = the still picture; on windy days a clock that steps the pose
  local time = (windy and not still) and (love.timer.getTime() + (n or 0) * 0.37) or 0
  return sprites.drawPainted(sheet, pose, time, sx, sy, false, scale)
end

-- The woods above and to the left of a place stand behind everything in it
-- on screen, so they are painted into the cached ground picture once
-- (bakeBehind) instead of being drawn one by one every frame. Each separate
-- picture drawn costs phones' browsers a lot (Hans, 2026-12-10). They don't
-- sway in the wind; the woods in front (right and below) still do.
local function treeBehind(t)
  return (t.row < here.first and t.col <= here.cols) or (t.col < 1 and t.row <= here.last)
end

local function addForest(add, ctx, frame)
  -- (a big tree's crown reaches far up the screen, so trees a few tiles
  -- below the view are checked too, or they'd pop in at the bottom edge)
  local bottom = ctx.camY + ctx.view
  local right = ctx.camX + (ctx.viewW or ctx.view)
  for _, t in ipairs(forestTrees()) do
    if t.row >= vis.r1 and t.row <= vis.r2 + 6 and t.col >= vis.c1 and t.col <= vis.c2 + 6
       and not (plantsBaked and treeBehind(t)) then
      local wx, wy, n, k = t.wx, t.wy, t.n, t.scale
      local sx, sy = iso.point(wx, wy)
      if onScreen(sx, sy, ctx.camX, ctx.camY, ctx.view, 30 * k, ctx.viewW) or
         (sy > bottom and sy - 120 * k <= bottom and sx + 30 * k >= ctx.camX and sx - 30 * k <= right) then
        -- a mixed wood: maples, cedars, oaks and birches
        add(wx, wy, function()
          love.graphics.setColor(1, 1, 1, seeThrough(sx, sy + 4, wx + wy, 70 * k, 120 * k))
          if not drawPaintedTree(nil, frame, n, sx, sy + 3, n, k) then
            local image, quad = treePicture(nil, frame, n)
            stills.sprite(image, quad, math.floor(sx), math.floor(sy) + 4, 0, k, k, 24, 72)
          end
        end)
      end
    end
  end
end

-- ------------------------------------------------------------ the cursor
-- Four small corner marks around a box (thin, so they don't shout)
local function drawBrackets(x, y, w, h, colour, alpha)
  local L = 5   -- length of each bracket arm
  local function corners(ox, oy)
    love.graphics.rectangle("fill", x + ox, y + oy, L, 1)                  -- top left
    love.graphics.rectangle("fill", x + ox, y + oy, 1, L)
    love.graphics.rectangle("fill", x + w - L + ox, y + oy, L, 1)          -- top right
    love.graphics.rectangle("fill", x + w - 1 + ox, y + oy, 1, L)
    love.graphics.rectangle("fill", x + ox, y + h - 1 + oy, L, 1)          -- bottom left
    love.graphics.rectangle("fill", x + ox, y + h - L + oy, 1, L)
    love.graphics.rectangle("fill", x + w - L + ox, y + h - 1 + oy, L, 1)  -- bottom right
    love.graphics.rectangle("fill", x + w - 1 + ox, y + h - L + oy, 1, L)
  end
  love.graphics.setColor(palette.get("ink", alpha * 0.5))   -- a dark edge so it shows on any ground
  corners(1, 1)
  love.graphics.setColor(palette.get(colour, alpha))
  corners(0, 0)
end

-- The cursor glides from tile to tile instead of jumping, and fades in when
-- it lands somewhere new (cursor.x, cursor.y: its tile's corner, in world pixels)
local cursor = { x = nil, y = nil, fade = 0, lift = 0 }
local CURSOR_KINDS = { rack = true, tree = true, plot = true, well = true, bed = true, pickup = true, stove = true,
                       place = true, hotel = true, deterrent = true, mailbox = true, stand = true,
                       stakes = true, repair = true, clutter = true, plant = true }
local function drawCursor(target, inside)
  local dt = math.min(love.timer.getDelta(), 0.05)
  if target.kind == "raccoon" or target.kind == "critter" then
    -- small brackets stand up around the animal
    cursor.x = nil
    local who = target.animal or raccoon
    iso.standAt(who.x, who.y, function()
      local x, y = math.floor(who.x), math.floor(who.y)
      drawBrackets(x - 12, y - 18, 24, 22, target.kind == "raccoon" and "apple" or "wheat_light", 0.8)
    end)
    return
  end
  if not target.col or not (CURSOR_KINDS[target.kind] or not inside) then cursor.x = nil; return end
  local tx, ty = (target.col - 1) * T, (target.row - 1) * T
  local lift = liftOf(target.col, target.row)
  if not cursor.x or math.abs(cursor.x - tx) + math.abs(cursor.y - ty) > T * 3 then
    cursor.x, cursor.y, cursor.lift, cursor.fade = tx, ty, lift, 0     -- far away: start there
  end
  local k = math.min(1, dt * 18)                  -- glide most of the way in a few frames
  cursor.x = cursor.x + (tx - cursor.x) * k
  cursor.y = cursor.y + (ty - cursor.y) * k
  cursor.lift = cursor.lift + (lift - cursor.lift) * k
  cursor.fade = math.min(1, cursor.fade + dt * 6)
  local active = CURSOR_KINDS[target.kind] and target.label ~= nil
  local alpha = (active and 0.75 or 0.3) * cursor.fade
  love.graphics.push()
  love.graphics.translate(0, -math.floor(cursor.lift + 0.5))
  iso.flat(function()
    local x, y = math.floor(cursor.x + 0.5), math.floor(cursor.y + 0.5)
    drawBrackets(x + 1, y + 1, T - 2, T - 2, active and "cream" or "sand_light", alpha)
  end)
  love.graphics.pop()
end

-- ------------------------------------------------------------ standing things
-- Trees shake for a moment when the axe hits them: shaking["col,row"] = time left
local shaking = {}
function world.shakeTree(col, row, felled)
  shaking[col .. "," .. row] = felled and 0 or 0.35
end

local HOUSE_ISO_ORIGIN = { 65, 50 }   -- keep in step with tools/make_sprites.py
local wellTile = map.find("w")[1]
local bedTile = map.find("B")[1]

-- A picture that stands on tile (col, row). It's drawn the old way, with its
-- bottom edge at the bottom of the tile; iso stands it on the tile's middle.
local function onTile(list, col, row, image, quad, height, alpha)
  local footX, footY = (col - 0.5) * T, row * T
  local wx, wy = (col - 0.5) * T, (row - 0.5) * T
  if list.here and not list.here(wy) then return end
  table.insert(list, { depth = iso.depth(wx, wy), draw = function()
    iso.standAt(footX, footY - 4, function()
      love.graphics.setColor(1, 1, 1, alpha or 1)
      if quad then love.graphics.draw(image, quad, footX - 12, footY - height)
      else love.graphics.draw(image, footX - 12, footY - height) end
    end, wx, wy)
  end })
end

-- ------------------------------------------------------------ simple 3D boxes
-- A box standing on the ground: world rectangle x0..x1, y0..y1, h screen
-- pixels tall, lifted off the ground by lift. Only the top and the two sides
-- that face us (south and east) are drawn. Colours are palette names.
local boxAlpha = 1   -- set below 1 to draw see-through boxes (a building Thea is behind)
local function box(x0, y0, x1, y1, h, lift, top, south, east)
  if stills.listening then stills.refuse(); return end    -- (src/stills.lua: drawn every frame)
  local function pt(x, y, up)
    local sx, sy = iso.point(x, y)
    return sx, sy - (lift or 0) - (up or 0)
  end
  local ax, ay = pt(x0, y0, h)
  local bx, by = pt(x1, y0, 0); local bxu, byu = pt(x1, y0, h)
  local cx, cy = pt(x1, y1, 0); local cxu, cyu = pt(x1, y1, h)
  local dx, dy = pt(x0, y1, 0); local dxu, dyu = pt(x0, y1, h)
  love.graphics.setColor(palette.get(south, boxAlpha))
  love.graphics.polygon("fill", dx, dy, cx, cy, cxu, cyu, dxu, dyu)
  love.graphics.setColor(palette.get(east, boxAlpha))
  love.graphics.polygon("fill", cx, cy, bx, by, bxu, byu, cxu, cyu)
  love.graphics.setColor(palette.get(top, boxAlpha))
  love.graphics.polygon("fill", ax, ay, bxu, byu, cxu, cyu, dxu, dyu)
  love.graphics.setColor(palette.get("ink", 0.8 * boxAlpha))
  love.graphics.setLineWidth(1)
  love.graphics.polygon("line", ax, ay, bxu, byu, bx, by, cx, cy, dx, dy, dxu, dyu)
end

-- A fence tile: a post in the middle, and rails reaching toward each
-- neighbouring fence tile (they meet the neighbour's rails halfway)
-- One fence tile: a post, with two rails toward each neighbouring fence tile.
-- mask says which neighbours are fence (1 = east, 2 = west, 4 = south, 8 = north).
local FENCE_DIRS = { { 1, 0, 1 }, { -1, 0, 2 }, { 0, 1, 4 }, { 0, -1, 8 } }
local function drawFenceBoxes(cx, cy, mask)
  for _, d in ipairs(FENCE_DIRS) do
    if mask % (d[3] * 2) >= d[3] then
      local x0, x1 = math.min(cx, cx + d[1] * 12), math.max(cx, cx + d[1] * 12)
      local y0, y1 = math.min(cy, cy + d[2] * 12), math.max(cy, cy + d[2] * 12)
      if d[1] == 0 then x0, x1 = cx - 1, cx + 1 else y0, y1 = cy - 1, cy + 1 end
      box(x0, y0, x1, y1, 2, 4, "fence_light", "fence", "fence_dark")
      box(x0, y0, x1, y1, 2, 10, "fence_light", "fence", "fence_dark")
    end
  end
  box(cx - 2, cy - 2, cx + 2, cy + 2, 15, 0, "fence_light", "fence", "fence_dark")
end

-- The fence is drawn from 16 ready-made pictures, one for each mix of
-- neighbours, painted once into fenceAtlas: building each post from boxes
-- every frame (about 900 shapes) was slow on the handheld.
local FENCE_W, FENCE_H, FENCE_OX, FENCE_OY = 48, 48, 24, 32   -- picture size; where the tile's middle sits
local fenceAtlas, fenceQuads, fenceRes
local function makeFenceAtlas(res)
  fenceAtlas = love.graphics.newCanvas(16 * FENCE_W * res, FENCE_H * res)
  fenceAtlas:setFilter("linear", "linear")
  fenceQuads, fenceRes = {}, res
  local mx, my = iso.point(T / 2, T / 2)          -- the middle of a tile at (0, 0), on screen
  love.graphics.push("all")
  love.graphics.setCanvas(fenceAtlas)
  love.graphics.clear(0, 0, 0, 0)
  love.graphics.origin()
  love.graphics.scale(res)
  for mask = 0, 15 do
    love.graphics.push()
    love.graphics.translate(mask * FENCE_W + FENCE_OX - mx, FENCE_OY - my)
    if sprites.fenceSpan then
      -- Gemini's span: each tile draws the spans to its east and south
      -- neighbours (the north and west ones draw theirs), mirrored for east.
      -- A fence tile with no neighbours at all is just a post.
      local base = paintedData.fenceSpan.base
      love.graphics.setColor(1, 1, 1)
      if mask % 8 >= 4 then love.graphics.draw(sprites.fenceSpan, mx, my, 0, 0.5, 0.5, base[1], base[2]) end
      if mask % 2 == 1 then love.graphics.draw(sprites.fenceSpan, mx, my, 0, -0.5, 0.5, base[1], base[2]) end
      if mask == 0 then drawFenceBoxes(T / 2, T / 2, 0) end
    else
      drawFenceBoxes(T / 2, T / 2, mask)
    end
    love.graphics.pop()
    fenceQuads[mask] = love.graphics.newQuad(mask * FENCE_W * res, 0, FENCE_W * res, FENCE_H * res,
      fenceAtlas:getDimensions())
  end
  love.graphics.pop()
  -- Turn the canvas into a plain picture with ordinary see-through edges,
  -- so the fence draws with the normal blend mode. Switching blend modes for
  -- every fence tile split the drawing into ~100 small batches a frame,
  -- which phones' browsers are very slow at (Hans: 11 fps on an iPhone).
  local data = fenceAtlas:newImageData()
  data:mapPixel(function(x, y, r, g, b, a)
    if a > 0 then return r / a, g / a, b / a, a end
    return r, g, b, a
  end)
  fenceAtlas = love.graphics.newImage(data)
  fenceAtlas:setFilter("linear", "linear")
  -- Move the 16 pictures into the shared picture's spare room (sprites.shareSpare),
  -- in a little grid, so fences between trees and shrubs don't start new
  -- batches. At full sharpness they're too big for the room: then they stay.
  local fw, fh = FENCE_W * res, FENCE_H * res
  local spare = paintedData.shared and paintedData.shared.spare
  if not spare then return end
  local cols = math.floor(spare[3] / fw)
  if cols < 1 then return end
  local rows = math.ceil(16 / cols)
  if rows * fh > spare[4] then return end
  local grid = love.image.newImageData(cols * fw, rows * fh)
  for mask = 0, 15 do
    grid:paste(data, (mask % cols) * fw, math.floor(mask / cols) * fh, mask * fw, 0, fw, fh)
  end
  local shared, ox, oy = sprites.shareSpare(grid)
  if not shared then return end
  fenceAtlas:release()
  fenceAtlas = shared
  local sw, sh = shared:getDimensions()
  for mask = 0, 15 do
    fenceQuads[mask] = love.graphics.newQuad(ox + (mask % cols) * fw, oy + math.floor(mask / cols) * fh,
      fw, fh, sw, sh)
  end
end

local drawRes = 1        -- canvas pixels per world unit this frame (set in world.draw)

-- A fallen fence span (data/repairs.lua "fence_gap"): a post leaning over and
-- two grey rails lying in the grass. Boxes until there's a painting.
-- A painted farm structure (data/structure_art.lua, tools/pack_structures.py)
-- with its anchor on world point wx, wy (the top corner of its first tile),
-- lift screen pixels up. mirror swaps the picture left and right, which turns
-- something running along x into the same thing running along y. Returns
-- false when the picture isn't loaded (the caller draws boxes instead).
local function drawStructure(name, wx, wy, lift, mirror, alpha)
  if stills.listening then stills.refuse(); return true end
  local all = sprites.structures
  local winter = day.season().key == "winter" and all and all[name .. "_winter"]
  local art = winter or (all and all[name])
  if not art then return false end
  local sx, sy = iso.point(wx, wy)
  love.graphics.setColor(1, 1, 1, alpha or 1)
  local k = 0.5                        -- the pictures are at 2x
  love.graphics.draw(sprites.yardPaint(name, winter and name .. "_winter") or art.image, math.floor(sx + 0.5), math.floor(sy - (lift or 0) + 0.5), 0,
    mirror and -k or k, k, art.def.anchor[1], art.def.anchor[2])
  love.graphics.setColor(1, 1, 1, 1)
  return true
end

local function drawFallenFenceBoxes(col, row)
  local x, y = (col - 1) * T, (row - 1) * T
  local lift = liftOf(col, row)
  local along = map.letter(col - 1, row) == "f" or map.letter(col + 1, row) == "f"   -- the fence runs across
  if along then
    box(x + 2, y + 13, x + 22, y + 15, 2, lift, "driftwood", "fence", "fence_dark")
    box(x + 5, y + 8, x + 20, y + 10, 2, lift, "driftwood", "fence", "fence_dark")
  else
    box(x + 13, y + 2, x + 15, y + 22, 2, lift, "driftwood", "fence", "fence_dark")
    box(x + 8, y + 5, x + 10, y + 20, 2, lift, "driftwood", "fence", "fence_dark")
  end
  if (col + row) % 2 == 0 then
    box(x + 10, y + 10, x + 13, y + 13, 7, lift, "fence_light", "fence", "fence_dark")   -- a snapped post
  end
end
-- (baked into one picture per tile: five boxes become one drawing call)
local function drawFallenFence(col, row)
  local x, y = (col - 1) * T, (row - 1) * T
  bakeArea("fallen:" .. col .. "," .. row, farm.version, x, y, x + T, y + T,
    liftOf(col, row) + 12, 1, function() drawFallenFenceBoxes(col, row) end)
end
-- raw = draw it straight from its parts (when painting the cached ground
-- picture), not from the ready-made pictures below
local function drawFence(col, row, raw)
  local function isFence(c, r) return map.letter(c, r) == "f" and not map.brokenAt(c, r) end
  if map.brokenAt(col, row) then
    -- the painted fallen span (it runs along x; mirrored where the fence runs along y)
    local along = map.letter(col - 1, row) == "f" or map.letter(col + 1, row) == "f"
    if drawStructure("fence_span_broken", (col - 1) * T, (row - 1) * T, liftOf(col, row), not along) then return end
    if raw then return drawFallenFenceBoxes(col, row) end
    return drawFallenFence(col, row)
  end
  local mask = (isFence(col + 1, row) and 1 or 0) + (isFence(col - 1, row) and 2 or 0)
             + (isFence(col, row + 1) and 4 or 0) + (isFence(col, row - 1) and 8 or 0)
  if raw then
    local cx, cy = (col - 0.5) * T, (row - 0.5) * T
    local mx, my = iso.point(cx, cy)
    love.graphics.setColor(1, 1, 1)
    if sprites.fenceSpan then          -- (the same as makeFenceAtlas, in place)
      local base = paintedData.fenceSpan.base
      if mask % 8 >= 4 then love.graphics.draw(sprites.fenceSpan, mx, my, 0, 0.5, 0.5, base[1], base[2]) end
      if mask % 2 == 1 then love.graphics.draw(sprites.fenceSpan, mx, my, 0, -0.5, 0.5, base[1], base[2]) end
      if mask == 0 then drawFenceBoxes(cx, cy, 0) end
    else
      drawFenceBoxes(cx, cy, mask)
    end
    return
  end
  if fenceRes ~= drawRes then makeFenceAtlas(drawRes) end
  local sx, sy = iso.point((col - 0.5) * T, (row - 0.5) * T)
  love.graphics.setColor(1, 1, 1)
  stills.sprite(fenceAtlas, fenceQuads[mask], sx - FENCE_OX, sy - FENCE_OY, 0, 1 / drawRes, 1 / drawRes)
end

-- A painted building (data/building_art.lua) fitted onto its footprint:
-- world rectangle x1..x2, y1..y2. The picture is scaled so its painted width
-- matches the footprint's width on screen, and its front corner sits on the
-- footprint's front corner. Each season uses its own picture if there is
-- one. flip mirrors it (the same painting used twice looks different).
-- Returns false if the picture isn't loaded (the caller draws boxes instead).
local buildingBase = require("data.building_base")
local artTransform     -- one transform, reused for every building (made when first needed)
-- Works out where a building's painting goes (into artTransform) and returns
-- its picture, or false if it has none
function world.placeBuildingArt(name, flip, x1, y1, x2, y2)
  if not name or not sprites.buildings then return false end
  -- this season's picture if there is one (name_spring, _autumn, _winter)
  local key = day.season().key
  local seasonal = key ~= "summer" and sprites.buildings[name .. "_" .. key] and name .. "_" .. key
  local art = sprites.building(seasonal or name, key)
  if not art then return false end
  local d = art.def
  local lx = iso.point(x1, y2)                    -- the footprint's left corner
  local rx = iso.point(x2, y1)                    -- and right corner, on screen
  local fx, fy = iso.point(x2, y2)                -- its front corner
  -- a season's picture has its own measured base, or shares its summer one
  local known = seasonal and buildingBase[seasonal] or buildingBase[name]
  artTransform = artTransform or love.math.newTransform()
  if not known then
    -- no measured base: just fit the picture's width onto the footprint
    local s = (rx - lx) / (d.right - d.left)
    artTransform:setTransformation(math.floor(fx + 0.5), math.floor(fy + 0.5), 0, flip and -s or s, s,
      d.front[1], d.front[2])
    return art.image
  end
  -- The painting's base corners (data/building_base.lua), mirrored if it's
  -- drawn flipped. a, b = how far the left and right corners are from the
  -- front one across the picture; sl, sr = how steeply each wall's base rises.
  local mirror = (flip and true or false) ~= (known.mirrored or false)
  local B = known.base
  local Lx, Ly, Fx, Fy, Rx, Ry = B[1], B[2], B[3], B[4], B[5], B[6]
  if mirror then Lx, Ly, Fx, Rx, Ry = -B[5], B[6], -B[3], -B[1], B[2] end
  local a, b = Fx - Lx, Rx - Fx
  local sl, sr = (Fy - Ly) / a, (Fy - Ry) / b
  -- In the game a wall's base rises 1 pixel for every 2 across. One simple
  -- stretch fixes both walls of a picture drawn at another angle: widen it
  -- to the footprint (sx), stretch it up or down (sy) and tilt it (k) so
  -- both bases rise at 1 in 2. Upright walls stay upright.
  local sx = (rx - lx) / (a + b)
  local sy = sx / (sl + sr)
  local k = 0.5 * sx - sl * sy
  artTransform:setMatrix(sx, 0, 0, math.floor(fx + 0.5),
                         k, sy, 0, math.floor(fy + 0.5),
                         0, 0, 1, 0,
                         0, 0, 0, 1)
  -- the picture with its base's front corner at 0, 0 (flipped if mirrored)
  artTransform:scale(mirror and -1 or 1, 1)
  artTransform:translate(-B[3], -B[4])
  return art.image, artTransform, known.base
end
-- A greenhouse's room shows through its glass, and the room's side and back
-- walls stand just outside the footprint: the painting is drawn round them.
function world.aroundGlass(b, x1, y1, x2)
  if not require("src.glass_rooms").roomOf(b) then return x1, y1, x2 end
  return x1 - 6, y1 - 6, x2 + 6
end
-- One of the small painted farm things (data/painted.lua "base.farm_things"),
-- standing at a world point. False if there's no painting.
function world.farmThing(pose, wx, wy, lift)
  local sx, sy = iso.point(wx, wy)
  love.graphics.setColor(1, 1, 1)
  return sprites.drawPainted("base.farm_things", pose, 0, sx, sy + 2 - lift)
end
local function drawBuildingArt(name, flip, x1, y1, x2, y2, alpha)
  local image = world.placeBuildingArt(name, flip, x1, y1, x2, y2)
  if not image then return false end
  local bview = require("src.boathouse_view")      -- (the boathouse's stilts and canoe)
  bview.before(name, artTransform)
  love.graphics.setColor(1, 1, 1, alpha or 1)
  love.graphics.draw(image, artTransform)
  bview.after(name, image, artTransform)
  return true
end
-- The screen box that picture covers: left, top, right, bottom (nil if there's no picture)
function world.buildingArtBox(name, flip, x1, y1, x2, y2)
  local image = world.placeBuildingArt(name, flip, x1, y1, x2, y2)
  if not image then return nil end
  local w, h = image:getDimensions()
  local l, t, r, b = math.huge, math.huge, -math.huge, -math.huge
  for i = 0, 3 do
    local x, y = artTransform:transformPoint(i % 2 * w, math.floor(i / 2) * h)
    l, t, r, b = math.min(l, x), math.min(t, y), math.max(r, x), math.max(b, y)
  end
  return l, t, r, b
end

-- The well: a round-ish stone ring with water, two posts and a little roof
local function drawWellBox(col, row)
  local cx, cy = (col - 0.5) * T, (row - 0.5) * T
  -- Gemini's painted well, when it's loaded
  local sx, sy = iso.point(cx, cy)
  love.graphics.setColor(1, 1, 1)
  if sprites.drawPainted("base.well", "still", 0, sx, sy + 6 - liftOf(col, row)) then return end
  box(cx - 9, cy - 9, cx + 9, cy + 9, 10, 0, "lake_dark", "limestone", "driftwood")
  box(cx - 9, cy - 1, cx - 7, cy + 1, 26, 10, "fence_light", "fence", "fence_dark")
  box(cx + 7, cy - 1, cx + 9, cy + 1, 26, 10, "fence_light", "fence", "fence_dark")
  box(cx - 11, cy - 8, cx + 11, cy + 8, 3, 36, "barn_red", "barn_dark", "barn_dark")
end

-- ------------------------------------------------------------ sunlight
-- The sun rises on the left of the screen and sets on the right, so in the
-- morning shadows stretch right, at noon they're short, and in the evening
-- they stretch left. Returns which way shadows point (x, y on screen, per
-- pixel of height) and how dark they are (0 = no sun: night or clouds).
local function sunlight()
  local season, h = day.season(), day.hour
  if h <= season.sunrise or h >= season.sunset then return 0, 0, 0 end
  local t = (h - season.sunrise) / (season.sunset - season.sunrise)   -- 0 to 1 across the day
  local side = 2 * t - 1                -- -1: sun on the left, +1: on the right
  local length = 0.3 + 1.2 * side * side
  -- (fading over 2.5 hours, and fainter the longer they are: the ground's squares are painted
  -- up to 40 seconds apart, and a quick change showed as dark squares before sunset)
  local strength = 0.3 * math.min(1, (h - season.sunrise) / 2.5, (season.sunset - h) / 2.5) * math.min(1, 0.8 / length)
  local icon = weather.today.icon
  if icon == "cloud" or icon == "rain" or icon == "snow" then strength = strength * 0.35 end
  return -side * length, 0.25 * length, strength
end

-- Gift wrapping: the outline around a handful of points (for the house's shadow)
local function hull(points)
  local start = 1
  for i, p in ipairs(points) do if p[1] < points[start][1] then start = i end end
  local out, current = {}, start
  repeat
    table.insert(out, points[current][1]); table.insert(out, points[current][2])
    local nextI = current % #points + 1
    for i = 1, #points do
      local a, b, c = points[current], points[nextI], points[i]
      local cross = (b[1] - a[1]) * (c[2] - a[2]) - (b[2] - a[2]) * (c[1] - a[1])
      if cross < 0 then nextI = i end
    end
    current = nextI
  until current == start or #out > 40
  return out
end

-- Soft shadows on the ground, cast away from the sun
-- (noHouse: just the objects, without the farmhouse's big shadow)
local function drawShadows(ctx, objects, noHouse)
  local sx, sy, strength = sunlight()
  if strength <= 0.01 then return end
  for _, o in ipairs(objects) do
    -- o = { x, y (world), height (screen pixels), r (how wide) }
    local fx, fy = iso.point(o.x, o.y)
    fy = fy - iso.liftAt(o.x, o.y)
    -- (never longer than a ground square looks for: SHADOW_REACH)
    local dx, dy = math.max(-130, math.min(130, sx * o.height)), sy * o.height
    local dark = strength * (o.soft or 1)
    local cx, cy = fx + dx / 2, fy + dy / 2
    local rx, ry = o.r + math.abs(dx) / 2, o.r * 0.45 + dy / 4
    -- soft edges: a wide faint shadow, then a smaller one inside it
    love.graphics.setColor(palette.get("ink", dark * 0.5))
    love.graphics.ellipse("fill", cx, cy, rx * 1.2 + 1, ry * 1.3 + 1)
    love.graphics.ellipse("fill", cx, cy, rx * 0.85, ry * 0.8)
  end
  love.graphics.setColor(palette.get("ink", strength * 0.7))
  if noHouse or ctx.inside then return end   -- the ground already includes the shadow
  -- the house: its plot, slid away from the sun and joined up to itself
  local hs = map.house
  local pts = {}
  for _, c in ipairs({ { hs.x, hs.y }, { hs.x + hs.w, hs.y }, { hs.x + hs.w, hs.y + hs.h }, { hs.x, hs.y + hs.h } }) do
    local px, py = iso.point(c[1], c[2])
    table.insert(pts, { px, py })
    table.insert(pts, { px + sx * 70, py + sy * 70 })
  end
  love.graphics.polygon("fill", hull(pts))
end
-- The shadows of things that stand still (the woods, the farm's trees and
-- the house) are painted into the cached ground squares, and only moving
-- things get a live shadow each frame. Big soft see-through shadows drawn
-- every frame were what slowed phones down most (Hans, 2026-12-10).
bakeTreeShadows = function(c)
  if perf.off.shadows then return end
  local spots = perf.off.forest and {} or forestSpots(c)
  local onFarm = here == map.regions.farm
  if onFarm then
    for _, tree in ipairs(map.trees) do
      if tree.row >= vis.r1 and tree.row <= vis.r2 and tree.col >= vis.c1 and tree.col <= vis.c2 then
        local stump = farm.isStump(tree.col, tree.row)
        spots[#spots + 1] = { x = (tree.col - 0.5) * T, y = (tree.row - 0.5) * T,
                              height = stump and 6 or 100, r = stump and 5 or 18 }
      end
    end
  end
  drawShadows(c, spots, not onFarm)
end

-- ------------------------------------------------------------ windows
-- Windows in the room's two tall walls (the back wall and the left wall).
-- Each is { side = "back" or "left", from, to (world pixels along the
-- wall), at (where the wall's inner face is) }. Sills at 12, tops at 26 high.
local WINDOW_LOW, WINDOW_HIGH = 12, 26
-- Which room is being drawn indoors (set by world.draw: "house", "barn" or
-- "greenhouse") and how each one looks: where its windows are (counted in
-- tiles from the back-left corner: back = along the back wall, left = down
-- the left wall) and its walls' colours (top, front face, side face).
-- The greenhouse's walls are glass all round (seen through: glass = true).
indoorName = "house"
local ROOMS = {
  house = { back = { 3 }, left = { 5 },                           -- over the kitchen; at the foot of the stairs
            walls = { "sand_light", "limestone", "driftwood" } },
  house_up = { back = { 3 }, left = { 2 },                        -- the bedroom
            walls = { "sand_light", "limestone", "driftwood" } },
  -- (the barn, the greenhouse and the town rooms: data/interiors.lua, below)
}
-- The town rooms (data/interiors.lua) bring their own wall colours
setmetatable(ROOMS, { __index = function(_, name)
  local r = map.regions[name]
  local look = r and r.look or {}
  local found = { back = look.windowsBack or {}, left = look.windowsLeft or {}, glass = look.glass, round = look.round,
                  walls = look.walls or { "sand_light", "limestone", "driftwood" } }
  rawset(ROOMS, name, found)      -- (worked out once)
  return found
end })
local roomWindowCache = {}
local function roomWindows()
  if roomWindowCache[indoorName] then return roomWindowCache[indoorName] end
  local r = map.rooms[indoorName]
  local look = ROOMS[indoorName]
  local inner = 6                              -- walls are 6 pixels thick
  local wins = {}
  for _, c in ipairs(look.back) do             -- back wall, counted from the left corner
    local x = r.x + (c - 1) * T
    table.insert(wins, { side = "back", from = x + 5, to = x + 19, at = r.y + inner })
  end
  for _, rr in ipairs(look.left) do            -- left wall, from the top corner
    local y = r.y + (rr - 1) * T
    table.insert(wins, { side = "left", from = y + 5, to = y + 19, at = r.x + inner })
  end
  roomWindowCache[indoorName] = wins
  return wins
end

-- A point on a window: along the wall, at a height
local function windowPoint(w, along, up)
  local x, y
  if w.side == "back" then x, y = along, w.at else x, y = w.at, along end
  local sx, sy = iso.point(x, y)
  return sx, sy - up
end

-- The glass, drawn on the wall's inner face (sky by day, dusk blue at night)
local function drawWindow(w)
  local ax, ay = windowPoint(w, w.from, WINDOW_LOW)
  local bx, by = windowPoint(w, w.to, WINDOW_LOW)
  local cx, cy = windowPoint(w, w.to, WINDOW_HIGH)
  local dx, dy = windowPoint(w, w.from, WINDOW_HIGH)
  love.graphics.setColor(palette.get(day.darkness() > 0.5 and "lake_dark" or "sky"))
  love.graphics.polygon("fill", ax, ay, bx, by, cx, cy, dx, dy)
  love.graphics.setColor(palette.get("fence_dark"))          -- frame and a cross bar
  love.graphics.setLineWidth(1)
  love.graphics.polygon("line", ax, ay, bx, by, cx, cy, dx, dy)
  local mx1, my1 = windowPoint(w, (w.from + w.to) / 2, WINDOW_LOW)
  local mx2, my2 = windowPoint(w, (w.from + w.to) / 2, WINDOW_HIGH)
  love.graphics.line(mx1, my1, mx2, my2)
end

-- Sunlight through the windows: a bright patch on the floor that slides
-- across the room as the sun moves (the same sun that casts the shadows)
local function drawWindowLight()
  local sx, sy, strength = sunlight()
  if strength <= 0.01 then return end
  -- turn the screen direction of the light into a direction on the floor
  local wx, wy = iso.toWorld(sx, sy)
  -- the sun sits high over the back of the house at midday, so its light
  -- always leans a little into the room through the back windows
  wx, wy = wx * 1.6, wy * 1.6 + 0.7
  love.graphics.setColor(palette.get("cream", math.min(0.6, strength * 1.6)))
  for _, w in ipairs(roomWindows()) do
    -- light only comes in if it heads into the room from that wall
    local into = (w.side == "back" and wy > 0.05) or (w.side == "left" and wx > 0.05)
    if into then
      local pts = {}
      for _, c in ipairs({ { w.from, WINDOW_LOW }, { w.to, WINDOW_LOW }, { w.to, WINDOW_HIGH }, { w.from, WINDOW_HIGH } }) do
        local x, y
        if w.side == "back" then x, y = c[1], w.at else x, y = w.at, c[1] end
        -- where a ray through this bit of glass lands on the floor
        local px, py = iso.point(x + wx * c[2], y + wy * c[2])
        table.insert(pts, px); table.insert(pts, py)
      end
      love.graphics.polygon("fill", pts)
    end
  end
end

-- Wild plants standing in long grass: clumps of grass in tall grass
-- (scrabling's pictures), and native wildflowers in a meadow that change
-- with the season (ChatGPT's meadow_plants.png). Which plant grows where
-- comes from the tile's place.
local SEASON_COLUMN = { spring = 1, summer = 2, autumn = 3, winter = 4 }
local GRASS_CLUMPS = { 43, 45, 53 }
local SPRING_FLOWERS = { 46, 47 }       -- scrabling's small early flowers
local SEASON_TINT = {                   -- autumn browns the leaves, winter dries them
  spring = { 1, 1, 1 }, summer = { 1, 1, 1 },
  autumn = { 1, 0.82, 0.55 }, winter = { 0.8, 0.7, 0.6 },
}
-- Tall grass you can walk through: one swaying tuft on each tall-grass or
-- meadow tile. It leans away from Thea (and the animals) as they push
-- through, springs back with a little wobble after, and sways in the wind.
-- Tufts in front of Thea are drawn over her legs, so she wades through.
local rustling = {}          -- "col,row" -> how much that tile is still wobbling (1 -> 0)
function world.rustle(col, row) rustling[col .. "," .. row] = 1 end

-- Who's pushing through the grass right now (world points)
local function grassMovers()
  local list = { player }
  for _, a in ipairs(critters.list) do
    if a.state ~= "away" then table.insert(list, a) end
  end
  if raccoon.x then table.insert(list, raccoon) end
  return list
end

local function addGrassTufts(add, ctx, tint)
  local now = love.timer.getTime()
  local dt = math.min(love.timer.getDelta(), 0.05)
  for key, r in pairs(rustling) do
    r = r - dt * 1.4
    rustling[key] = r > 0 and r or nil
  end
  local windy = weather.today and weather.today.wind
  local movers = grassMovers()
  local W, H = sprites.TUFT_W, sprites.TUFT_H
  eachVisiblePlot(function(plot)
    if farm.isTall(plot) and not plot.crop and not plot.blocked and not plot.vineOf and plot.height >= 0 then
      local n = hash(plot.col, plot.row)
      local wx, wy = plot.x + (n % 7 - 3), plot.y + (math.floor(n / 7) % 5 - 2)
      local sx, sy = iso.point(wx, wy)
      if onScreen(sx, sy, ctx.camX, ctx.camY, ctx.view, 24, ctx.viewW) then
        add(wx, wy, function()
          -- the wind: a slow sway, stronger on windy days
          local lean = math.sin(now * 1.7 + n) * (windy and 0.22 or 0.07)
          local squash = 1
          -- pushed aside by anyone close by (only feet count)
          for _, m in ipairs(movers) do
            local dx, dy = wx - m.x, wy - m.y
            local d = math.sqrt(dx * dx + dy * dy)
            if d < 16 then
              local push = 1 - d / 16
              local side = (dx - dy) >= 0 and 1 or -1     -- left or right of them on screen
              lean = lean - side * push * 0.8
              squash = math.min(squash, 1 - push * 0.35)
            end
          end
          -- just walked through: it springs back with a wobble
          local r = rustling[plot.col .. "," .. plot.row]
          if r then lean = lean + math.sin(now * 16) * r * 0.35 end
          local lift = liftOf(plot.col, plot.row)
          love.graphics.setColor(tint[1], tint[2], tint[3])
          love.graphics.draw(sprites.tuftImage, sprites.tufts[n % 3 + 1],
            math.floor(sx + 0.5), math.floor(sy - lift + 0.5), 0, 1, squash, W / 2, H - 1, lean, 0)
        end)
      end
    end
  end)
end

-- Loose painted grass clumps for one tall-grass tile (see addWildPlants).
-- Everything comes from the tile's hash n, so they never jump about.
local function addClumps(add, ctx, plot, n)
  local count = 1 + n % 2
  local windy = weather.today.wind and "_wind" or ""
  local winter = day.season().key == "winter" and sprites.hasPainted("base.winter_meadow")
  local early = day.look() == "early" and sprites.hasPainted("base.winter_meadow")
  for i = 1, count do
    local h = (n * 7 + i * 131) % 997
    -- up to 10 world pixels off the middle (a tile is 24), so they spill over
    local ox, oy = h % 21 - 10, math.floor(h / 21) % 21 - 10
    local wx, wy = plot.x + ox, plot.y + oy
    local sx, sy = iso.point(wx, wy)
    -- (a clump that would spill onto a pond stays on the bank)
    if onScreen(sx, sy, ctx.camX, ctx.camY, ctx.view, 20, ctx.viewW)
        and not waterside.wet(map.tileOf(wx, wy)) then
      local sheet, pose = "base.tufts", "tuft" .. (h % 3 + 1) .. windy
      if winter then sheet, pose = "base.winter_meadow", "tuft" .. windy
      -- early spring: mostly last year's straw, with new green coming up between
      elseif early and h % 5 < 3 then sheet, pose = "base.winter_meadow", h % 5 < 2 and "early_old" or "early_new" end
      local flip = h % 2 == 0
      add(wx, wy, function()
        love.graphics.setColor(1, 1, 1)
        sprites.drawPainted(sheet, pose, love.timer.getTime() + h % 7 * 0.3,
          sx, sy - liftOf(plot.col, plot.row) + 3, flip)
      end)
    end
  end
end

-- painted meadow flowers: ox-eye daisy, black-eyed Susan, New England aster
local PAINTED_FLOWERS = { "daisy", "susan", "aster" }

function addWildPlants(add, ctx)
  if perf.off.plants then return end
  local season = day.season().key
  local tint = SEASON_TINT[season]
  if paintedData.grassTufts ~= false then addGrassTufts(add, ctx, tint) end
  eachVisiblePlot(function(plot)
    if farm.isWater(plot) then return end          -- nothing grows on a pond (water plants: addWaterPlants)
    local n = hash(plot.col, plot.row)
    local plant, clump
    if not plot.crop and not plot.blocked then
      if plot.soil == "meadow" then
        plant = n % #sprites.meadow + 1                -- one of the six natives
        -- in spring they're still low leaves, so some early wildflowers bloom between
        if season == "spring" and n % 3 == 0 then plant, clump = nil, SPRING_FLOWERS[n % 2 + 1] end
      elseif plot.soil == "fallow" and n % 3 == 0 then
        clump = GRASS_CLUMPS[n % #GRASS_CLUMPS + 1]
      end
    end
    -- Painted tall grass (Hans, 2026-12-08): the tall-grass ground does most
    -- of the work, and each tall tile owns one or two loose clumps set off
    -- its middle so they spill over the tile's edges. Mowing the tile
    -- changes its ground and takes its clumps with it.
    if plot.soil == "fallow" and not plot.crop and not plot.blocked
        and sprites.hasPainted(season == "winter" and "base.winter_meadow" or "base.tufts") then
      addClumps(add, ctx, plot, n)
      if not plant then clump = nil end
    end
    if plant or clump then
      local sx, sy = iso.point(plot.x, plot.y)
      -- Gemini's painted flowers and tufts, when they're loaded: one picture
      -- each, no swaying maths (the tufts flip to their bent picture on windy days)
      local painted
      if season == "winter" then
        if sprites.hasPainted("base.winter_meadow") then
          painted = { "base.winter_meadow", plant and "plant" .. plant or weather.today.wind and "tuft_wind" or "tuft" }
        end
      elseif plot.soil == "meadow" and day.look() == "early" and sprites.hasPainted("base.winter_meadow") then
        painted = { "base.winter_meadow", "early" .. n % 6 + 1 }      -- the first flowers of the year
      elseif sprites.hasPainted("base.tufts") then
        if plant then
          painted = { "base.wildflowers", PAINTED_FLOWERS[n % #PAINTED_FLOWERS + 1] }
        else
          painted = { "base.tufts", "tuft" .. (n % 3 + 1) .. (weather.today.wind and "_wind" or "") }
        end
      end
      if painted and onScreen(sx, sy, ctx.camX, ctx.camY, ctx.view, 20, ctx.viewW) then
        local ox, oy = n % 5 - 2, math.floor(n / 5) % 3 - 1
        local sheet, pose = painted[1], painted[2]
        add(plot.x + ox, plot.y + oy, function()
          love.graphics.setColor(1, 1, 1)
          sprites.drawPainted(sheet, pose, love.timer.getTime() + n % 7 * 0.3,
            sx + ox, sy - liftOf(plot.col, plot.row) + oy + 4)
        end)
        painted = "done"
      end
      if painted == "done" then
        -- drawn above
      elseif onScreen(sx, sy, ctx.camX, ctx.camY, ctx.view, 20, ctx.viewW) then
        -- nudged a little off the middle so the rows don't look planted
        local ox, oy = n % 5 - 2, math.floor(n / 5) % 3 - 1
        add(plot.x + ox, plot.y + oy, function()
          local lift = liftOf(plot.col, plot.row)
          if plant then
            -- the plant's base sits at (12, 22) in its picture
            love.graphics.setColor(1, 1, 1)
            love.graphics.draw(sprites.meadowImage, sprites.meadow[plant][SEASON_COLUMN[season]],
              math.floor(sx + ox) - 12, math.floor(sy - lift + oy) - 20)
          else
            local t = plot.soil == "meadow" and SEASON_TINT.spring or tint   -- flowers keep their colour
            love.graphics.setColor(t[1], t[2], t[3])
            love.graphics.draw(isoSheet, isoQuads[clump], math.floor(sx + ox) - 16, math.floor(sy - lift + oy) - 22, 0, K, K)
          end
        end)
      end
    end
  end)
end

-- How many clumps stand on this water tile in one of the farm's cattail beds
-- (data/terrain.lua "cattails"): thick by the bank, thinner further out and
-- toward the bed's ends, none past three tiles from land.
function waterside.cattailBed(col, row, n)
  if here ~= map.regions.farm or not inFarm(col, row) then return 0 end
  for _, bed in ipairs(require("data.terrain").cattails) do
    local away = math.sqrt((col - bed[1]) ^ 2 + (row - here.first + 1 - bed[2]) ^ 2) / bed[3]
    if away <= 1 then
      for out = 1, 3 do
        for d = -out, out do
          if not (waterside.wet(col + d, row - out) and waterside.wet(col + d, row + out)
              and waterside.wet(col - out, row + d) and waterside.wet(col + out, row + d)) then
            local clumps = 4 - out - (away > 0.7 and 1 or 0)
            if out == 3 and n % 3 == 0 then clumps = 0 end     -- a ragged outer edge
            return math.max(0, clumps)
          end
        end
      end
    end
  end
  return 0
end

-- Cattails along the banks and lily pads out on the water (Hans, 2026-12-11),
-- only where the water is sheltered (ponds, the river and its mouth), not
-- along the open lake. Painted into the ground pictures with the grass
-- clumps (paintSquare), so they cost nothing per frame.
-- (what src/rock_edges.lua asks about a tile)
waterside.tile = { hash = hash, wet = waterside.wet, name = groundName }
-- Cattails are painted green; in winter a straw glaze dries them out
function waterside.reedColour(winter)
  if winter then love.graphics.setColor(1, 0.80, 0.62) else love.graphics.setColor(1, 1, 1) end
end
function waterside.addPlants(add, ctx)
  if perf.off.plants or here.rocky or here.dunes or not sprites.hasPainted("base.waterside") then return end
  local wet = waterside.wet
  local winter = day.season().key == "winter"
  local F = ringOf(here)
  for row = math.max(here.first - F, vis.r1), math.min(here.last + F, vis.r2) do
    for col = math.max(1 - F, vis.c1), math.min(here.cols + F, vis.c2) do
      if wet(col, row) and map.letter(col, row) ~= "=" then
        local n = hash(col, row)
        -- which way the land is (for nudging cattails onto the bank)
        local lx, ly, edge = 0, 0, false
        for _, d in ipairs({ { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }) do
          if not wet(col + d[1], row + d[2]) then lx, ly, edge = lx + d[1], ly + d[2], true end
        end
        -- sheltered: a fair share of land within two tiles
        local land = 0
        for rr = row - 2, row + 2 do
          for cc = col - 2, col + 2 do
            if not wet(cc, rr) then land = land + 1 end
          end
        end
        local wx, wy = (col - 0.5) * T, (row - 0.5) * T
        local clumps = waterside.cattailBed(col, row, n)
        if clumps > 0 then
          for i = 1, clumps do
            -- (each clump off the middle its own way, so no rows show)
            local m = hash(col * 3 + i, row * 5 + i * 7)
            local cx, cy = wx + m % 19 - 9, wy + math.floor(m / 19) % 19 - 9
            local sx, sy = iso.point(cx, cy)
            if onScreen(sx, sy, ctx.camX, ctx.camY, ctx.view, 20, ctx.viewW) then
              add(cx, cy, function()
                waterside.reedColour(winter)
                sprites.drawPainted("base.waterside", m % 2 == 0 and "cattails1" or "cattails2", 0,
                  sx, sy + 3, m % 4 < 2, 0.8 + (m % 5) * 0.09)
              end)
            end
          end
        elseif land >= 8 and edge and n % 3 ~= 0 then
          wx, wy = wx + lx * 7 + n % 5 - 2, wy + ly * 7 + n % 3 - 1
          local sx, sy = iso.point(wx, wy)
          if onScreen(sx, sy, ctx.camX, ctx.camY, ctx.view, 20, ctx.viewW) then
            add(wx, wy, function()
              waterside.reedColour(winter)
              sprites.drawPainted("base.waterside", n % 2 == 0 and "cattails1" or "cattails2", 0,
                sx, sy + 3, n % 4 < 2, 0.75 + (n % 4) * 0.08)
            end)
          end
        elseif land >= 6 and not edge and not winter and n % 4 == 1 then
          wx, wy = wx + n % 9 - 4, wy + n % 7 - 3
          local sx, sy = iso.point(wx, wy)
          if onScreen(sx, sy, ctx.camX, ctx.camY, ctx.view, 20, ctx.viewW) then
            add(wx - 30, wy - 30, function()      -- (flat on the water: drawn first)
              love.graphics.setColor(1, 1, 1)
              sprites.drawPainted("base.lily", n % 3 == 0 and "flower" or "pads", 0, sx, sy + 4, n % 2 == 0,
                0.7 + (n % 3) * 0.1)
            end)
          end
        end
      end
    end
  end
end

-- Things standing in the neighbours' farms and the wild areas
-- (data/places.lua), by their letter on the map. Simple boxes and the
-- forest's tree pictures for now: stand-ins until ChatGPT draws them.
-- Each gets its tile, its spot on screen and the season's picture number.
local WILD_THINGS
-- Gemini's town props (data/painted.lua "base.town_props"), or a plain box
local function townProp(pose, col, row, sx, sy, h, top, south, east)
  love.graphics.setColor(1, 1, 1)
  if sprites.drawPainted("base.town_props", pose, 0, sx, sy + 6) then return end
  local x, y = (col - 1) * T, (row - 1) * T
  box(x + 3, y + 6, x + 21, y + 18, h, liftOf(col, row), top, south, east)
end
WILD_THINGS = {
  -- a shade tree in the village (the same native trees as the woods)
  ["*"] = function(col, row, sx, sy, season) WILD_THINGS.t(col, row, sx, sy, season) end,
  -- a market table and a bench with a signpost, on and around the green
  ["!"] = function(col, row, sx, sy, season)
    local rules = require("src.farmers_market")
    love.graphics.setColor(1, 1, 1)
    if sprites.drawPainted("base.market_stalls", rules.stallPose(col, row, season), 0, sx, sy + 8) then return end
    townProp("table", col, row, sx, sy, 9, "fence_light", "fence", "fence_dark")
  end,
  ["-"] = function(col, row, sx, sy)
    if here.spring then
      love.graphics.setColor(1, 1, 1)
      local by = require("src.hot_spring").near(col, row)
      if by and sprites.drawPainted("base.hot_spring_things", "bench", 0, sx, sy + 6) then
        sprites.drawPainted("base.hot_spring_things", "bucket", 0, sx + 26, sy + 14); return
      end
    end
    townProp("bench", col, row, sx, sy, 6, "fence_light", "fence", "fence_dark")
  end,
  -- the playground off Main Street (Hans, 2026-12-09: "playground for kids").
  -- Simple boxes until there's a painting: swings, a slide, a climbing frame
  -- and a sandbox, on sand.
  ["^"] = function(col, row, sx, sy)                      -- swings: a frame with two seats
    if world.furniture.outdoor("swings", sx, sy, true) then return end
    local x, y, l = (col - 1) * T, (row - 1) * T, liftOf(col, row)
    box(x + 2, y + 4, x + 4, y + 6, 26, l, "barn_red", "barn_red", "barn_dark")
    box(x + 2, y + 18, x + 4, y + 20, 26, l, "barn_red", "barn_red", "barn_dark")
    box(x + 20, y + 4, x + 22, y + 6, 26, l, "barn_red", "barn_red", "barn_dark")
    box(x + 20, y + 18, x + 22, y + 20, 26, l, "barn_red", "barn_red", "barn_dark")
    box(x + 2, y + 11, x + 22, y + 13, 2, l + 26, "fur_grey", "fur_grey", "fur_dark")      -- the top bar
    for _, sx0 in ipairs({ 7, 15 }) do
      box(x + sx0, y + 11.5, x + sx0 + 0.6, y + 12.5, 18, l + 8, "fur_dark", "fur_dark", "ink")   -- chains
      box(x + sx0 - 1.5, y + 10, x + sx0 + 2, y + 14, 1.5, l + 7, "fence_dark", "fence_dark", "bark") -- the seat
    end
  end,
  ["/"] = function(col, row, sx, sy)                      -- a slide: a ladder tower and a sloping chute
    if world.furniture.outdoor("slide", sx, sy, true) then return end
    local x, y, l = (col - 1) * T, (row - 1) * T, liftOf(col, row)
    box(x + 2, y + 6, x + 9, y + 13, 18, l, "fence_light", "fence", "fence_dark")          -- the tower
    box(x + 1.5, y + 5.5, x + 9.5, y + 13.5, 2, l + 18, "barn_red", "barn_red", "barn_dark")
    for i = 0, 4 do                                -- the chute, stepping down toward the front
      box(x + 9 + i * 2.6, y + 7, x + 11.8 + i * 2.6, y + 12, 2, l + 15 - i * 3.4, "sky", "lake_light", "lake")
    end
  end,
  ["["] = function(col, row, sx, sy)                      -- a climbing frame of round logs
    if world.furniture.outdoor("climbing", sx, sy) then return end
    local x, y, l = (col - 1) * T, (row - 1) * T, liftOf(col, row)
    for _, p in ipairs({ { 4, 4 }, { 18, 4 }, { 4, 18 }, { 18, 18 } }) do
      box(x + p[1], y + p[2], x + p[1] + 2, y + p[2] + 2, 20, l, "fence_light", "fence", "fence_dark")
    end
    for _, h in ipairs({ 7, 14, 20 }) do
      box(x + 4, y + 4, x + 20, y + 5.5, 1.5, l + h, "fence", "fence", "fence_dark")
      box(x + 4, y + 18, x + 20, y + 19.5, 1.5, l + h, "fence", "fence", "fence_dark")
      box(x + 4, y + 4, x + 5.5, y + 20, 1.5, l + h, "fence", "fence", "fence_dark")
      box(x + 18.5, y + 4, x + 20, y + 20, 1.5, l + h, "fence", "fence", "fence_dark")
    end
  end,
  ["]"] = function(col, row, sx, sy)                      -- a sandbox: a low wooden edge (two tiles: drawn by the left one)
    if map.letter(col - 1, row) == "]" then return end
    if world.furniture.outdoor("sandbox", sx + 8, sy + 4) then return end
    local x, y, l = (col - 1) * T, (row - 1) * T, liftOf(col, row)
    box(x + 1, y + 2, x + 47, y + 4, 3, l, "fence_light", "fence", "fence_dark")
    box(x + 1, y + 20, x + 47, y + 22, 3, l, "fence_light", "fence", "fence_dark")
    box(x + 1, y + 2, x + 3, y + 22, 3, l, "fence_light", "fence", "fence_dark")
    box(x + 45, y + 2, x + 47, y + 22, 3, l, "fence_light", "fence", "fence_dark")
    box(x + 18, y + 9, x + 21, y + 12, 2, l, "carrot", "carrot", "carrot_dark")           -- a forgotten bucket
  end,
  -- a wild tree: one of the forest's native trees, picked by its spot
  t = function(col, row, sx, sy, season)
    local n = hash(col, row)
    love.graphics.setColor(1, 1, 1, seeThrough(sx, sy + 4, (col + row - 1) * T, 70, 120))
    -- an orchard's own trees stand on mown grass: apple trees, a row of red and a row of
    -- yellow-green, in blossom, leaf, fruit or snow; the wild trees at its edge stay a mix
    if here.orchard and map.letter(col - 1, row) == "l" and map.letter(col + 1, row) == "l"
      and sprites.drawPainted("base.apple_trees", (math.floor(row / 4) % 2 == 0 and "red_" or "green_") .. SEASON_KEYS[season], 0, sx, sy + 3) then return end
    if not drawPaintedTree(nil, season, n, sx, sy + 3, n) then
      local image, quad = treePicture(nil, season, n)
      stills.sprite(image, quad, math.floor(sx), math.floor(sy) + 4, 0, 1, 1, 24, 72)
    end
  end,
  -- reeds and cattails: a few thin stalks with brown heads
  r = function(col, row, sx, sy, season)
    local n = hash(col, row)
    if here.dunes then
      -- dune grass: the painted tufts, bleached to straw (greener in spring and summer)
      local dry = season == 4 or season == 3
      love.graphics.setColor(1, dry and 0.88 or 1, dry and 0.6 or 0.78)
      -- (each a different size and a little off its square, so they don't stand in rows)
      sprites.drawPainted("base.tufts", "tuft" .. (n % 3 + 1), 0, sx + n % 17 - 8, sy + 4 + n % 7 - 3, n % 2 == 0, 0.7 + n % 11 * 0.05)
      return
    end
    love.graphics.setColor(1, 1, 1)
    if sprites.drawPainted("base.scenery", n % 2 == 0 and "cattails" or "reeds", 0, sx, sy + 4) then return end
    local x, y = (col - 1) * T, (row - 1) * T
    local n = hash(col, row)
    for i = 0, 3 do
      local px, py = x + 4 + (n + i * 7) % 16, y + 4 + (n + i * 11) % 16
      box(px, py, px + 1, py + 1, 12 + (n + i) % 6, 0, "leaf", "leaf_dark", "leaf_dark")
      if i % 2 == 0 then box(px, py, px + 1, py + 1, 3, 12 + (n + i) % 6, "bark", "bark", "ink") end
    end
  end,
  -- someone else's vegetables: low leafy rows (bare soil in winter)
  v = function(col, row, sx, sy, season)
    -- a farm with its own crops (data/places.lua "rows"): vines, lavender, pumpkins
    local own = here.rows
    if own then
      local kind = own.split and col >= own.split and own[2] or own[1]
      local pose = kind[2]
      if season == 1 then pose = kind.spring or pose
      elseif season == 3 then pose = kind.autumn or pose
      elseif season == 4 then pose = kind.winter end
      if not pose then return end
      if kind.every then   -- a picture two tiles long: on every second tile, between the two
        if col % kind.every == 0 then return end
        sx, sy = sx + 8, sy + 4
      end
      love.graphics.setColor(1, 1, 1)
      sprites.drawPainted(kind[1], pose, 0, sx, sy + 4, false, kind.scale)
      return
    end
    if season == 4 then return end
    -- painted crops when there are pictures: a few kinds, in bands of rows
    -- (young in spring), else the leafy stand-in box below
    local rows = world.vegRows
    local kind = rows[math.floor(row / 3) % #rows + 1]
    love.graphics.setColor(1, 1, 1)
    if sprites.drawPainted("base.crops", kind .. (season == 1 and "/2" or "/3"), 0, sx, sy + 4) then return end
    local x, y = (col - 1) * T, (row - 1) * T
    local h = season == 1 and 2 or 5
    box(x + 4, y + 9, x + 20, y + 15, h, 0, "leaf", "leaf_dark", "grass_dark")
  end,
  -- a beehive: two white boxes stacked on a stand, with a lid
  k = function(col, row, sx, sy)
    if world.furniture.outdoor("beehive", sx, sy) then return end
    local x, y = (col - 1) * T, (row - 1) * T
    box(x + 6, y + 8, x + 18, y + 16, 3, 0, "fence", "fence_dark", "bark")
    box(x + 6, y + 8, x + 18, y + 16, 12, 3, "cream", "sand_light", "limestone")
    box(x + 5, y + 7, x + 19, y + 17, 2, 15, "limestone", "limestone", "driftwood")
  end,
  -- a big tractor that EDEN stopped: big back wheels, a long hood and a
  -- glass cab on top (it fills its whole tile)
  J = function(col, row, sx, sy)
    if world.furniture.outdoor("tractor", sx, sy, false, seeThrough(sx, sy, (col + row - 1) * T, 30, 40)) then return end
    local x, y = (col - 1) * T, (row - 1) * T
    boxAlpha = seeThrough(sx, sy, (col + row - 1) * T, 30, 40)
    box(x + 13, y - 1, x + 22, y + 4, 16, 0, "fur_dark", "ink", "ink")                    -- back wheels
    box(x + 13, y + 20, x + 22, y + 25, 16, 0, "fur_dark", "ink", "ink")
    box(x + 1, y + 2, x + 7, y + 5, 9, 0, "fur_dark", "ink", "ink")                       -- front wheels
    box(x + 1, y + 19, x + 7, y + 22, 9, 0, "fur_dark", "ink", "ink")
    box(x + 1, y + 6, x + 23, y + 18, 9, 5, "leaf", "leaf_dark", "grass_dark")            -- body and hood
    box(x + 13, y + 5, x + 23, y + 19, 13, 14, "lake_light", "sky", "lake")               -- glass cab
    box(x + 12, y + 4, x + 24, y + 20, 2, 27, "leaf", "leaf_dark", "grass_dark")          -- roof
    box(x + 4, y + 11, x + 6, y + 13, 7, 14, "fur_dark", "ink", "ink")                    -- exhaust pipe
    boxAlpha = 1
  end,
  -- a tall corrugated grain bin with a pointed cap
  U = function(col, row, sx, sy)
    if world.furniture.outdoor("grain_bin", sx, sy, false, seeThrough(sx, sy, (col + row - 1) * T, 30, 60)) then return end
    local x, y = (col - 1) * T, (row - 1) * T
    boxAlpha = seeThrough(sx, sy, (col + row - 1) * T, 30, 60)
    box(x + 3, y + 3, x + 21, y + 21, 40, 0, "limestone", "limestone", "fur_grey")
    box(x + 6, y + 6, x + 18, y + 18, 5, 40, "fur_grey", "fur_grey", "fur_dark")
    box(x + 10, y + 10, x + 14, y + 14, 4, 45, "fur_dark", "fur_dark", "ink")
    boxAlpha = 1
  end,
  -- a bleached driftwood log lying on the sand
  L = function(col, row, sx, sy)
    love.graphics.setColor(1, 1, 1)
    if sprites.drawPainted("base.town_signs", (col * 3 + row) % 4 == 0 and "tangle" or "log", 0, sx, sy + 3, (col + row) % 2 == 0) then return end
    local x, y = (col - 1) * T, (row - 1) * T
    box(x + 2, y + 9, x + 22, y + 15, 5, 0, "driftwood", "limestone", "driftwood")
    box(x + 17, y + 6, x + 19, y + 9, 3, 2, "driftwood", "limestone", "driftwood")        -- a stub of branch
  end,

  -- The North Woods' wildlife spots (looks in data/places.lua)
  -- a limestone boulder: Gemini's painted one, or the small one drawn bigger
  e = function(col, row, sx, sy)
    love.graphics.setColor(1, 1, 1)
    -- (a painted shore has its fossil slabs in the painting, half buried in the sand)
    if here.fossils and require("src.shore_painting").has(here) then return end
    -- (on a shore full of fossils it's a flat slab instead: data/places.lua "fossils")
    if here.fossils and sprites.drawPainted("base.farm_rows", hash(col, row) % 2 == 0 and "fossil_spiral" or "fossil_shells", 0, sx, sy + 8) then return end
    -- (four different rocks, so they don't look stamped)
    local n = hash(col, row)
    if n % 5 > 0 and sprites.drawPainted("base.rocks", ({ "pale", "mossy", "boulder", "ledge" })[n % 5], 0, sx, sy + 6, n % 2 == 0, 0.75 + n % 4 * 0.09) then return end
    if sprites.drawPainted("base.boulder", "still", 0, sx, sy + 6) then return end
    love.graphics.push()
    love.graphics.translate(sx, sy + 4)
    love.graphics.scale(1.7)
    local ok = sprites.drawPainted("base.scenery", "boulder", 0, 0, 0)
    love.graphics.pop()
    if ok then return end
    local x, y = (col - 1) * T, (row - 1) * T
    box(x + 6, y + 7, x + 18, y + 17, 10, liftOf(col, row), "limestone", "fur_grey", "fur_dark")
  end,
  -- a mossy log (Gemini's log, tinted a little green)
  p = function(col, row, sx, sy)
    love.graphics.setColor(0.85, 1, 0.8)
    if sprites.drawPainted("base.scenery", "log", 0, sx, sy + 4) then return end
    local x, y = (col - 1) * T, (row - 1) * T
    box(x + 2, y + 9, x + 22, y + 15, 5, liftOf(col, row), "bark", "fur_dark", "grass_dark")
  end,
  -- an old dead snag: a winter tree, bare all year, a little grey
  V = function(col, row, sx, sy)
    if world.furniture.outdoor("snag", sx, sy, col % 2 == 0, seeThrough(sx, sy + 4, (col + row - 1) * T, 24, 60)) then return end
    love.graphics.setColor(0.8, 0.78, 0.74, seeThrough(sx, sy + 4, (col + row - 1) * T, 44, 70))
    if sprites.drawPainted("base.trees_winter", "bare", 0, sx, sy + 3) then return end
    local x, y = (col - 1) * T, (row - 1) * T
    box(x + 9, y + 9, x + 15, y + 15, 50, liftOf(col, row), "driftwood", "bark", "fur_dark")
  end,
  -- the fox den: a low mound of earth with a dark hole facing us
  I = function(col, row, sx, sy)
    if world.furniture.outdoor("fox_den", sx, sy) then return end
    love.graphics.setColor(palette.get("bark"))
    love.graphics.ellipse("fill", sx, sy + 2, 13, 6)
    love.graphics.setColor(palette.get("wheat"))
    love.graphics.ellipse("fill", sx - 1, sy, 11, 4.5)
    love.graphics.setColor(palette.get("ink"))
    love.graphics.ellipse("fill", sx + 2, sy + 2, 4.5, 3)
    love.graphics.setColor(1, 1, 1)
    sprites.drawPainted("base.scenery", "rock", 0, sx - 8, sy + 2)
  end,
  -- the beaver lodge: a dome of mud and sticks out in the pond
  F = function(col, row, sx, sy)
    if world.furniture.outdoor("beaver_lodge", sx, sy) then return end
    love.graphics.setColor(palette.get("fur_dark"))
    love.graphics.ellipse("fill", sx, sy + 2, 15, 7)
    love.graphics.setColor(palette.get("bark"))
    love.graphics.ellipse("fill", sx, sy - 2, 12, 8)
    love.graphics.setColor(palette.get("driftwood"))
    love.graphics.setLineWidth(1)
    local n = hash(col, row)
    for i = 0, 6 do              -- sticks poking out every which way
      local a = (n + i * 53) % 100 / 100 * math.pi
      local cx, cy = sx + math.cos(a) * 7, sy - 3 - math.sin(a) * 4
      love.graphics.line(cx - math.cos(a + 0.7) * 5, cy + math.sin(a + 0.7) * 2,
                         cx + math.cos(a + 0.7) * 5, cy - math.sin(a + 0.7) * 2)
    end
  end,
}

-- The farmhouse from outside, built from its plan of parts
-- (data/farmhouse.lua outside, Hans 2026-12-09): siding walls two storeys
-- high, windows, the front door, a porch with posts, railings and steps, a
-- gable roof and the chimney, plus whatever's broken (wear). Plain shapes in
-- palette colours for now; a painted look can be laid over the same parts later.
-- h = the house's footprint (map.house), alpha = see-through when Thea's behind it.
-- Baked pictures (Hans, 2026-12-10: the phone got very slow once the
-- farmhouse was built from parts). Something drawn from many small shapes
-- (the farmhouse is about 200 polygons, lines and boxes) is drawn once into
-- its own picture and then shown as that one picture every frame, which is
-- one drawing call instead of hundreds. It's drawn again only when stamp
-- changes (something about it changed) or the sharpness (drawRes) does.
-- id = a name for the thing; x0, y0, w, h = the screen box it fits in.
local baked = {}
-- Rooms' baked pictures (their floors and furniture, ids "room:<name>:...")
-- are let go once Thea hasn't been in that room for a while, so walking
-- through every shop in town doesn't fill the handheld's memory.
local roomSeen = {}
forgetOldRooms = function(name)
  local now = love.timer.getTime()
  roomSeen[name] = now
  for other, t in pairs(roomSeen) do
    if now - t > 5 then
      local prefix = "room:" .. other .. ":"
      for id, b in pairs(baked) do
        if id:sub(1, #prefix) == prefix then b.canvas:release(); baked[id] = nil end
      end
      roomSeen[other] = nil
    end
  end
end

drawBaked = function(id, stamp, x0, y0, w, h, alpha, drawFn)
  if stills.listening then stills.refuse(); return end     -- (src/stills.lua: drawn every frame)
  local b = baked[id]
  if not b or b.stamp ~= stamp or b.res ~= drawRes or b.x0 ~= x0 or b.y0 ~= y0 then
    local cw, ch = math.ceil(w * drawRes), math.ceil(h * drawRes)
    local canvas = b and b.canvas
    if canvas and (canvas:getWidth() ~= cw or canvas:getHeight() ~= ch) then canvas:release(); canvas = nil end
    if not canvas then
      canvas = love.graphics.newCanvas(cw, ch)
      canvas:setFilter("linear", "linear")
    end
    love.graphics.push("all")
    love.graphics.setCanvas(canvas)
    love.graphics.setShader()            -- (not the see-through circle: that's for showing it)
    love.graphics.clear(0, 0, 0, 0)
    love.graphics.origin()
    love.graphics.scale(drawRes)
    love.graphics.translate(-x0, -y0)
    drawFn()
    love.graphics.pop()
    b = { canvas = canvas, stamp = stamp, res = drawRes, x0 = x0, y0 = y0 }
    baked[id] = b
  end
  -- (the picture's colours are already multiplied by their see-through
  -- amount, so it's shown with the "premultiplied" blend)
  love.graphics.setColor(alpha, alpha, alpha, alpha)
  love.graphics.setBlendMode("alpha", "premultiplied")
  -- (the see-through circle must fade the colours too, for a baked picture)
  local fade = fadeShader and love.graphics.getShader() == fadeShader
  if fade then fadeShader:send("premul", 1) end
  love.graphics.draw(b.canvas, x0, y0, 0, 1 / drawRes, 1 / drawRes)
  if fade then fadeShader:send("premul", 0) end
  love.graphics.setBlendMode("alpha")
  love.graphics.setColor(1, 1, 1)
end

-- (tools can read the baked pictures, e.g. to make a painting guide of the farmhouse)
world.baked = baked

-- drawBaked for a thing standing on world rectangle x1..x2, y1..y2: works out
-- the screen box from its corners, plus "tall" screen units above (its height
-- and any hill lift) and a small margin for outlines.
bakeArea = function(id, stamp, x1, y1, x2, y2, tall, alpha, drawFn)
  local ax, ay = iso.point(x1, y1)        -- back corner (top of the diamond)
  local bx = iso.point(x2, y1)            -- right corner
  local cx, cy = iso.point(x2, y2)        -- front corner (bottom)
  local dx = iso.point(x1, y2)            -- left corner
  local x0 = math.floor(math.min(ax, bx, cx, dx)) - 4
  local xr = math.ceil(math.max(ax, bx, cx, dx)) + 4
  local y0 = math.floor(math.min(ay, cy) - tall) - 4
  local yb = math.ceil(math.max(ay, cy)) + 4
  drawBaked(id, stamp, x0, y0, xr - x0, yb - y0, alpha, drawFn)
end

local FARMHOUSE = require("data.farmhouse")
local function drawFarmhouseParts(h, alpha, railOnly)
  local o = FARMHOUSE.outside
  if not o then return false end
  local wear = {}
  for _, w in ipairs(FARMHOUSE.wear) do wear[w.kind] = wear[w.kind] or {}; table.insert(wear[w.kind], w) end
  local x0, y0, x1, y1 = h.x, h.y, h.x + h.w, h.y + h.h
  local doorCol = o.door.col
  local lift = liftOf(doorCol, (y1 / T))
  local H, R, ov = o.storey * o.storeys, o.roof, o.overhang
  local function pt(x, y, up)
    local sx, sy = iso.point(x, y)
    return sx, sy - lift - (up or 0)
  end
  local function colour(name, k) love.graphics.setColor(palette.get(name, (k or 1) * alpha)) end
  local function quad(name, ax, ay, au, bx, by, bu, cx, cy, cu, dx, dy, du)
    local p1x, p1y = pt(ax, ay, au)
    local p2x, p2y = pt(bx, by, bu)
    local p3x, p3y = pt(cx, cy, cu)
    local p4x, p4y = pt(dx, dy, du)
    colour(name)
    love.graphics.polygon("fill", p1x, p1y, p2x, p2y, p3x, p3y, p4x, p4y)
    return p1x, p1y, p2x, p2y, p3x, p3y, p4x, p4y
  end
  local function line(name, k, ax, ay, au, bx, by, bu)
    local p1x, p1y = pt(ax, ay, au)
    local p2x, p2y = pt(bx, by, bu)
    colour(name, k)
    love.graphics.line(p1x, p1y, p2x, p2y)
  end
  -- the porch railing and its posts (also drawn on their own, over Thea, when
  -- she's up on the porch: see drawPorchRail)
  local p = o.porch
  local px1, py1 = p.to * T, y1 + p.depth
  local function railing()
    local brokenRail = {}
    for _, w in ipairs(wear.rail or {}) do brokenRail[w.col] = true end
    for col = p.from, p.to do
      local cx0, cx1 = (col - 1) * T, col * T
      if col < p.steps or col > p.stepsTo then
        if brokenRail[col] then
          -- a broken section: one rail hanging down at an angle
          line("fence_dark", 1, cx0 + 2, py1 - 2, p.height + 12, cx1 - 6, py1 - 2, p.height + 3)
        else
          box(cx0, py1 - 3, cx1, py1 - 1.5, 1.5, lift + p.height + 11, "fence_light", "fence", "fence_dark")   -- top rail
          box(cx0, py1 - 3, cx1, py1 - 1.5, 1.5, lift + p.height + 3, "fence_light", "fence", "fence_dark")    -- bottom rail
          for k = 4, 20, 8 do                                                                     -- spindles
            box(cx0 + k, py1 - 3, cx0 + k + 1.5, py1 - 1.5, 8, lift + p.height + 3, "fence_light", "fence_light", "fence")
          end
        end
      end
    end
    for col = p.from - 1, p.to, 2 do                                    -- posts, every other tile
      local cx = math.min(col * T, px1 - 3)
      box(cx, py1 - 3, cx + 3, py1, p.roofAt - p.height, lift + p.height, "fence_light", "fence_light", "fence")
    end
  end

  -- the porch roof (the awning): also drawn over Thea while she's on the porch
  local function porchRoof()
    local px0 = (p.from - 1) * T
    quad(o.roofColour[1], px0 - 3, y1, p.roofAt + 5, px1 + 3, y1, p.roofAt + 5,
      px1 + 3, py1 + 3, p.roofAt, px0 - 3, py1 + 3, p.roofAt)
    line(o.roofColour[3], 1, px0 - 3, py1 + 3, p.roofAt, px1 + 3, py1 + 3, p.roofAt)
  end

  boxAlpha = alpha
  love.graphics.setLineWidth(1)
  if railOnly then
    railing()
    porchRoof()            -- solid (Hans tried it see-through and preferred solid)
    boxAlpha = 1
    return true
  end

  -- the walls, and the siding's board lines on the two faces we can see
  box(x0, y0, x1, y1, H, lift, o.walls[1], o.walls[2], o.walls[3])
  for k = 5, H - 2, 5 do
    line("driftwood", 0.35, x0, y1, k, x1, y1, k)
    line("driftwood", 0.35, x1, y0, k, x1, y1, k)
  end
  -- windows: a frame, then glass (or boards, where one is broken)
  local boarded = {}
  for _, w in ipairs(wear.window or {}) do boarded[w.wall .. w.at .. "," .. w.storey] = true end
  local function window(wall, at, storey)
    local base = (storey - 1) * o.storey + 13
    local a, b = (at - 1) * T + 6, (at - 1) * T + 18
    local function face(u, v, up) if wall == "south" then return x0 + u, y1, up else return x1, y0 + u, up end end
    local ax, ay, au = face(a - 1, 0, base - 1)
    local bx, by, bu = face(b + 1, 0, base - 1)
    local cx, cy, cu = face(b + 1, 0, base + 18)
    local dx, dy, du = face(a - 1, 0, base + 18)
    quad(o.trim, ax, ay, au, bx, by, bu, cx, cy, cu, dx, dy, du)
    ax, ay, au = face(a, 0, base); bx, by, bu = face(b, 0, base)
    cx, cy, cu = face(b, 0, base + 17); dx, dy, du = face(a, 0, base + 17)
    if boarded[wall .. at .. "," .. storey] then
      quad("fence", ax, ay, au, bx, by, bu, cx, cy, cu, dx, dy, du)
      for k = 3, 15, 5 do                      -- planks nailed across
        local px, py, pu = face(a, 0, base + k)
        local qx, qy, qu = face(b, 0, base + k + 2)
        line("bark", 1, px, py, pu, qx, qy, qu)
      end
    else
      quad("lake_light", ax, ay, au, bx, by, bu, cx, cy, cu, dx, dy, du)
      local mx, my, mu = face((a + b) / 2, 0, base)
      local nx, ny, nu = face((a + b) / 2, 0, base + 17)
      line(o.trim, 1, mx, my, mu, nx, ny, nu)  -- the frame's middle bar
    end
  end
  for storey = 1, o.storeys do
    for _, at in ipairs(o.windows.south) do
      if not (storey == 1 and x0 + (at - 1) * T == (doorCol - 1) * T) then window("south", at, storey) end
    end
    for _, at in ipairs(o.windows.east) do window("east", at, storey) end
  end
  -- the front door
  local dx0, dx1 = (doorCol - 1) * T + 6, (doorCol - 1) * T + 18
  quad(o.trim, dx0 - 1, y1, 0, dx1 + 1, y1, 0, dx1 + 1, y1, 31, dx0 - 1, y1, 31)
  quad("lake_dark", dx0, y1, 0, dx1, y1, 0, dx1, y1, 30, dx0, y1, 30)

  -- the porch: its floor, the steps by the door, posts, railings and its roof
  local px0 = (p.from - 1) * T
  box(px0, y1, px1, py1, p.height, lift, "fence_light", "fence", "fence_dark")
  local sx0, sx1 = (p.steps - 1) * T + 4, p.stepsTo * T - 4
  box(sx0, py1, sx1, py1 + 4, p.height - 2, lift, "fence_light", "fence", "fence_dark")
  box(sx0, py1 + 4, sx1, py1 + 8, p.height - 4, lift, "fence_light", "fence", "fence_dark")
  railing()
  porchRoof()

  -- the roof: a gable with its ridge running along the house; the north
  -- slope first (mostly hidden), the chimney, the east gable end, then the south slope
  local ym = (y0 + y1) / 2
  quad(o.roofColour[2], x0 - ov, ym, H + R, x1 + ov, ym, H + R, x1 + ov, y0 - ov, H, x0 - ov, y0 - ov, H)
  if o.chimney then
    -- it starts where it comes through the roof (so it doesn't paint over
    -- the walls below) and pokes up past the ridge
    local cx, cy = (o.chimney.col - 1) * T + 6, (o.chimney.row - 1) * T + 6
    local base = H + R * math.max(0, 1 - math.abs(cy - ym) / (ym - y0 + ov)) - 6
    box(cx, cy, cx + 12, cy + 12, H + R + 14 - base, lift + base, "barn_dark", "barn_red", "barn_dark")
  end
  do
    local ax, ay = pt(x1, y0, H)
    local bx, by = pt(x1, y1, H)
    local cx, cy = pt(x1, ym, H + R)
    colour(o.walls[3])
    love.graphics.polygon("fill", ax, ay, bx, by, cx, cy)
    for k = 4, R - 2, 5 do                     -- siding on the gable end too
      local f = 1 - k / R
      line("driftwood", 0.35, x1, ym - (ym - y0) * f, H + k, x1, ym + (y1 - ym) * f, H + k)
    end
  end
  quad(o.roofColour[1], x0 - ov, y1 + ov, H, x1 + ov, y1 + ov, H, x1 + ov, ym, H + R, x0 - ov, ym, H + R)
  for k = 1, 5 do                              -- rows of shingles
    local f = k / 6
    local yy, up = y1 + ov - (y1 + ov - ym) * f, H + R * f
    line(o.roofColour[3], 0.45, x0 - ov, yy, up, x1 + ov, yy, up)
  end
  for _, w in ipairs(wear.shingles or {}) do   -- a patch of missing shingles: bare boards
    local u0, u1 = x0 + (x1 - x0) * w.at, x0 + (x1 - x0) * w.at + 22
    quad("fence", u0, y1 + ov - (y1 + ov - ym) * 0.35, H + R * 0.35, u1, y1 + ov - (y1 + ov - ym) * 0.35, H + R * 0.35,
      u1, y1 + ov - (y1 + ov - ym) * 0.6, H + R * 0.6, u0, y1 + ov - (y1 + ov - ym) * 0.6, H + R * 0.6)
  end
  line(o.roofColour[3], 1, x0 - ov, ym, H + R, x1 + ov, ym, H + R)          -- the ridge
  line(o.roofColour[3], 1, x0 - ov, y1 + ov, H, x1 + ov, y1 + ov, H)        -- the eaves
  boxAlpha = 1
  return true
end

-- The farmhouse as one baked picture (see drawBaked). It's drawn again when
-- the farm changes (a repair might mend a window or the porch rail).
drawFarmhouse = function(h, alpha, railOnly)
  local o = FARMHOUSE.outside
  if not o then return false end
  if railOnly then return drawPorchRail() end
  -- the screen box the whole house fits in: its footprint with the porch,
  -- steps and roof overhang, from the ground up past the chimney
  local ov, top = o.overhang, o.storey * o.storeys + o.roof + 24
  local lift = liftOf(o.door.col, ((h.y + h.h) / T))
  local xs, ys = {}, {}
  for _, c in ipairs({ { h.x - ov, h.y - ov }, { h.x + h.w + ov, h.y - ov },
                       { h.x - ov, h.y + h.h + o.porch.depth + 12 }, { h.x + h.w + ov, h.y + h.h + o.porch.depth + 12 } }) do
    local sx, sy = iso.point(c[1], c[2])
    xs[#xs + 1], ys[#ys + 1] = sx, sy - lift
  end
  local x0 = math.floor(math.min(unpack(xs))) - 8
  local x1 = math.ceil(math.max(unpack(xs))) + 8
  local y0 = math.floor(math.min(unpack(ys)) - top) - 8
  local y1 = math.ceil(math.max(unpack(ys))) + 8
  -- the painted house, when the plan is the size it was made for
  -- (data/farmhouse.lua outside.painted); otherwise it's drawn from its parts
  farmhouseBox = { x0, y0, x1 - x0, y1 - y0 }
  local p = o.painted
  if sprites.farmhousePainted and p and p.cols * T == h.w and p.rows * T == h.h then
    local sx, sy = iso.point(h.x, h.y)
    farmhouseBox = { sx + p.left, sy - lift + p.top, p.w, p.h, painted = true }
    love.graphics.setColor(1, 1, 1, alpha)
    local img = sprites.farmhousePainted
    love.graphics.draw(img, farmhouseBox[1], farmhouseBox[2], 0, p.w / img:getWidth(), p.h / img:getHeight())
    love.graphics.setColor(1, 1, 1)
    return true
  end
  drawBaked("farmhouse", farm.version, x0, y0, x1 - x0, y1 - y0, alpha,
    function() drawFarmhouseParts(h, 1) end)
  return true
end

-- Things standing on the porch are lifted onto its floor (its height above
-- the ground), so Thea walks on the boards rather than sinking into them.
iso.liftAt = function(x, y)
  local lift = groundLift(x, y)
  -- on the flight of stairs: up to one storey (data/liftoff.lua storey)
  local rise = map.stairRise(x, y)
  if rise then return lift + rise * LIFT_DATA.storey end
  local p = FARMHOUSE.outside and FARMHOUSE.outside.porch
  if map.onPorch(x, y) then
    lift = lift + p.height
  elseif p and x >= (p.steps - 1) * T and x < p.stepsTo * T then
    -- on the steps in front of the door: part way up
    local below = y - (map.house.y + map.house.h + p.depth)   -- how far in front of the porch
    if below >= 0 and below < 8 then lift = lift + p.height * (1 - below / 8) end
  end
  return lift
end

-- The porch railing and its roof again, on their own, drawn over Thea while
-- she's up on the porch, so she stands behind the railing and under the roof (the rest of the house is one picture behind
-- her). Baked once like the house, in the same screen box.
drawPorchRail = function()
  if not farmhouseBox then return end
  local b = farmhouseBox
  -- with the painted house: the painting's own porch roof, cut out by
  -- tools/pack_farmhouse.py (same box as the house picture). Only the roof:
  -- the painting's railing doesn't line up with the model's, and cutting it
  -- out hid Thea's legs (Hans, 2026-12-14)
  if b.painted and sprites.farmhousePaintedRail then
    local img = sprites.farmhousePaintedRail
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(img, b[1], b[2], 0, b[3] / img:getWidth(), b[4] / img:getHeight())
    return
  end
  drawBaked("porch_rail", farm.version, b[1], b[2], b[3], b[4], 1,
    function() drawFarmhouseParts(map.house, 1, true) end)
end

-- The farmhouse furniture (src/map.lua HOUSE), as simple boxes for now:
-- the paintings (src/furniture.lua) are used first. Each gets its tile and the tile's
-- top-left corner in world pixels.
local HOUSE_THINGS = {
  T = function(col, row, x, y)
    box(x + 4, y + 4, x + 20, y + 20, 3, 9, "fence_light", "fence", "fence_dark")    -- table top
    box(x + 6, y + 16, x + 8, y + 18, 9, 0, "fence", "fence_dark", "fence_dark")      -- front legs
    box(x + 16, y + 16, x + 18, y + 18, 9, 0, "fence", "fence_dark", "fence_dark")
    box(x + 16, y + 6, x + 18, y + 8, 9, 0, "fence", "fence_dark", "fence_dark")
  end,
  -- another bed: a frame, a faded quilt and a pillow, two tiles long
  y = function(col, row, x, y)
    if map.letter(col, row - 1) == "y" then return end     -- drawn from its head end
    box(x + 3, y + 3, x + 21, y + 44, 6, 0, "fence_light", "fence", "fence_dark")
    box(x + 4, y + 14, x + 20, y + 43, 3, 6, "barn_red", "barn_dark", "barn_dark")
    box(x + 6, y + 5, x + 18, y + 12, 3, 6, "cream", "sand_light", "sand_light")
    box(x + 3, y + 2, x + 21, y + 4, 14, 0, "fence_light", "fence", "fence_dark")
  end,
  -- the kitchen counter, with a sink on the upper one
  u = function(col, row, x, y)
    box(x, y + 2, x + 16, y + 22, 14, 0, "cream", "limestone", "driftwood")
    if map.letter(col, row - 1) ~= "u" then
      box(x + 3, y + 6, x + 13, y + 16, 1, 14, "lake_dark", "lake_dark", "lake_dark")   -- the basin
      box(x + 1, y + 10, x + 3, y + 12, 6, 14, "limestone", "limestone", "driftwood")   -- the tap
    end
  end,
  -- the old fridge: tall, rounded-looking, a little yellowed
  i = function(col, row, x, y)
    box(x, y + 3, x + 16, y + 21, 34, 0, "wheat_light", "sand_light", "limestone")
    box(x + 15, y + 7, x + 17, y + 9, 8, 18, "limestone", "limestone", "driftwood")   -- handle
  end,
  C = function(col, row, x, y)
    box(x + 8, y + 8, x + 16, y + 16, 2, 7, "fence_light", "fence", "fence_dark")     -- seat
    box(x + 8, y + 8, x + 16, y + 10, 9, 9, "fence", "fence", "fence_dark")           -- back
    box(x + 9, y + 14, x + 10, y + 15, 7, 0, "fence", "fence_dark", "fence_dark")
    box(x + 14, y + 14, x + 15, y + 15, 7, 0, "fence", "fence_dark", "fence_dark")
  end,
  -- the sofa: three tiles of plaid cushions, with arms at each end
  o = function(col, row, x, y)
    box(x, y + 5, x + 24, y + 19, 7, 0, "barn_dark", "barn_red", "barn_dark")         -- seat
    box(x, y + 5, x + 24, y + 9, 9, 7, "barn_red", "barn_red", "barn_dark")           -- back
    if map.letter(col - 1, row) ~= "o" then box(x, y + 5, x + 4, y + 19, 11, 0, "barn_red", "barn_red", "barn_dark") end
    if map.letter(col + 1, row) ~= "o" then box(x + 20, y + 5, x + 24, y + 19, 11, 0, "barn_red", "barn_red", "barn_dark") end
  end,
  z = function(col, row, x, y)
    box(x + 3, y + 4, x + 21, y + 14, 30, 0, "fence", "fence_light", "fence_dark")
    for i, c in ipairs({ "lavender", "barn_red", "lake", "leaf", "wheat_dark" }) do   -- book spines
      box(x + 2 + i * 3, y + 12, x + 4 + i * 3, y + 14, 8, 4 + (i % 2) * 12, c, c, "ink")
    end
  end,
  q = function(col, row, x, y)
    box(x + 3, y + 1, x + 21, y + 11, 16, 0, "fence_dark", "fence", "bark")
    box(x + 6, y + 10, x + 18, y + 11, 1, 5, "wheat_dark", "wheat_dark", "wheat_dark")   -- drawer pulls
  end,
  -- the barn's hay, trough and nesting boxes: Gemini's paintings (data/painted.lua
  -- "base.town_props"), or plain boxes if they aren't loaded
  ["%"] = function(col, row, x, y)
    local sx, sy = iso.point(x + 12, y + 12)
    love.graphics.setColor(1, 1, 1)
    if sprites.drawPainted("base.town_props", "hay", 0, sx, sy + 6) then return end
    box(x + 3, y + 5, x + 21, y + 21, 14, 0, "wheat_light", "wheat", "wheat_dark")
  end,
  _ = function(col, row, x, y)
    local sx, sy = iso.point(x + 12, y + 12)
    love.graphics.setColor(1, 1, 1)
    if sprites.drawPainted("base.town_props", "trough", 0, sx, sy + 6) then return end
    box(x + 1, y + 6, x + 23, y + 18, 9, 0, "wheat", "fence", "fence_dark")
  end,
  ["#"] = function(col, row, x, y)
    local sx, sy = iso.point(x + 12, y + 8)
    love.graphics.setColor(1, 1, 1)
    if sprites.drawPainted("base.town_props", "nests", 0, sx, sy + 6) then return end
    box(x + 2, y + 0, x + 22, y + 12, 22, 0, "fence_light", "fence", "fence_dark")
  end,
  -- the greenhouse: raised beds of dark soil in plank frames, and a potting bench
  [":"] = function(col, row, x, y)
    box(x + 1, y + 1, x + 23, y + 23, 5, 0, "fence_light", "fence", "fence_dark")
    box(x + 3, y + 3, x + 21, y + 21, 1, 5, "soil_dark", "soil_dark", "soil_dark")
  end,
  [";"] = function(col, row, x, y)
    box(x + 1, y + 4, x + 13, y + 20, 12, 0, "fence_light", "fence", "fence_dark")
    if map.letter(col, row - 1) ~= ";" then
      box(x + 3, y + 6, x + 7, y + 10, 5, 12, "pumpkin", "barn_red", "barn_dark")      -- a clay pot
      box(x + 8, y + 12, x + 12, y + 16, 4, 12, "pumpkin", "barn_red", "barn_dark")
    else
      box(x + 3, y + 7, x + 11, y + 17, 3, 12, "leaf", "leaf_dark", "leaf_dark")      -- a seed tray
    end
  end,
  -- The bathroom (data/farmhouse.lua): an old clawfoot tub (two tiles, drawn
  -- from its left end), the toilet and a little sink
  ["{"] = function(col, row, x, y)
    if map.letter(col - 1, row) == "{" then return end
    box(x + 2, y + 5, x + 46, y + 20, 13, 0, "cream", "limestone", "driftwood")
    box(x + 5, y + 8, x + 43, y + 17, 1, 12, "fur_grey", "fur_grey", "fur_grey")     -- dry and dusty inside
    box(x + 40, y + 11, x + 43, y + 13, 7, 12, "fur_dark", "fur_dark", "ink")        -- the taps
  end,
  ["}"] = function(col, row, x, y)
    box(x + 6, y + 4, x + 18, y + 9, 18, 0, "cream", "limestone", "driftwood")       -- the tank
    box(x + 7, y + 9, x + 17, y + 19, 9, 0, "cream", "limestone", "driftwood")       -- the bowl
  end,
  ["|"] = function(col, row, x, y)
    box(x + 7, y + 4, x + 19, y + 12, 14, 0, "cream", "limestone", "driftwood")
    box(x + 9, y + 6, x + 17, y + 10, 1, 14, "lake_dark", "lake_dark", "lake_dark")  -- the basin
  end,
  -- the flight of stairs: steps rising toward the back wall, one storey
  -- over the tile (Thea is lifted to match: iso.liftAt), with a rail
  ["`"] = function(col, row, x, y)
    if map.onWall(col, row) then x = x + 3 end       -- right up to the wall
    if world.houseRooms.part("stairs", x, y) then return end
    -- six steps, each a tread with its riser, climbing toward the back
    -- wall; open underneath, on a slim stringer along the right side
    local top, n = LIFT_DATA.storey, 6
    local rise, run = top / n, 24 / n
    for i = 0, n - 1 do
      local y1 = y + 24 - i * run
      box(x + 19, y1 - run, x + 21, y1, rise * i, 0, "fence", "fence_dark", "fence_dark")          -- stringer
      box(x + 3, y1 - run, x + 21, y1, rise, rise * i, "fence_light", "fence", "fence_dark")        -- the step
    end
  end,
  -- the shower: a tiled tray with a glass screen and a shower head
  ['"'] = function(col, row, x, y)
    box(x + 2, y + 2, x + 22, y + 22, 2, 0, "cream", "limestone", "driftwood")       -- tray
    box(x + 2, y + 21, x + 22, y + 22, 30, 2, "sky", "sky", "lake")                   -- glass at the front
    box(x + 10, y + 2, x + 13, y + 4, 4, 28, "limestone", "limestone", "ink")          -- shower head
  end,
  -- the wood stove: an iron box, a fire door and a pipe
  K = function(_, _, x, y)
    box(x + 3, y + 3, x + 21, y + 21, 18, 0, "bark", "fence_dark", "ink")
    box(x + 15, y + 6, x + 18, y + 9, 22, 18, "driftwood", "bark", "ink")
    local fx, fy = iso.point(x + 12, y + 21)
    require("src.fires").stove(fx + 7, fy + 8)
  end,
  -- the fireplace: a stone hearth and chimney breast with a small fire
  ["@"] = function(col, row, x, y)
    local side, onTile = map.backTo(col, row)
    if onTile and side == "back" then y = y + 9 end     -- (up to the farmhouse's thin wall)
    if world.houseRooms.fireplace(x, y, side == "back") then return end
    box(x, y + 1, x + 12, y + 23, 34, 0, "limestone", "sand_light", "driftwood")      -- chimney breast
    box(x + 12, y + 4, x + 16, y + 20, 2, 0, "driftwood", "driftwood", "bark")         -- hearth stone
    local fx, fy = iso.point(x + 12, y + 12)
    love.graphics.setColor(palette.get("ink"))
    love.graphics.polygon("fill", fx - 2, fy - 2, fx + 6, fy + 2, fx + 6, fy - 10, fx - 2, fy - 14)
    local flicker = math.floor(love.timer.getTime() * 8) % 2
    love.graphics.setColor(palette.get(flicker == 0 and "pumpkin" or "carrot"))
    love.graphics.polygon("fill", fx, fy - 2, fx + 4, fy, fx + 4, fy - 6, fx, fy - 9)
  end,
  -- a shop counter: a wooden top on a panelled front (data/interiors.lua)
  -- (both are baked into one picture each: a few boxes become one drawing call)
  ["("] = function(col, row, x, y)
    bakeArea("room:" .. indoorName .. ":counter:" .. col .. "," .. row, 1, x, y, x + T, y + T, 20, 1, function()
      box(x + 3, y + 1, x + 19, y + 23, 15, 0, "fence", "fence_light", "fence_dark")
      box(x + 2, y, x + 20, y + 24, 2, 15, "bark", "fence_dark", "bark")
    end)
  end,
  -- shelves of goods: a tall wooden case with jars, sacks and tins on it
  [")"] = function(col, row, x, y)
   bakeArea("room:" .. indoorName .. ":shelves:" .. col .. "," .. row, 1, x, y, x + T, y + T, 34, 1, function()
    box(x + 2, y + 2, x + 22, y + 13, 30, 0, "fence_light", "fence", "fence_dark")
    -- (one row of goods per shelf, so it stays cheap to draw)
    local goods = { "pumpkin", "wheat", "lake_light", "apple", "leaf", "cream" }
    for shelf = 0, 2 do
      local c = goods[(col + row + shelf * 2) % #goods + 1]
      box(x + 4, y + 9, x + 20, y + 13, 5, 3 + shelf * 9, c, c, "ink")
    end
   end)
  end,
  -- a spiral staircase round a centre post (the lighthouse): step on to go up
  ["?"] = function(col, row, x, y)
    local cx, cy = x + 12, y + 12
    for i = 0, 7 do
      local a = i / 8 * math.pi * 2
      local tx, ty = cx + math.cos(a) * 8, cy + math.sin(a) * 8
      box(tx - 3, ty - 3, tx + 3, ty + 3, 2, 2 + i * 5, "fence_light", "fence", "fence_dark")
    end
    box(cx - 1.5, cy - 1.5, cx + 1.5, cy + 1.5, 44, 0, "fence", "fence_dark", "bark")    -- the post
  end,
  -- the hatch at the top of the spiral stairs (step in to go down)
  ["'"] = function(col, row, x, y)
    box(x + 3, y + 3, x + 21, y + 21, 0.5, 0, "ink", "ink", "ink")
    box(x + 3, y + 3, x + 5, y + 21, 6, 0, "fence", "fence", "fence_dark")              -- a rail on one side
  end,
  -- the great lamp: a brass base and a big glass lens, glowing
  ["\\"] = function(col, row, x, y)
    box(x + 6, y + 6, x + 18, y + 18, 10, 0, "wheat_dark", "wheat", "carrot_dark")
    box(x + 7, y + 7, x + 17, y + 17, 16, 10, "cream", "wheat_light", "wheat")
    local fx, fy = iso.point(x + 12, y + 12)
    local glow = 0.35 + 0.15 * math.sin(love.timer.getTime() * 2)
    love.graphics.setColor(palette.get("wheat_light", glow))
    love.graphics.circle("fill", fx, fy - 20, 14)
    love.graphics.setColor(1, 1, 1)
  end,
  -- the top step, under the floor above
  ["<"] = function(col, row, x, y)
    if map.letter(col, row + 1) == "`" then
      if map.onWall(col, row) then x = x + 3 end
      if world.houseRooms.part("landing", x, y) then return end
      -- a landing at the attic's height, on two posts
      box(x + 3, y + 2, x + 21, y + 24, 3, LIFT_DATA.storey - 3, "fence_light", "fence", "fence_dark")
      box(x + 19, y + 2, x + 21, y + 4, LIFT_DATA.storey - 3, 0, "fence", "fence", "fence_dark")      -- one slim post
      return
    end
    for i = 0, 4 do
      box(x + 2, y + 20 - i * 4.5, x + 22, y + 24 - i * 4.5, 6 + i * 6, 0, "fence_light", "fence", "fence_dark")
    end
  end,
  -- the top of the stairs: a gap in the front wall with the first steps going down
  [">"] = function(col, row, x, y)
    if map.onWall(col, row) then x = x + 3 end
    if world.houseRooms.part("well", x, y) then return end
    box(x + 2, y, x + 22, y + 4, 1, 0, "fence_dark", "fence_dark", "bark")
    box(x + 2, y + 5, x + 22, y + 9, 1, 0, "bark", "bark", "ink")
  end,
  -- rotten floorboards: a dark gap, and a rope strung round on two posts
  ["$"] = function(col, row, x, y)
    box(x + 3, y + 3, x + 21, y + 21, 0.5, 0, "ink", "ink", "ink")
    box(x + 5, y + 8, x + 19, y + 10, 0.5, 0.5, "bark", "bark", "bark")              -- a broken board
    if map.letter(col - 1, row) ~= "$" and map.letter(col, row - 1) ~= "$" then
      box(x + 1, y + 1, x + 3, y + 3, 14, 0, "fence", "fence", "fence_dark")          -- a post
      box(x + 1, y + 1, x + 48, y + 2, 1, 12, "wheat", "wheat", "wheat_dark")         -- the rope
    end
  end,
  -- a box of junk: a cardboard box with its flaps folded in, gone once sorted
  A = function(col, row, x, y)
    if map.boxGone(col, row) then return end
    local n = (col * 3 + row) % 3
    box(x + 4, y + 4, x + 20, y + 20, 12 + n * 2, 0, "wheat", "wheat_dark", "fence")
    box(x + 6, y + 11, x + 18, y + 13, 1, 12 + n * 2, "wheat_dark", "wheat_dark", "wheat_dark")   -- tape
    if n == 0 then box(x + 7, y + 7, x + 15, y + 15, 7, 14, "wheat_light", "wheat", "wheat_dark") end   -- one stacked on top
  end,
}

-- Furniture that never changes is baked into a picture each: one drawing
-- call instead of several boxes (the church's pews, the barn's hay)
for _, ch in ipairs({ "z", ":", ";", "%" }) do
  local draw = HOUSE_THINGS[ch]
  HOUSE_THINGS[ch] = function(col, row, x, y)
    bakeArea("room:" .. indoorName .. ":" .. ch .. col .. "," .. row, 1, x, y, x + T, y + T, 40, 1,
      function() draw(col, row, x, y) end)
  end
end
-- The paintings go first; the boxes are for when they aren't loaded
for ch, boxes in pairs(HOUSE_THINGS) do
  HOUSE_THINGS[ch] = function(col, row, x, y)
    local ok = world.furniture.draw(ch, col, row, x, y, indoorName)
    if not ok then boxes(col, row, x, y) end
    if ch == "\\" and ok then                   -- the great lamp's glow
      local fx, fy = iso.point(x + 12, y + 12)
      love.graphics.setColor(palette.get("wheat_light", 0.35 + 0.15 * math.sin(love.timer.getTime() * 2)))
      love.graphics.circle("fill", fx, fy - 20, 14)
      love.graphics.setColor(1, 1, 1)
    end
    -- seedlings coming up on Mum's potting bench: a tray for each of its tiles
    local tray = ch == ";" and indoorName == "greenhouse"
      and require("src.seedlings").trays[map.letter(col, row - 1) == ";" and 2 or 1]
    if tray then
      local px, py = iso.point(x + 7, y + 12)
      love.graphics.setColor(1, 1, 1)
      for i = -1, 1, 2 do
        -- (standing on the bench top: the painted bench is taller than the boxes)
        local top = ok and 23 or 14
        sprites.drawProduce(tray.crop .. "_seedling", math.floor(px) - 9 + i * 3, math.floor(py) - 13 - top + i * 2, 0.75)
      end
    end
  end
end

-- A burnt-down building (the barn at the start, Hans 2026-12-08): ash and
-- weeds inside, a strong limestone foundation round the edge with a gap at
-- the door, two charred corner posts still standing and fallen beams.
-- These boxes show only if the painting is missing. x1..x2, y1..y2 = its footprint
-- in world pixels.
local function drawRuinBoxes(b, x1, y1, x2, y2)
  -- ash and cinders over the floor
  love.graphics.setColor(palette.get("fur_dark", 0.7))
  iso.flat(function() love.graphics.rectangle("fill", x1 + 4, y1 + 4, x2 - x1 - 8, y2 - y1 - 8) end)
  love.graphics.setColor(palette.get("ink", 0.35))          -- darker cinders where the fire was hottest
  iso.flat(function() love.graphics.ellipse("fill", (x1 + x2) / 2 - 6, (y1 + y2) / 2, (x2 - x1) * 0.3, (y2 - y1) * 0.28) end)
  -- the foundation: knee-high limestone walls, 5 thick, a gap at the door
  local H, K = 10, 6
  local door
  for col = b.col1, b.col2 do
    if map.letter(col, b.row2 + 0) == "D" or map.letter(col, b.row2) == "D" then door = col end
  end
  local stone = { "limestone", "fur_grey", "fur_dark" }
  box(x1, y1, x2, y1 + K, H, 0, stone[1], stone[2], stone[3])                 -- back
  box(x1, y1, x1 + K, y2, H, 0, stone[1], stone[2], stone[3])                 -- left
  box(x2 - K, y1, x2, y2, H, 0, stone[1], stone[2], stone[3])                 -- right
  if door then                                                                -- front, either side of the doorway
    local dx1, dx2 = (door - 1) * T, door * T
    box(x1, y2 - K, dx1, y2, H, 0, stone[1], stone[2], stone[3])
    box(dx2, y2 - K, x2, y2, H, 0, stone[1], stone[2], stone[3])
  else
    box(x1, y2 - K, x2, y2, H, 0, stone[1], stone[2], stone[3])
  end
  -- fallen, charred beams lying across the floor
  box(x1 + 14, y1 + 30, x2 - 30, y1 + 34, 3, 0, "bark", "ink", "ink")
  box(x1 + 40, y1 + 12, x1 + 44, y2 - 20, 3, 0, "bark", "ink", "ink")
  -- two blackened corner posts, broken off at different heights
  box(x1 + 1, y1 + 1, x1 + 5, y1 + 5, 40, H, "bark", "ink", "ink")
  box(x2 - 5, y1 + 1, x2 - 1, y1 + 5, 22, H, "bark", "ink", "ink")
end

-- The garden shed as Thea finds it (Hans, 2026-12-09): weathered plank walls,
-- a sagging roof, and fallen boards across the front.
-- Boxes until there's a painting. x1..x2, y1..y2 = its footprint in world pixels.
local function drawBrokenShedBoxes(x1, y1, x2, y2)
  box(x1, y1, x2, y1 + 4, 22, 0, "fence_light", "fence", "fence_dark")          -- the low back wall
  box(x1, y1, x1 + 4, y2, 24, 0, "fence_light", "fence", "fence_dark")          -- the two sides
  box(x2 - 4, y1, x2, y2, 24, 0, "fence_light", "fence", "fence_dark")
  -- one roof, climbing in four steps to the open front
  local d = (y2 - y1) / 4
  for i = 0, 3 do box(x1 - 3, y1 + i * d, x2 + 3, y1 + (i + 1) * d, 3, 22 + i * 4, "barn_dark", "barn_dark", "ink") end
  -- fallen boards across the front
  box(x1 + 4, y2 + 2, x1 + 24, y2 + 5, 3, 0, "fence", "fence_dark", "ink")
  box(x1 + 10, y2 + 1, x1 + 13, y2 + 4, 16, 0, "fence_light", "fence", "fence_dark")
end

-- One tile of the greenhouse's painted glass walls (Gemini, 2026-12-24). b = its strip
-- (map.wallStrips). false for any other glass room, or if the pictures aren't there.
function world.glassWall(region, col, row, b)
  if region ~= "greenhouse" then return false end
  local r = map.rooms[region]
  local across, down = col - r.x / T - 1, row - r.y / T - 1      -- 1 = the first tile of floor
  local pose
  if b.notch then pose = b[1] == 0 and "end" or "post"
  elseif b.top then pose = "back" .. across
  elseif b.left then pose = "left" .. down
  elseif b[2] == 18 then pose = "front" .. (across > 3 and across - 1 or across)     -- (the door is the third tile)
  else pose = "side" .. down end
  local sx, sy = iso.point((col - 1) * T, (row - 1) * T)
  love.graphics.setColor(1, 1, 1)
  return sprites.drawPainted("base.glass_walls", pose, 0, sx, sy)
end

-- Paints the woods above and left of the place, and the farm's top and left
-- fences, into one ground square (x, y = its top-left corner on screen),
-- back to front. They are behind everything Thea can walk among.
bakeBehind = function(x, y)
  if perf.off.forest then return end
  local season = ({ spring = 1, summer = 2, autumn = 3, winter = 4 })[day.season().key]
  local list = {}
  for _, t in ipairs(forestTrees()) do
    if treeBehind(t) then
      local sx, sy = iso.point(t.wx, t.wy)
      local k = t.scale
      -- (a tree's picture: about 84 wide and 126 tall, times its size)
      if sx + 50 * k >= x and sx - 50 * k <= x + SQUARE and sy + 10 >= y and sy - 140 * k <= y + SQUARE then
        list[#list + 1] = { depth = t.wx + t.wy, draw = function()
          love.graphics.setColor(1, 1, 1)
          if not drawPaintedTree(nil, season, t.n, sx, sy + 3, t.n, k, true) then
            local image, quad = treePicture(nil, season, t.n)
            love.graphics.draw(image, quad, math.floor(sx), math.floor(sy) + 4, 0, k, k, 24, 72)
          end
        end }
      end
    end
  end
  if here == map.regions.farm then
    local function fence(col, row)
      if map.letter(col, row) ~= "f" or row > map.farmRows then return end
      local sx, sy = iso.point((col - 0.5) * T, (row - 0.5) * T)
      if sx + 30 >= x and sx - 30 <= x + SQUARE and sy + 20 >= y and sy - 40 <= y + SQUARE then
        list[#list + 1] = { depth = (col + row - 1) * T, draw = function() drawFence(col, row, true) end }
      end
    end
    for col = 1, here.cols do fence(col, here.first) end
    for row = here.first + 1, here.last do fence(1, row) end
  end
  table.sort(list, byDepth)
  for _, item in ipairs(list) do item.draw(); if pile.rest then pile.rest() end end
end

-- Both are many boxes, so each is drawn once into its own picture (bakeArea)
-- and shown as that one picture; drawn again only when the farm changes.
drawRuin = function(b, x1, y1, x2, y2)
  if drawBuildingArt("t_ruin", false, x1, y1, x2, y2) then return end      -- Gemini's painting
  bakeArea("ruin:" .. b.col1 .. "," .. b.row1, farm.version, x1, y1, x2, y2, 54, 1,
    function() drawRuinBoxes(b, x1, y1, x2, y2) end)
end
-- (once it's cleared it's the open workshop, src/workshop.lua)
drawBrokenShed = function(b, x1, y1, x2, y2)
  local alpha = boxAlpha      -- see-through while Thea is behind it
  if b.def.structure and drawStructure(b.def.structure .. "_broken",
      (b.col1 - 1) * T, (b.row1 - 1) * T, 0, false, alpha) then
    boxAlpha = 1
    return true
  end
  boxAlpha = 1
  bakeArea("shed:" .. b.col1 .. "," .. b.row1, farm.version, x1 - 4, y1 - 4, x2 + 4, y2 + 10, 34, alpha,
    function() drawBrokenShedBoxes(x1, y1, x2, y2) end)
end

-- The well, and the painted dock (data/repairs.lua "dock"), added to the
-- standing things. The dock is sorted at its landward end so Thea, walking
-- on it, is always drawn on top. (Its own function: standingThings can't
-- hold any more names.)
local function addYardThings(add, ctx, still)
  if here == map.regions.farm then require("src.yard_draw").draw(add, box, bakeArea, vis, liftOf, ctx.state.placing, ctx.state.target, still, drawRes) end   -- junk, pump, cold frames
  if still then require("src.ground_dress").addWeeds(add, here) end
  if not still then
    local shed = here == map.regions.farm and require("src.workshop")
    if shed and shed.building() then shed.draw(add, ctx, vis, liftOf(shed.building().col1, shed.building().row1), seeThrough) end
    return
  end
  add((wellTile.col - 0.5) * T, (wellTile.row - 0.5) * T, function() drawWellBox(wellTile.col, wellTile.row) end)
  if here ~= map.regions.farm or not (sprites.structures and sprites.structures.dock_mended) then return end
  for _, rep in ipairs(map.repairs) do
    if rep.kind == "dock" then
      local t = rep.tiles[1]
      local col, row = t[1], here.first + t[2] - 1
      local state = map.isMended(rep.id) and "_mended" or "_broken"
      add((col - 1) * T, (row - 1) * T - 1, function() drawStructure("dock" .. state, (col - 1) * T, (row - 1) * T, 0) end)
    end
  end
end

-- The still things, kept between frames (see standingThings): one set for
-- outdoors ("out") and one for each room on show (the farmhouse has two floors).
-- Each: list (being drawn), coming (being made), made (what list was made for)
local statics = { out = {} }
-- Shrubs and things lying on the ground, kept in one table (this file is near
-- Lua's limit of 200 names at its top level)
local shrubs = {}
-- Whether a shrub shows its fruit, worked out once a day (not every frame)
shrubs.fruitCache = { day = nil, of = {} }
function shrubs.fruit(p)
  local self = shrubs.fruitCache
  if self.day ~= day.number or plants.version ~= self.of.version then
    self.day, self.of = day.number, { version = plants.version }
  end
  local f = self.of[p]
  if f == nil then
    f = plants.inSeason(p, day.number) and plants.canPick(p, day.number) and true or false
    self.of[p] = f
  end
  return f
end

function shrubs.add(add)
  if perf.off.shrubs then return end
  for _, p in ipairs(map.plants) do
    if p.def.form == "shrub" and p.row >= vis.r1 - 2 and p.row <= vis.r2 + 2
       and p.col >= vis.c1 - 2 and p.col <= vis.c2 + 2 then
      local wx, wy = (p.col - 0.5) * T, (p.row - 0.5) * T
      add(wx, wy, function()
        local sx, sy = iso.point(wx, wy)
        local a = seeThrough(sx, sy + 4, wx + wy, 40, 50)
        love.graphics.setColor(1, 1, 1, a)
        local fruit = shrubs.fruit(p)
        sprites.drawPainted("base.shrubs", p.def.art .. (fruit and "_fruit" or ""), 0, sx, sy + 3)
      end)
    end
  end
  -- a pail hanging on each tapped tree (a small grey box on the trunk)
  for k, tap in pairs(plants.taps) do
    local col, row = k:match("(%-?%d+),(%-?%d+)")
    col, row = tonumber(col), tonumber(row)
    if row >= vis.r1 - 1 and row <= vis.r2 + 1 and col >= vis.c1 - 1 and col <= vis.c2 + 1 then
      local wx, wy = (col - 0.5) * T + 5, (row - 0.5) * T + 5
      add(wx, wy, function()
        local sx, sy = iso.point(wx, wy)
        if world.furniture.outdoor("sap_pail", sx, sy - groundLift(wx, wy) - 8) then return end
        box(wx - 3, wy - 3, wx + 3, wy + 3, 7, groundLift(wx, wy) + 8, "limestone", "driftwood", "bark")
      end)
    end
  end
end

-- Branches, stones and nuts lying on the farm: they lie flat, so they're all
-- drawn before anything standing (Thea, trees), branches first, then nuts.
-- Drawing them together lets LÖVE send each kind in one batch instead of one
-- drawing call per pickup between the trees (faster on the handheld).
function shrubs.drawPickups()
  if map.regionOfRow(vis.r1 + 1) ~= "farm" and map.regionOfRow(vis.r2 - 1) ~= "farm" then return end
  for pass = 1, 2 do
    for _, p in ipairs(pickups.list) do
      if (pass == 1) == (p.item == nil) and p.row >= vis.r1 and p.row <= vis.r2
         and p.col >= vis.c1 and p.col <= vis.c2 then
        iso.standAt(p.x, p.y + 6, function() pickups.drawOne(p) end)
      end
    end
  end
end

-- Everything on the farm that stays put: crops, trees, shrubs, the well and
-- the junk. standingThings asks for these only now and then and keeps them.
-- watch (a list, or nil) gets each crop with its stage, to notice it growing.
function stills.addThings(add, ctx, watch)
  -- crops and things lying on the ground
  eachVisiblePlot(function(plot)
    if plot.vineOf then
      add(plot.x, plot.y, function()
        iso.standAt(plot.x, plot.y + 8, function() farm.drawVine(plot) end)
      end)
    end
    local stage = farm.stage(plot)
    if plot.crop and watch then watch[#watch + 1] = { plot = plot, stage = stage } end
    if stage or plot.trellis then
      add(plot.x, plot.y, function()
        iso.standAt(plot.x, plot.y + 8, function() farm.drawCrop(plot) end)
      end)
    end
  end)
  addYardThings(add, ctx, true)
  -- fences: the old fence pictures, standing on their tiles for now
  -- trees: each kind has a picture for each season (data/trees.lua);
  -- on windy days they sway, leaning a little from the base of the trunk
  local season = ({ spring = 1, summer = 2, autumn = 3, winter = 4 })[day.season().key]
  local frame = season    -- the maple's picture, used in the forest too
  for i, tree in ipairs(map.trees) do
    -- (only trees that can be on screen, with room for their tall crowns)
    local across, down = (tree.col - tree.row) * 16, (tree.col + tree.row - 1) * 8     -- its foot on screen
    if across >= vis.x0 - 70 and across <= vis.x1 + 70 and down >= vis.y0 and down <= vis.y1 + 60
       and not (tree.plant and perf.off.shrubs) then     -- (speed test: no pawpaws or nut trees)
    local wx, wy = (tree.col - 0.5) * T, (tree.row - 0.5) * T
    local key = tree.col .. "," .. tree.row
    add(wx, wy, function()
      local sx, sy = iso.point(wx, wy)
      if farm.isStump(tree.col, tree.row) then
        -- just a stump until it sprouts again
        love.graphics.setColor(1, 1, 1)
        stills.sprite(isoSheet, isoQuads[52], math.floor(sx) - 16, math.floor(sy) - 24, 0, K, K)
        return
      end
      local lean = 0
      if weather.today.wind then lean = 0.06 * math.sin(love.timer.getTime() * 2.2 + i) end
      local shake = shaking[key]
      if stills.listening and shake and shake > 0 then stills.refuse(); return end
      if shake and shake > 0 then
        shaking[key] = shake - love.timer.getDelta()
        lean = lean + 0.05 * math.sin(shake * 60) * shake / 0.35
      end
      love.graphics.setColor(1, 1, 1, seeThrough(sx, sy + 4, wx + wy, 70, 120))
      -- painted: only a chop shakes it smoothly; the wind steps its pictures
      local shook = shake and shake > 0
      if shook then love.graphics.push(); love.graphics.translate(math.sin((shake or 0) * 60) * shake * 4, 0) end
      local painted = drawPaintedTree(tree.letter, season, nil, sx, sy + 3, i, nil, nil,
        tree.plant and shrubs.fruit(tree.plant))
      if shook then love.graphics.pop() end
      if tree.plant and not painted then
        local art = tree.plant.def.art
        stills.sprite(sprites.nativeTreesImage, sprites.nativeTrees[art.row][season],
          math.floor(sx), math.floor(sy) + 4, 0, art.scale, art.scale, 24, 72, lean, 0)
      elseif not painted then
        local image, quad = treePicture(tree.letter, season)
        stills.sprite(image, quad,
          math.floor(sx), math.floor(sy) + 4, 0, 1, 1, 24, 72, lean, 0)
      end
    end)
    end
  end

  -- shrubs (data/plants.lua): the painted shrub sheet, showing its berries,
  -- nuts or flowers while they're in season. The sheet itself changes with the
  -- time of year (data/painted.lua "looks"). A tapped tree shows its pail.
  shrubs.add(add)
end

local function standingThings(ctx)
  -- only things in the same place as Thea (the farm and its woods, the
  -- house, or the village and its woods)
  local function sameplace(wy)
    local row = math.floor(wy / T) + 1
    local region = map.regionOfRow(row)
    if ctx.inside then return region == indoorName end
    local r = region and map.regions[region]
    return not (r and r.indoors) and row >= here.first - ringOf(here) and row <= here.last + ringOf(here)
  end
  local list = { here = sameplace }
  local function add(wx, wy, fn)
    if sameplace(wy) then table.insert(list, { depth = iso.depth(wx, wy), draw = fn }) end
  end

  -- up on the porch, the railing is drawn again just in front of her
  if ctx.region == "farm" and map.onPorch(player.x, player.y) then
    add(player.x, player.y + 0.01, function() drawFarmhouse(map.house, 1, true) end)
  end
  local perch = player.perch       -- up on a crag (src/climb.lua): in front of its rock, and lifted onto it
  local standX, standY = player.x, player.y
  if player.resting then standX, standY = require("src.rest").seat() end   -- just in front of the armchair
  if player.sitting then standX, standY = player.sitting.wx, player.sitting.wy + 0.5 end
  add(standX, standY + (perch and 1 or 0), function()
    if perch then
      love.graphics.push()
      love.graphics.translate(perch.across, -perch.lift)
      iso.standSmooth(player.x, player.y, player.draw)
      love.graphics.pop()
      return
    end
    if player.resting and require("src.rest").draw() then return end
    if player.sitting and require("src.sit").draw() then return end
    if player.soaking then
      local sx, sy = iso.point(player.x, player.y)
      require("src.hot_spring").drawSoaker(sx, sy - iso.liftAt(player.x, player.y))
      return
    end
    -- just through a lift-off door: she's drawn where she was, sliding to
    -- where she is now with the camera, so she walks through rather than
    -- jumping (Hans, 2026-12-25; src/liftoff.lua walkedThrough)
    local lo = package.loaded["src.liftoff"]
    if lo and (lo.shiftX ~= 0 or lo.shiftY ~= 0) then
      local ax, ay = iso.point(lo.shiftX, lo.shiftY)
      local bx, by = iso.point(0, 0)
      love.graphics.push()
      love.graphics.translate(ax - bx, ay - by)
      iso.standSmooth(player.x, player.y, player.draw)
      love.graphics.pop()
    else
      iso.standSmooth(player.x, player.y, player.draw)
    end
    -- carrying a crate: a small wooden box held in front of her, slats and all
    if catching.crate then
      local fx, fy = player.facingVector()
      local x, y = player.x + fx * 6, player.y + fy * 6
      local lift = groundLift(player.x, player.y) + 12
      box(x - 6, y - 6, x + 6, y + 6, 9, lift, "fence_light", "fence", "fence_dark")
      box(x - 6, y - 6, x + 6, y + 6, 1, lift + 4, "fence_dark", "fence_dark", "fence_dark")   -- a slat gap
    end
  end)
  require("src.wildlife_draw")(add, player)
  require("src.shy_animals").draw(add)
  require("src.livestock").draw(add)
  require("src.cutscene").addAnimals(add, iso.standAt)
  add(raccoon.x, raccoon.y, function() iso.standAt(raccoon.x, raccoon.y, raccoon.draw) end)
  for _, a in ipairs(critters.list) do
    if a.state ~= "away" then
      local function drawPet()
        iso.standAt(a.x, a.y, function() critters.drawOne(a) end)
      end
      -- Keep Thea in front when a larger companion overlaps her on screen.
      local dx, dy = iso.point(a.x-player.x, a.y-player.y)
      if a.look == "grand" and sameplace(a.y) and math.abs(dx)<32 and dy>=0 and dy<48 then
        table.insert(list, {depth=iso.depth(player.x,player.y)-0.01, draw=drawPet})
      else
        add(a.x, a.y, drawPet)
      end
    end
  end

  -- (branches, stones and nuts lying about: drawn flat before everything
  -- standing, in drawPickups)
  if not ctx.inside and not plantsBaked then addWildPlants(add, ctx); waterside.addPlants(add, ctx) end

  -- the well, the furniture and the bee hotel
  -- the well and the furniture, as simple boxes in the isometric view
  local function at(col, row) return (col - 1) * T, (row - 1) * T end
  addYardThings(add, ctx, false)          -- (what moves; the rest is in stills.addThings)
  do
    local x, y = at(bedTile.col, bedTile.row)
    x, y = x - 20, y - 20              -- tucked into the corner (see map.lua)
    add(x + 12, y + 24, function()
      -- (two strips, one for each tile of its length)
      if world.furniture.draw("y", bedTile.col, bedTile.row, x, y) then
        world.furniture.draw("y", bedTile.col, bedTile.row + 1, x, y + T)
        return
      end
      box(x + 2, y + 2, x + 22, y + 46, 6, 0, "fence_light", "fence", "fence_dark")     -- frame
      box(x + 3, y + 14, x + 21, y + 45, 3, 6, "lavender_light", "grape", "grape")     -- quilt
      box(x + 5, y + 4, x + 19, y + 12, 3, 6, "cream", "sand_light", "sand_light")      -- pillow
      box(x + 2, y + 1, x + 22, y + 3, 14, 0, "fence_light", "fence", "fence_dark")     -- headboard
    end)
  end
  -- the bee hotel: a little wooden box of hollow stems on a post
  local function hotel(col, row)
    local x, y = at(col, row)
    local lift = liftOf(col, row)
    if world.farmThing("bee_hotel", x + 12, y + 12, lift) then return end
    box(x + 10, y + 10, x + 14, y + 14, 14, lift, "fence", "fence", "fence_dark")
    box(x + 5, y + 7, x + 19, y + 17, 14, lift + 14, "wheat_dark", "fence_light", "fence")
    local fx, fy = iso.point(x + 12, y + 17)
    love.graphics.setColor(palette.get("ink"))
    for i = 0, 2 do for j = 0, 1 do
      love.graphics.rectangle("fill", math.floor(fx - 7 + i * 3 + j), math.floor(fy - lift - 24 + j * 4 - i * 1.5), 1, 1)
    end end
    box(x + 3, y + 5, x + 21, y + 19, 2, lift + 28, "barn_red", "barn_dark", "barn_dark")
  end
  -- the stakes for a new field (the neighbour ploughs it at dawn)
  if ctx.state.ploughOrder then
    local o = ctx.state.ploughOrder
    local ow, oh = o.w or o.size, o.h or o.size     -- older saves: a square { size }
    for _, c in ipairs({ { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } }) do
      local x, y = (o.col - 1 + c[1] * ow) * T, (o.row - 1 + c[2] * oh) * T
      x, y = x + (c[1] == 0 and 2 or -2), y + (c[2] == 0 and 2 or -2)
      local col, row = math.floor(x / T) + 1, math.floor(y / T) + 1
      add(x, y, function()
        local lift = liftOf(col, row)
        if world.farmThing("stake", x, y, lift) then return end
        box(x - 1, y - 1, x + 1, y + 1, 12, lift, "fence_light", "fence", "fence_dark")
        box(x - 1, y - 1, x + 1, y + 1, 2, lift + 10, "maple", "barn_red", "barn_dark")   -- a red rag on top
      end)
    end
  end
  if ctx.state.beeHotel then
    local h = ctx.state.beeHotel
    add((h.col - 0.5) * T, (h.row - 0.5) * T, function() hotel(h.col, h.row) end)
  end
  -- Thea's beehive (src/bees.lua): white boxes on a wooden stand, with a
  -- tin lid and a dark entrance slot. It lives in the deterrents' drawing
  -- table (made here, earlier than before) rather than a new local: this
  -- function is close to Lua's limit on locals.
  local drawDeterrent = { ["base.beehive"] = function(col, row)
    local x, y = at(col, row)
    local lift = liftOf(col, row)
    local sx, sy = iso.point(x + 12, y + 12)
    if world.furniture.outdoor("beehive", sx, sy - lift) then return end
    box(x + 6, y + 8, x + 18, y + 16, 3, lift, "fence", "fence_dark", "bark")
    box(x + 6, y + 8, x + 18, y + 16, 14, lift + 3, "cream", "sand_light", "limestone")
    box(x + 5, y + 7, x + 19, y + 17, 2, lift + 17, "limestone", "limestone", "driftwood")
    local ex, ey = iso.point(x + 12, y + 16)
    love.graphics.setColor(palette.get("ink"))
    love.graphics.rectangle("fill", math.floor(ex - 3), math.floor(ey - lift - 5), 6, 1)
  end }
  if require("src.bees").hive then
    local h = require("src.bees").hive
    add((h.col - 0.5) * T, (h.row - 0.5) * T, function() drawDeterrent["base.beehive"](h.col, h.row) end)
  end
  -- a scarecrow: a post with cross-stick arms, an old red shirt, a sack
  -- head and a straw hat, all simple boxes. Its arms sway on windy days.
  -- (Gemini's painting is used first; the boxes are for when it isn't loaded)
  local function scarecrow(col, row)
    local x, y = at(col, row)
    local lift = liftOf(col, row)
    local px, py = iso.point(x + 12, y + 12)
    love.graphics.setColor(1, 1, 1)
    if sprites.drawPainted("base.scarecrow", "still", 0, px, py - lift + 2) then return end
    local sway = weather.today.wind and math.floor(math.sin(love.timer.getTime() * 3 + col) * 1.5 + 0.5) or 0
    box(x + 11, y + 11, x + 13, y + 13, 30, lift, "fence", "fence", "fence_dark")                      -- post
    box(x + 3, y + 11 + sway, x + 21, y + 13 + sway, 2, lift + 19, "fence_light", "fence", "fence_dark") -- arms
    box(x + 8, y + 9, x + 16, y + 15, 11, lift + 10, "apple", "barn_red", "barn_dark")                  -- shirt
    box(x + 9, y + 10, x + 15, y + 14, 6, lift + 22, "sand_light", "sand_light", "limestone")           -- head
    local ex, ey = iso.point(x + 10, y + 14)                                                             -- eyes
    love.graphics.setColor(palette.get("ink"))
    love.graphics.rectangle("fill", math.floor(ex), math.floor(ey - lift - 26), 1, 1)
    love.graphics.rectangle("fill", math.floor(ex + 3), math.floor(ey - lift - 25), 1, 1)
    box(x + 6, y + 7, x + 18, y + 17, 1, lift + 28, "wheat", "wheat_dark", "wheat_dark")               -- hat brim
    box(x + 9, y + 10, x + 15, y + 14, 3, lift + 29, "wheat_light", "wheat", "wheat_dark")             -- hat crown
  end
  -- a wind chime: a post with a little roof bar and four hollow wood tubes
  -- hanging from it. The tubes swing a little; on windy days, a lot.
  local function windChime(col, row)
    local x, y = at(col, row)
    local lift = liftOf(col, row)
    local swing = weather.today.wind and 2 or 0.6
    local t = love.timer.getTime()
    -- (painted: on a windy day it swings between its two pictures)
    if world.farmThing(weather.today.wind and math.sin(t * 2.5 + col) > 0 and "chime_blown" or "chime", x + 12, y + 12, lift) then return end
    box(x + 11, y + 11, x + 13, y + 13, 24, lift, "fence", "fence", "fence_dark")                      -- post
    box(x + 5, y + 11, x + 19, y + 13, 2, lift + 24, "fence_light", "fence", "fence_dark")             -- top bar
    for i = 0, 3 do
      local tx = x + 5 + i * 4
      local dx = math.floor(math.sin(t * 2.5 + i * 1.7 + col) * swing + 0.5)
      box(tx + dx, y + 11, tx + dx + 2, y + 13, 10 - (i % 2) * 3, lift + 12 + (i % 2) * 3,
        "sand_light", "sand_light", "limestone")                                                       -- tubes
    end
  end
  drawDeterrent["base.wind_chime"] = windChime
  for _, d in ipairs(deterrents.list) do
    local draw = drawDeterrent[d.id] or scarecrow
    add((d.col - 0.5) * T, (d.row - 0.5) * T, function() draw(d.col, d.row) end)
  end
  -- while carrying the bee hotel or a deterrent: a preview where it would go
  local t = ctx.state.target
  if t.kind == "place" and ctx.state.placing~="base.coop" and not ctx.doorway and not farm.coverDefs[ctx.state.placing or ""] then
    add((t.col - 0.5) * T, (t.row - 0.5) * T, function()
      if not t.label then return end
      if ctx.state.placing == "base.bee_hotel" then hotel(t.col, t.row)
      else (drawDeterrent[ctx.state.placing] or scarecrow)(t.col, t.row) end
    end)
  end

  -- the house from outside (drawn for the isometric view by the sprite
  -- script; HOUSE_ISO_ORIGIN is where world point 0, 0 sits in its picture).
  -- It's sorted by the middle of its plot.
  local h = map.house
  -- (with the roof lifted off, main.lua draws the house last, fading: world.drawHouseOver)
  if not ctx.hideHouse then add(h.x + h.w / 2, h.y + h.h / 2, function()
    local hx, hy = iso.point(h.x + h.w, h.y + h.h)
    local alpha = seeThrough(hx - 16, hy, h.x + h.w / 2 + h.y + h.h / 2, 150, 110)
    -- built from its plan of parts (data/farmhouse.lua); Gemini's painting
    -- or the old picture are kept as fall-backs
    if drawFarmhouse(h, alpha) then
      -- (drawn from parts)
    elseif not drawBuildingArt("farmhouse", false, h.x, h.y, h.x + h.w, h.y + h.h, alpha) then
      love.graphics.setColor(1, 1, 1, alpha)
      love.graphics.draw(sprites.houseIsoImage, -HOUSE_ISO_ORIGIN[1], -HOUSE_ISO_ORIGIN[2])
    end
  end) end
  -- a signpost just outside the farm's gap in the top fence: the road to town
  if ctx.region == "farm" then
    local x, y = (map.farmExit.c2 + 0.5) * T, -T + 6
    add(x + 4, y + 4, function()
      if world.farmThing("sign", x + 4, y + 4, 0) then return end
      box(x + 3, y + 3, x + 5, y + 5, 22, 0, "fence_light", "fence", "fence_dark")         -- post
      box(x - 4, y - 16, x + 4, y + 4, 6, 14, "cream", "sand_light", "fence_dark")          -- arm pointing north
    end)
  end

  -- a signpost by a wild place's road out (data/places.lua "sign"), so the
  -- way back to the area map is easy to find: a post with two arms, one
  -- pointing out along the road
  local here = map.regions[ctx.region]
  local def = here and here.place and placesData.places[here.place]
  if def and def.sign then
    local x, y = (def.sign[1] - 0.5) * T, (here.first - 1 + def.sign[2] - 0.5) * T
    add(x, y, function()
      local lift = liftOf(def.sign[1], here.first - 1 + def.sign[2])
      if world.farmThing("signs", x, y, lift) then return end
      box(x - 1, y - 1, x + 1, y + 1, 26, lift, "fence_light", "fence", "fence_dark")               -- post
      box(x - 14, y - 2, x + 2, y + 2, 6, lift + 18, "cream", "sand_light", "fence_dark")          -- arm: out west
      box(x - 2, y - 2, x + 2, y + 10, 5, lift + 10, "sand_light", "wheat_light", "fence_dark")     -- arm: into the woods
    end)
  end

  -- a test scene's animals, standing still (data/places.lua "props")
  for _, pr in ipairs(def and def.props or {}) do
    local x, y = (pr[3] - 0.5) * T, (here.first - 1 + pr[4] - 0.5) * T
    add(x, y, function()
      local sx, sy = iso.point(x, y)
      love.graphics.setColor(1, 1, 1)
      sprites.drawPainted(pr[1], pr[2], 0, sx, sy - liftOf(pr[3], here.first - 1 + pr[4]))
    end)
  end

  -- the villagers (data/villagers.lua): Gemini's painted townspeople, with
  -- a chunky little hop while they walk and their talking picture while
  -- they chat; stand-in figures made of boxes if the painting is missing
  if ctx.region == "village" then
    -- (Fivesday market customers, src/farmers_market.lua, and the weekend's
    -- visitors, src/town_crowd.lua, are drawn the same way)
    local people = villagers.list
    local fm = require("src.farmers_market")
    local visitors = require("src.town_crowd").list
    if #fm.customers + #visitors > 0 then
      people = {}
      for _, v in ipairs(villagers.list) do people[#people + 1] = v end
      for _, c in ipairs(fm.customers) do c.present = true; people[#people + 1] = c end
      for _, v in ipairs(visitors) do people[#people + 1] = v end
    end
    for _, v in ipairs(people) do
      local vx, vy = iso.point(v.x, v.y)
      if v.present and onScreen(vx, vy, ctx.camX, ctx.camY, ctx.view, 40, ctx.viewW) then
        add(v.x, v.y, function()
          local x, y = math.floor(v.x), math.floor(v.y)
          local bob = v.moving and (math.floor(love.timer.getTime() * 4 + #v.id) % 2) or 0
          local sheet = v.def.sheet or "base.villagers"
          if v.def.painted and sprites.hasPainted(sheet) then
            local sx, sy = iso.point(v.x, v.y)
            sy = sy - groundLift(v.x, v.y)
            love.graphics.setColor(1, 1, 1)
            if v.def.wash then        -- a pale wash of colour, half strength
              local r, g, b = palette.get(v.def.wash)
              love.graphics.setColor((1 + r) / 2, (1 + g) / 2, (1 + b) / 2)
            end
            local pose = (v.talking or 0) > 0 and v.def.painted .. "_talk" or v.def.painted
            if v.moving then        -- a step, then feet together; their back when they head up the screen
              pose = v.def.painted .. (v.facingUp and "_walk_back" or "_walk")
            end
            sprites.drawPainted(sheet, pose, love.timer.getTime() + #v.id / 4, sx, sy - bob, not v.facingRight,
              paintedData.sheets[sheet].size)
            return
          end
          local l = v.def.look
          box(x - 3, y - 2, x + 3, y + 2, 10, 0, l.trousers, l.trousers, "ink")            -- legs
          box(x - 4, y - 3, x + 4, y + 3, 11, 10 + bob, l.shirt, l.shirt, "ink")           -- body
          box(x - 3, y - 3, x + 3, y + 3, 8, 21 + bob, l.skin, l.skin, "skin_shade")       -- head
          box(x - 3, y - 3, x + 3, y + 3, 3, 28 + bob, l.hair, l.hair, l.hair)             -- hair
        end)
      end
    end
  end

  -- Thea's Fivesday market stall (src/farmers_market.lua): what's in her
  -- crates, laid out on her market table, a little smaller (like the farm stand)
  local fmStall = ctx.region == "village" and require("src.farmers_market").stall
  if fmStall then
    local mdata = require("data.farmers_market")
    local col, row = mdata.stall[1], map.regions.village.first - 1 + mdata.stall[2]
    local tx, ty = (col - 0.5) * T, (row - 0.5) * T
    add(tx, ty + 1, function()
      local x, y = (col - 1) * T, (row - 1) * T
      -- along the counter, from its left end (world pixels from the tile's corner)
      local spots = { { -17, 13 }, { -6, 13 }, { 5, 13 }, { 16, 13 } }
      for i, c in ipairs(fmStall.crates) do
        if c.crop and #c.units > 0 and spots[i] then
          local px, py = iso.point(x + spots[i][1], y + spots[i][2])
          py = py - groundLift(x + spots[i][1], y + spots[i][2]) - 17      -- (the counter's height)
          love.graphics.setColor(1, 1, 1)
          sprites.drawProduce(c.crop, math.floor(px) - 7, math.floor(py) - 11, 0.6)
        end
      end
    end)
  end

  -- Things that stand still (the forest ring, fences, walls, buildings,
  -- the mailbox and stand) are worked out together with the ground picture
  -- and kept until it's redrawn: looking at every tile on screen each frame
  -- was slow on the handheld. They're drawn at their own depth, slotted
  -- between the things that move, so Thea still walks behind and in front.
  -- (A room's are kept too, but worked out again every second.)
  -- (kept for an area a little bigger than the view, and worked out again
  -- when the view nears its edge, the farm changes, a crop grows to its next
  -- picture, or every ten seconds just in case. src/stills.lua draws them in
  -- groups; the mailbox, the farm stand and buildings are drawn fresh each frame)
  local useCache = plantsBaked or ctx.inside
  local slot = ctx.inside and ctx.region or "out"
  statics[slot] = statics[slot] or {}
  local kept = statics[slot]
  local now = love.timer.getTime()
  -- must = the kept list can't be shown at all (another place, off its edge...);
  -- stale = it can for now, while a fresh one is made over the next few frames
  local must, stale = true, false
  if useCache and kept.list then
    local m = kept.made
    local left, top = ctx.camX - m.x, ctx.camY - m.y       -- how far the view is from its edges
    local right, bottom = m.w - left - (ctx.viewW or ctx.view), m.h - top - ctx.view
    local room = math.min(left, top, right, bottom)
    must = room < 0 or m.version ~= squaresVersion or m.region ~= ctx.region or m.hidden ~= ctx.hideBuilding
      or m.res ~= iso.res
    statics.checkGrowth(kept, now)
    stale = room < 32 or m.farmVersion ~= farm.version or now - m.at > (ctx.inside and 1 or 10) or kept.grown or m.day ~= day.number
      or m.plants ~= plants.version or m.wind ~= weather.today.wind
  end
  if must and useCache then stills.retire(kept.coming); kept.coming = nil end
  if must or (stale and not kept.coming) then
    local target = useCache and {} or list
    -- still = true: src/stills.lua may keep its picture (only for things whose
    -- drawing function follows the rules at the top of that file)
    local function sadd(wx, wy, fn, still)
      if sameplace(wy) then target[#target + 1] = { depth = iso.depth(wx, wy), draw = fn, still = still } end
    end
    local function keepable(wx, wy, fn) sadd(wx, wy, fn, true) end
    local sctx = ctx
    if useCache then       -- the whole area of the ground picture, not just the view
      local margin = 64
      sctx = setmetatable({ camX = math.floor(ctx.camX - margin), camY = math.floor(ctx.camY - margin),
                            view = math.ceil(ctx.view) + 2 * margin,
                            viewW = math.ceil(ctx.viewW or ctx.view) + 2 * margin }, { __index = ctx })
      findVisible(sctx)
    end
    local frame = ({ spring = 1, summer = 2, autumn = 3, winter = 4 })[day.season().key]   -- the woods' picture
    local watch = useCache and {} or nil
    if not ctx.inside then stills.addThings(keepable, sctx, watch) end
    if not ctx.inside and not perf.off.forest then addForest(keepable, sctx, frame) end

    -- the village buildings (data/village.lua): simple boxes for now, a wall
    -- block with a stepped roof, a door and two windows facing the street.
    -- Stand-ins until ChatGPT draws them.
    if not sctx.inside then
      for _, b in ipairs(map.buildings) do
        local def = b.def
        local x1, y1 = (b.col1 - 1) * T + 2, (b.row1 - 1) * T + 2
        local x2, y2 = b.col2 * T - 2, b.row2 * T - 2
        -- on a hillside it stands on its levelled ground (src/map.lua)
        local lift = (b.height or 0) * LEVEL * (here.lift or 1)
        -- (the building whose roof is lifted off is drawn later, fading: main.lua drawLifted)
        -- (only buildings that can be on screen: the town has 55. The room
        -- above is for a roof or tower taller than its footprint is wide)
        local leftX = iso.point(x1, y2)
        local rightX = iso.point(x2, y1)
        local _, topY = iso.point(x1, y1)
        local _, bottomY = iso.point(x2, y2)
        local seen = rightX + 40 >= sctx.camX and leftX - 40 <= sctx.camX + (sctx.viewW or sctx.view)
          and bottomY - lift + 30 >= sctx.camY and topY - lift - (rightX - leftX) - 100 <= sctx.camY + sctx.view
        if seen and b ~= sctx.hideBuilding and not (def.open and not map.isRuined(def)) then sadd((x1 + x2) / 2, (y1 + y2) / 2, function()
          -- (just cleared, while this list is still the old one: src/workshop.lua draws it now)
          if def.open and not map.isRuined(def) then return end
          love.graphics.push()
          love.graphics.translate(0, -math.floor(lift + 0.5))
          local fx, fy = iso.point((x1 + x2) / 2, y2)
          -- see-through while Thea is behind it (a painted building stands
          -- about as tall as its footprint is wide on screen)
          local across = ((x2 - x1) + (y2 - y1)) * 16 / 24
          boxAlpha = seeThrough(fx, fy, (x1 + x2) / 2 + (y1 + y2) / 2, across, def.art and across * 1.2 or 70)
          -- a burnt-out farm building: just its stone foundation (data/places.lua "ruin")
          if map.isRuined(def) and def.ruin == "broken" then
            drawBrokenShed(b, x1, y1, x2, y2)    -- standing, but falling apart
            boxAlpha = 1
            love.graphics.pop()
            return
          end
          if map.isRuined(def) then
            boxAlpha = 1
            drawRuin(b, x1 - 2, y1 - 2, x2 + 2, y2 + 2)
            love.graphics.pop()
            return
          end
          -- a greenhouse: its room first, seen through the glass
          require("src.glass_rooms").draw(b, boxAlpha)
          -- Gemini's painting for this building, if it has one ("art" in its data)
          local gx1, gy1, gx2 = world.aroundGlass(b, x1 - 2, y1 - 2, x2 + 2)
          if drawBuildingArt(def.art, def.art_flip, gx1, gy1, gx2, y2 + 2, boxAlpha) then
            boxAlpha = 1
            love.graphics.pop()
            return
          end
          box(x1, y1, x2, y2, 30, 0, def.wall, def.wall, "limestone")                          -- walls
          box(x1 - 3, y1 - 3, x2 + 3, y2 + 3, 4, 30, def.roof, def.roof, def.trim)             -- eaves
          box(x1 + 3, y1 + 3, x2 - 3, y2 - 3, 6, 34, def.roof, def.trim, def.trim)             -- roof
          local mid = (y1 + y2) / 2
          box(x1 + 6, mid - 2, x2 - 6, mid + 2, 4, 40, def.trim, def.trim, "ink")              -- ridge
          local door = (b.col1 - 1 + b.col2) / 2 * T
          box(door - 5, y2, door + 5, y2 + 1, 17, 0, def.trim, def.trim, "ink")                -- door
          for _, side in ipairs({ -1, 1 }) do                                                  -- windows
            local wx = door + side * math.min(30, (x2 - x1) / 3)
            box(wx - 4, y2, wx + 4, y2 + 1, 7, 12, "lake_light", "sky", "ink")
          end
          if def.tower then
            -- a square bell tower at the front corner, with a pointed cap
            box(x2 - 26, y2 - 26, x2 - 4, y2 - 4, 96, 0, def.wall, def.wall, "limestone")
            box(x2 - 22, y2 - 22, x2 - 8, y2 - 8, 6, 96, def.trim, def.trim, "ink")
            box(x2 - 28, y2 - 28, x2 - 2, y2 - 2, 4, 102, def.roof, def.roof, def.trim)
            box(x2 - 21, y2 - 21, x2 - 9, y2 - 9, 12, 106, def.roof, def.roof, def.trim)
            box(x2 - 17, y2 - 17, x2 - 13, y2 - 13, 14, 118, def.roof, def.roof, def.trim)
          end
          boxAlpha = 1
          love.graphics.pop()
        end) end
      end
    end

    -- the village's barrels, crates and planters (data/town_things.lua)
    if not sctx.inside and sctx.region == "village" then
      require("src.town_things").add(keepable, function(x, y)
        return onScreen(x, y, sctx.camX, sctx.camY, sctx.view, 40, sctx.viewW)
      end)
    end

    -- fences and the room's back walls stand up; front walls stay low so we
    -- can see into the room
    -- (only the rows of the place Thea is in: the rest can't be seen)
    local rowFrom, rowTo = here.first, here.last
    if sctx.inside then rowFrom, rowTo = map.regions[indoorName].first, map.regions[indoorName].last end
    for row = math.max(rowFrom, vis.r1), math.min(rowTo, vis.r2) do
      for col = math.max(1, vis.c1), math.min(here.cols, vis.c2) do
        local ch = map.letter(col, row)
        local wx, wy = (col - 0.5) * T, (row - 0.5) * T
        if ch == "X" and here.place then
          world.caves.rock(here, col, row, sadd)                  -- a cave's walls, or its mouth
        elseif WILD_THINGS[ch] then
          -- trees, hives, machines and logs in the farms and wild areas
          local sx, sy = iso.point(wx, wy)
          sy = sy - liftOf(col, row)       -- standing on a hill (the North Woods)
          if onScreen(sx, sy, sctx.camX, sctx.camY, sctx.view, 40, sctx.viewW) then
            local back = ch == "!" and T / 2 or 0     -- (a market stall is 2 x 2 tiles: its middle)
            sadd(ch == "]" and wx - T or wx - back, wy - back, function() WILD_THINGS[ch](col, row, sx, sy, frame) end,
              ch == "t" or ch == "r")
          end
        elseif ch == "R" then
          -- the tool rack: two posts and a rail, with the big tools she left here
          sadd(wx, wy, function()
            local x, y = (col - 1) * T, (row - 1) * T
            box(x + 3, y + 10, x + 6, y + 13, 24, 0, "fence_light", "fence", "fence_dark")
            box(x + 18, y + 10, x + 21, y + 13, 24, 0, "fence_light", "fence", "fence_dark")
            box(x + 3, y + 10, x + 21, y + 13, 3, 22, "fence_light", "fence", "fence_dark")
            local i = 0
            for _, t in ipairs(sctx.tools or {}) do
              local carried = false
              for _, id in ipairs(sctx.state.carried) do if id == t.id then carried = true end end
              if t.size == "big" and not carried then
                local px, py = iso.point(x + 6 + i * 4, y + 13)
                love.graphics.setColor(1, 1, 1)
                sprites.drawToolIcon(t.icon, math.floor(px) - 6, math.floor(py) - 22)
                i = i + 1
              end
            end
          end)
        elseif ch == "Q" then
          -- the mailbox: a post and a box; the red flag is up when mail has come
          sadd(wx, wy, function()
            local x, y = (col - 1) * T, (row - 1) * T
            local sx, sy = iso.point(x + 12, y + 12)
            if not world.furniture.outdoor("mailbox", sx, sy) then
              box(x + 11, y + 11, x + 13, y + 13, 16, 0, "fence_light", "fence", "fence_dark")
              box(x + 7, y + 9, x + 17, y + 15, 7, 16, "limestone", "fur_grey", "fur_dark")
            end
            if market.hasMail() then   -- the flag stands up on the side
              box(x + 15, y + 16, x + 16, y + 17, 9, 19, "apple", "apple", "barn_red")
              box(x + 15, y + 16, x + 19, y + 17, 3, 25, "apple", "apple", "barn_red")
            end
          end)
        elseif ch == "S" then
          -- the farm stand: a wooden table under a little roof, with what's for
          -- sale laid out on top and the honour box at one end
          sadd(wx, wy, function()
            local x, y = (col - 1) * T, (row - 1) * T
            local sx, sy = iso.point(x + 12, y + 12)
            local painting = world.furniture.outdoor("farm_stand", sx, sy)
            if not painting then
              for _, p in ipairs({ { 3, 6 }, { 19, 6 }, { 3, 16 }, { 19, 16 } }) do
                box(x + p[1], y + p[2], x + p[1] + 2, y + p[2] + 2, 11, 0, "fence_light", "fence", "fence_dark")
              end
              box(x + 2, y + 5, x + 22, y + 19, 2, 11, "fence_light", "fence", "fence_dark")      -- table top
            end
            -- up to three kinds of produce laid out on the table, a little smaller
            local spots = { { 8, 9 }, { 15, 11 }, { 9, 15 } }
            local ids = {}
            for id, n in pairs(market.stand) do if n > 0 then table.insert(ids, id) end end
            table.sort(ids)   -- the same order every frame
            for i = 1, math.min(3, #ids) do
              local px, py = iso.point(x + spots[i][1], y + spots[i][2])
              love.graphics.setColor(1, 1, 1)
              -- (smaller under the painted stand's roof, so it fits on the table)
              if painting then sprites.drawProduce(ids[i], math.floor(px) - 6, math.floor(py) - 14, 0.5)
              else sprites.drawProduce(ids[i], math.floor(px) - 9, math.floor(py) - 13 - 13, 0.75) end
            end
            if painting then return end              -- (it has its own cash box)
            box(x + 17, y + 14, x + 21, y + 18, 5, 13, "barn_red", "barn_dark", "barn_dark")    -- honour box
            -- a little sign on a post at the back
            box(x + 3, y + 3, x + 4, y + 4, 22, 0, "fence_light", "fence", "fence_dark")
            box(x + 2, y + 1, x + 4, y + 9, 7, 18, "cream", "sand_light", "sand_light")
          end)
        elseif ch == "G" then
          -- a village gatepost: a squat limestone pillar with a cap
          sadd(wx, wy, function()
            local x, y = (col - 1) * T, (row - 1) * T
            if world.farmThing("gatepost", x + 12, y + 12, 0) then return end
            box(x + 8, y + 8, x + 16, y + 16, 18, 0, "limestone", "limestone", "driftwood")
            box(x + 7, y + 7, x + 17, y + 17, 3, 18, "sand_light", "limestone", "driftwood")
          end)
        elseif ch == "N" then
          -- the village notice board: two posts and a board with a little roof
          sadd(wx, wy, function()
            local x, y = (col - 1) * T, (row - 1) * T
            local sx, sy = iso.point(wx, wy)
            love.graphics.setColor(1, 1, 1)
            if sprites.drawPainted("base.town_signs", pile.snow and "board_winter" or "board", 0, sx, sy, true) then return end
            box(x + 6, y + 11, x + 8, y + 13, 20, 0, "fence", "fence", "fence_dark")
            box(x + 16, y + 11, x + 18, y + 13, 20, 0, "fence", "fence", "fence_dark")
            box(x + 5, y + 11, x + 19, y + 13, 10, 10, "sand_light", "cream", "fence_dark")
            box(x + 4, y + 10, x + 20, y + 14, 2, 20, "fence_dark", "fence_dark", "bark")
          end)
        elseif ch == "f" and here.place then
          keepable(wx, wy, function() drawFence(col, row) end)       -- a neighbour's pasture fence
        elseif ch == "f" and row <= map.farmRows then
          -- (the top and left fences are in the cached ground picture: bakeBehind)
          if not (plantsBaked and (row == here.first or col == 1)) then
            keepable(wx, wy, function() drawFence(col, row) end)
          end
        elseif sctx.inside and HOUSE_THINGS[ch] then
          -- the farmhouse furniture and the boxes of junk
          -- (the flight of stairs is sorted by its back corner, so Thea, who
          -- stands on it, is always drawn after it)
          local sy = ch == "`" and (row - 1) * T - (map.onWall(col, row) and 9 or T) or wy
          sadd(wx + map.cornerSlide(col, row), sy, function() HOUSE_THINGS[ch](col, row, (col - 1) * T, (row - 1) * T) end)
          -- (furniture and stairs against the farmhouse's walls stand on the wall's own tile:
          -- the wall goes behind them)
          local side, onTile = map.backTo(col, row)
          if onTile then
            local wallX, wallY = (col - 1) * T + 3, wy - 13
            if side == "back" then wallX, wallY = wx, (row - 1) * T + 3 end
            sadd(wallX, wallY, function()
              local strip = map.wallStrips(col, row)[1]
              if world.houseRooms.wall(indoorName, col, row, strip, roomWindows(), day.darkness()) then return end
              local x, y, look = (col - 1) * T, (row - 1) * T, ROOMS[indoorName].walls
              box(x, y, x + 6, y + T, 36, 0, look[1], look[2], look[3])
            end)
          end
        elseif ch == "~" and sctx.inside then
          -- the canoe in the boathouse slip stands among the walls and Thea, so
          -- the room's walls don't cover it (Hans 2026-12-23: "still off");
          -- out on the lake it's drawn on the water instead (src/boat.lua)
          local boat = require("src.boat")
          local bc, br = map.tileOf(boat.x or -1, boat.y or -1)
          if bc == col and br == row then
            sadd(boat.x, boat.y + 40, function()   -- (after the front wall it sticks out past)
              if not boat.aboard then iso.standSmooth(boat.x, boat.y, function() boat.draw(boat.x, boat.y, boat.facing) end) end
            end)
          end
        elseif ch == "W" and not ROOMS[indoorName].round and not sctx.noWalls then
          -- (noWalls: a glass room seen from outside through its painting, which
          -- has walls of its own: src/glass_rooms.lua. Hans 2026-12-25: two sets showed.)
          -- thin walls along the room's edge (the same strips that block
          -- walking): back walls stand tall, front walls stay low so we can see in
          local x, y = (col - 1) * T, (row - 1) * T
          for _, b in ipairs(map.wallStrips(col, row)) do
            local back = b.top or b.left                         -- the back or left wall
            -- inner walls between rooms are half height, so Thea can be seen over them
            local height = b.inner and 16 or (back and 36 or 6)
            local look = ROOMS[indoorName]
            -- (the farmhouse's left wall goes a little sooner, behind the stairs that stand on it)
            local behind = b[1] == 0 and b[3] == 6 and row > rowFrom and world.houseRooms.has(indoorName) and 13 or 0
            sadd(x + (b[1] + b[3]) / 2, y + (b[2] + b[4]) / 2 - behind, function()
              if world.houseRooms.wall(indoorName, col, row, b, roomWindows(), day.darkness()) then return end   -- the painted farmhouse
              if look.glass and world.glassWall(indoorName, col, row, b) then return end                        -- the painted greenhouse
              if world.houseRooms.townWall(indoorName, col, row, b, roomWindows(), look) then return end   -- painted plaster in town rooms
              -- (the greenhouse's glass: see-through, with a thin frame on top)
              if look.glass then boxAlpha = 0.45 end
              -- the cut top of the wall: one plain warm near-black for every
              -- building, like a cutaway drawing (Hans 2026-12-23), so it
              -- never clashes with a building's own colours
              box(x + b[1], y + b[2], x + b[3], y + b[4], height, 0, look.glass and look.walls[1] or "ink", look.walls[2], look.walls[3])
              boxAlpha = 1
              if look.glass then box(x + b[1], y + b[2], x + b[3], y + b[4], 2, height, "fur_grey", "fur_grey", "fur_dark") end
              if back and not b.notch then
                for _, w in ipairs(roomWindows()) do
                  local along = w.side == "back" and x + 12 or y + 12
                  local right = (w.side == "back") == (b.top == true)   -- this strip is that wall
                  if right and along > w.from and along < w.to then drawWindow(w) end
                end
              end
            end)
          end
        end
      end
    end

    if useCache then
      findVisible(ctx)
      table.sort(target, byDepth)
      target.made = { x = sctx.camX, y = sctx.camY, w = sctx.viewW or sctx.view, h = sctx.view,
        region = ctx.region, version = squaresVersion, farmVersion = farm.version, at = now,
        hidden = ctx.hideBuilding, res = iso.res, day = day.number, plants = plants.version,
        wind = weather.today.wind, watch = watch }
      kept.coming = target
    end
  end
  if useCache and kept.coming and stills.build(kept.coming, not must and 50 or nil) then
    stills.retire(kept.list)
    kept.list, kept.coming = kept.coming, nil
    kept.made, kept.next, kept.grown, kept.changed = kept.list.made, 1, false, false
  end

  table.sort(list, byDepth)
  return list, useCache and kept.list or nil
end

-- Has a crop on screen grown to its next picture? Looks at a few each frame
-- (and asks for a new set at most once a second: testing mode grows fast)
function statics.checkGrowth(kept, now)
  local watch = kept.made.watch
  for _ = 1, math.min(4, #watch) do
    local w = watch[kept.next] or watch[1]
    kept.next = kept.next % #watch + 1
    if farm.stage(w.plot) ~= w.stage then kept.changed = true end
  end
  if kept.changed and now - kept.made.at > 1 then kept.grown = true end
end

-- Draw everything standing, back to front: the few things that move, with
-- the still things (in groups) slotted in between by depth.
function stills.drawStanding(ctx)
  local moving, still = standingThings(ctx)
  stills.px, stills.py = iso.point(player.x, player.y)
  stills.depth = iso.depth(player.x, player.y)
  local at = 1                              -- the next still thing to draw
  for _, thing in ipairs(moving) do
    if still then
      -- everything still that's behind this one goes first
      -- (level with it too: Thea stands on a board, not under it)
      local last = at - 1
      while still[last + 1] and still[last + 1].depth <= thing.depth do last = last + 1 end
      if last >= at then stills.draw(still, at, last, stills.near, stills.after); at = last + 1 end
    end
    thing.draw()
    stills.after()                          -- (the see-through circle off: see seeThrough)
  end
  if still then stills.draw(still, at, #still, stills.near, stills.after) end
end

-- ------------------------------------------------------------ everything
-- ctx: state, doorway, inside, camX, camY, view
-- Shared with the area map (src/overworld.lua) and the village
world.box = function(...) return box(...) end
world.HOUSE_ISO_ORIGIN = HOUSE_ISO_ORIGIN
world.treePicture = function(...) return treePicture(...) end
-- a painted tree at any size (the area map's little trees); false if none
world.drawPaintedTree = function(...) return drawPaintedTree(...) end
world.drawBuildingArt = function(...) return drawBuildingArt(...) end

-- Straw mulch lying on plots (painted into the ground squares: paintSquare)
function world.drawMulch()
  eachVisiblePlot(function(plot)
    if plot.mulched or plot.composted or plot.tired then
      love.graphics.push()
      love.graphics.translate(0, -liftOf(plot.col, plot.row))
      iso.flat(function()
        if plot.composted or plot.tired then
          if plot.tired then love.graphics.setColor(palette.get("sand_light",0.24))
          else love.graphics.setColor(palette.get("soil_dark",0.32)) end
          love.graphics.rectangle("fill",plot.x-12,plot.y-12,24,24)
          love.graphics.setColor(1,1,1,1)
        end
        if plot.mulched then farm.drawMulch(plot) end
      end)
      love.graphics.pop()
    end
  end)
end

function world.draw(ctx)
  drawRes = ctx.res or 1
  if not isoSheet then loadTiles() end
  sprites.seasonLook(day.look())
  -- greenhouses: a fresh picture of the room behind the glass, if one is due
  if not ctx.inside then require("src.glass_rooms").update(ctx, world.draw) end
  -- the outdoor place Thea is in (the farm when she's in the house)
  local r = map.regions[ctx.region]
  -- (a town room's is the village: data/interiors.lua; switching "here" resets caches)
  here = (r and r.outdoors) and r or map.regions[r and r.outside or "farm"]
  if cornerCache.region ~= here or cornerCache.version ~= farm.version then
    cornerCache = { region = here, version = farm.version }
    waterside.wetAt, waterside.dipAt = {}, {}
  end
  -- the room Thea is in, when she's indoors (the house, the barn or the greenhouse)
  if r and r.indoors then indoorName = ctx.region end
  -- the fence pictures, made on the first frame (while the game is loading
  -- anyway), not when Thea first nears a front fence: that froze the game
  if fenceRes ~= drawRes then makeFenceAtlas(drawRes) end
  findVisible(ctx)
  drawGroundCached(ctx)
  if not plantsBaked and not ctx.inside then world.drawMulch() end
  if not ctx.inside then require("src.rock_edges").drawFoam(here, waterside.tile, ctx) end
  -- fish under the lake (the ground is still flat on the screen here)
  if not ctx.inside then require("src.fish_shadows").draw(ctx.region, vis.x0, vis.y0, vis.x1, vis.y1) end
  -- the rowboat, if it's floating here without Thea in it (src/boat.lua)
  if not ctx.inside then require("src.boat").drawParked(ctx.region, iso) end
  -- shadows: Thea, the raccoon, trees (farm and forest) and a few objects
  if not ctx.inside then
    local objects = {
      { x = player.x, y = player.y, height = (player.soaking or player.perch) and 0 or 40, r = (player.soaking or player.perch) and 0 or 6 },
      { x = (wellTile.col - 0.5) * T, y = (wellTile.row - 0.5) * T, height = 36, r = 10 },
    }
    if raccoon.x > -50 then table.insert(objects, { x = raccoon.x, y = raccoon.y, height = 14, r = 7 }) end
    for _, a in ipairs(critters.list) do
      if a.state ~= "away" then table.insert(objects, { x = a.x, y = a.y, height = 12, r = 6 }) end
    end
    for _, tree in ipairs(plantsBaked and {} or map.trees) do   -- (baked: bakeTreeShadows)
      -- (only trees that can be on screen: the farm has many)
      if tree.row >= vis.r1 and tree.row <= vis.r2 and tree.col >= vis.c1 and tree.col <= vis.c2 then
      local stump = farm.isStump(tree.col, tree.row)
      table.insert(objects, { x = (tree.col - 0.5) * T, y = (tree.row - 0.5) * T,
                              height = stump and 6 or 100, r = stump and 5 or 18 })
      end
    end
    if ctx.state.beeHotel then
      local h = ctx.state.beeHotel
      table.insert(objects, { x = (h.col - 0.5) * T, y = (h.row - 0.5) * T, height = 30, r = 6 })
    end
    if require("src.bees").hive then
      local h = require("src.bees").hive
      table.insert(objects, { x = (h.col - 0.5) * T, y = (h.row - 0.5) * T, height = 20, r = 7 })
    end
    -- (the woods' shadows are already in the cached ground picture)
    if not perf.off.forest and not plantsBaked then
      for _, f in ipairs(forestSpots(ctx)) do table.insert(objects, f) end
    end
    if not perf.off.shadows then drawShadows(ctx, objects, plantsBaked) end
  end
  if ctx.inside then drawWindowLight() end
  if not ctx.inside then shrubs.drawPickups() end
  setFadeCentre(ctx.camX, ctx.camY, (ctx.zoom or 1) * (ctx.res or 1))
  player.covered = false     -- (set by seeThrough: a tree or roof in front hides her)
  stills.drawStanding(ctx)
  -- hidden under leaves or behind a roof: a faint Thea on top, so she's never lost
  if (player.covered or not ctx.inside and world.caves.hidesPlayer(here)) and not player.soaking and not player.perch and not player.sitting and not ctx.inside then
    iso.standSmooth(player.x, player.y, function() player.drawGhost(0.6) end)
  end
  effects.draw()

  if not ctx.inside then
    if here.cave then world.caves.draw(here, ctx)
    else insects.draw(); require("src.hot_spring").drawSteam(here, ctx.camX, ctx.camY, ctx.viewW or ctx.view, ctx.view); weather.draw(ctx.camX, ctx.camY, ctx.viewW or ctx.view, ctx.view)   -- rain, snow, or a warm or grey wash
    end
  end

  -- Evening and night: a blue wash over the world (softer indoors, by the fire)
  -- (night = how strong, when main.lua drawLifted shares it out itself)
  local dark = ctx.night or day.darkness() * (ctx.inside and 0.5 or 1)
  if dark > 0 and not (here.cave and not ctx.inside) then      -- (a cave is as dark by day)
    love.graphics.setColor(palette.get("lake_dark", dark))
    if ctx.roomOnly then
      -- the rooms drawn in place over the farm (roof lifted off): the farm
      -- already had its night wash, so only the room gets one: its floor and
      -- its two tall walls (36 high), all in one shape so no line shows across them
      local x0, y0, x1, y1 = map.floorOf(indoorName)
      local ax, ay = iso.point(x0 - 6, y0 - 6)
      local bx, by = iso.point(x1 + 6, y0 - 6)
      local cx, cy = iso.point(x1 + 6, y1 + 6)
      local dx, dy = iso.point(x0 - 6, y1 + 6)
      local high = ROOMS[indoorName].round and 0 or 36
      love.graphics.polygon("fill", ax, ay - high, bx, by - high, bx, by, cx, cy, dx, dy, dx, dy - high)
    else
      love.graphics.rectangle("fill", ctx.camX, ctx.camY, ctx.viewW or ctx.view, ctx.view)
    end
  end
  -- the fires' warm light goes over the dark (src/fires.lua)
  if ctx.inside then require("src.fires").glow(indoorName, dark) end

  if not ctx.doorway and not ctx.inside then
    -- a new field: twine around where the stakes would go (while choosing),
    -- or around the stakes already set (the horses come at dawn)
    local field = ctx.state.target.kind == "stakes" and ctx.state.target.field or ctx.state.ploughOrder
    if field then
      local pulse = 0.55 + 0.25 * math.sin(love.timer.getTime() * 4)
      love.graphics.push()
      love.graphics.translate(0, -math.floor(liftOf(field.col, field.row) + 0.5))
      iso.flat(function()
        local x, y = (field.col - 1) * T, (field.row - 1) * T
        local w, h = (field.w or field.size) * T, (field.h or field.size) * T
        love.graphics.setLineWidth(1.5)
        love.graphics.setColor(palette.get("ink", 0.35))
        love.graphics.rectangle("line", x + 1, y + 1, w, h)
        love.graphics.setColor(palette.get("wheat_light", ctx.state.target.kind == "stakes" and pulse or 0.8))
        love.graphics.rectangle("line", x, y, w, h)
      end)
      love.graphics.pop()
    end
  end
  if not ctx.doorway and not ctx.noCursor then drawCursor(ctx.state.target, ctx.inside) end
end

-- The farmhouse on its own, see-through by alpha: drawn last while its
-- roof lifts off or comes back (src/liftoff.lua, main.lua)
function world.drawHouseOver(alpha)
  if alpha <= 0 then return end
  local h = map.house
  if not drawFarmhouse(h, alpha) then
    drawBuildingArt("farmhouse", false, h.x, h.y, h.x + h.w, h.y + h.h, alpha)
  end
  love.graphics.setColor(1, 1, 1)
end

-- The painted farmhouse's porch on its own, while the rest of the house fades
-- for the roof lift-off (main.lua drawLifted): the porch isn't part of the
-- room, so it stays (Hans, 2026-12-25). alpha = how far the house has faded.
function world.drawHousePorch(alpha)
  local b, img = farmhouseBox, sprites.farmhousePaintedPorch
  if alpha <= 0 or not (b and b.painted and img) then return end
  love.graphics.setColor(1, 1, 1, alpha)
  love.graphics.draw(img, b[1], b[2], 0, b[3] / img:getWidth(), b[4] / img:getHeight())
  love.graphics.setColor(1, 1, 1)
end

-- A town building's painting over its lifted-off room, fading (main.lua drawLifted)
function world.drawBuildingOver(b, alpha)
  if alpha <= 0 then return end
  local def = b.def
  local x1, y1 = (b.col1 - 1) * T, (b.row1 - 1) * T
  local x2, y2 = b.col2 * T, b.row2 * T
  local r = map.regions[b.region]
  local lift = (b.height or 0) * LEVEL * (r and r.lift or 1)
  love.graphics.push()
  love.graphics.translate(0, -math.floor(lift + 0.5))
  x1, y1, x2 = world.aroundGlass(b, x1, y1, x2)
  drawBuildingArt(def.art, def.art_flip, x1, y1, x2, y2, alpha)
  love.graphics.pop()
  love.graphics.setColor(1, 1, 1)
end

-- With a roof lifted off, the rooms are drawn over the town (main.lua
-- drawLifted), so a neighbour standing in front of the building (further down
-- the screen) would be covered by them. This draws those neighbours again,
-- see-through, over the rooms: outside the rooms it lands on the neighbour
-- itself and changes nothing; over them it's a faint ghost, so the room and
-- Thea still show (like the see-through roofs when she walks behind one).
local NEIGHBOUR_GHOST = 0.2
function world.drawNeighboursOver(b)
  local x1, y1, x2, y2 = (b.col1 - 1) * T, (b.row1 - 1) * T, b.col2 * T, b.row2 * T
  local leftX, rightX = iso.point(x1, y2), iso.point(x2, y1)
  local _, bottomY = iso.point(x2, y2)
  for _, o in ipairs(map.buildings) do
    if o ~= b and o.region == b.region and o.def and o.def.art
      and (o.row1 > b.row2 or o.col1 > b.col2) then       -- in front of it
      local ox1, oy1, ox2, oy2 = (o.col1 - 1) * T, (o.row1 - 1) * T, o.col2 * T, o.row2 * T
      local oLeft, oRight = iso.point(ox1, oy2), iso.point(ox2, oy1)
      local _, oTop = iso.point(ox1, oy1)
      local tall = oRight - oLeft                         -- (a painting is about as tall as it is wide)
      -- only one that overlaps the building's patch of screen
      if oRight > leftX and oLeft < rightX and oTop - tall < bottomY + 12 then
        world.drawBuildingOver(o, NEIGHBOUR_GHOST)
      end
    end
  end
end

-- How high the ground is lifted at a tile (screen units), for main.lua to
-- set the rooms on the farm's ground
function world.liftAt(col, row) return liftOf(col, row) end

return world
