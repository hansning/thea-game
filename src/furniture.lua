-- src/furniture.lua: Gemini's painted furniture and outdoor things (2026-12-22).
--
-- src/world_draw.lua asks here first. If there's a painting for a letter it's
-- drawn and the answer is true; if not (no picture loaded, or no painting for
-- that letter yet) the answer is false and world_draw draws its plain boxes.
--
-- The pictures: assets/sprites/painted/furniture.png and outdoor.png, cut by
-- tools/pack_game_art.py, which also writes data/furniture_art.lua.
-- Every piece was painted facing the lower left, so it stands against a back
-- wall as it is. Against a left wall it's mirrored (flip).
-- Which shop has which shelves and counter: data/interiors.lua (shelves, counter).
local map = require("src.map")
local iso = require("src.iso")
local sprites = require("src.sprites")
local painted = require("data.painted")
local art = require("data.furniture_art")
local interiors = require("data.interiors")
local fires = require("src.fires")
local palette = require("data.palette")
local T = map.TILE

local furniture = {}

-- the room's own choices (data/interiors.lua), by its name in src/map.lua
local rooms = {}
for _, room in ipairs(interiors.rooms) do rooms[room.region] = room end

-- How far below the middle of its footprint a piece's front corner is on screen
function furniture.drop(pose) return art.furniture[pose].sides / 6 end

-- One picture with the middle of its footprint at screen point (sx, sy).
function furniture.at(sheet, pose, sx, sy, flip)
  return sprites.drawPainted("base." .. sheet, pose, 0, sx, sy + art[sheet][pose].sides / 6, flip)
end

-- Shelves were painted at a flatter angle than the game's walls (their front
-- edge drops about 1 in 2.7 instead of 1 in 2), so they're tilted to match
-- the wall behind them (Hans 2026-12-23: "a bit of skew"). Measured on the
-- sheet: how much steeper their front edge has to get.
-- Shop counters too ("this is askew", Hans 2026-12-23).
local SKEW = { bookshelf = 0.08 }
local CORNER = 8                 -- (how far the corner shelf moves along)
local function skewOf(pose)
  return SKEW[pose] or (pose:find("^shelf_") and 0.13) or (pose:find("^counter") and 0.13)
end

-- A piece of furniture with the middle of its footprint at world point (wx, wy).
local function put(pose, wx, wy, flip)
  local sx, sy = iso.point(wx, wy)
  love.graphics.setColor(1, 1, 1)
  local k = skewOf(pose)
  if not k then return furniture.at("furniture", pose, sx, sy, flip) end
  -- tilt round the middle of its footprint (mirrored on a left wall);
  -- (a tilted picture can't join a batch of still things: src/stills.lua)
  local stills = require("src.stills")
  if stills.listening then stills.refuse() end
  love.graphics.push()
  love.graphics.translate(sx, sy)
  love.graphics.shear(0, flip and -k or k)
  local ok = furniture.at("furniture", pose, 0, 0, flip)
  love.graphics.pop()
  return ok
end

-- One tile's share of a piece that is longer than a tile (a bed, a counter).
-- Each tile draws its own upright strip, so Thea is sorted properly beside
-- either end. from, to = the strip's left and right edges on screen, measured
-- from the middle of the piece (nil = all the way to that side).
local strip                       -- one quad, reused
local function putStrip(pose, wx, wy, flip, from, to)
  local sheet = sprites.painted["base.furniture"]
  if not sheet then return false end
  local p, def = art.furniture[pose], sheet.def
  local qx, qy, qw, qh = sheet.quads[p.row][p.frames[1]]:getViewport()
  local s = painted.scale
  local half = qw / 2
  if flip then from, to = to and -to, from and -from end
  local a = from and half + from / s or 0
  local b = to and half + to / s or qw
  strip = strip or love.graphics.newQuad(0, 0, 1, 1, sheet.image:getDimensions())
  strip:setViewport(qx + a, qy, b - a, qh, sheet.image:getDimensions())
  local x, y = iso.point(wx, wy)
  y = y + p.sides / 6
  if not sprites.exact then x, y = iso.snap(x), iso.snap(y) end
  love.graphics.setColor(1, 1, 1)
  local k = skewOf(pose)
  if k then
    -- (tilted like put() does; it can't join a batch of still things)
    local stills = require("src.stills")
    if stills.listening then stills.refuse() end
    love.graphics.push()
    love.graphics.translate(x, y)
    love.graphics.shear(0, flip and -k or k)
    love.graphics.draw(sheet.image, strip, 0, 0, 0, flip and -s or s, s, half - a, def.anchor[2])
    love.graphics.pop()
    return true
  end
  love.graphics.draw(sheet.image, strip, x, y, 0, flip and -s or s, s, half - a, def.anchor[2])
  return true
end

-- How many of the same letter are in a row here, and which one this is
-- (1 = the first): along the row (dc = 1) or down the column (dr = 1).
local function run(ch, col, row, dc, dr)
  local before, after = 0, 0
  while map.letter(col - dc * (before + 1), row - dr * (before + 1)) == ch do before = before + 1 end
  while map.letter(col + dc * (after + 1), row + dr * (after + 1)) == ch do after = after + 1 end
  return before + 1, before + 1 + after
end

-- Long pieces, two tiles each, along a row of n tiles: tile i's strip of the
-- piece it belongs to. An odd tile over is covered by moving the last piece
-- back, so it overlaps its neighbour. wy = the middle of their depth.
local function alongRow(pose, i, n, x, wy)
  local x0 = x - (i - 1) * T                    -- where the run starts
  if n == 1 then return put(pose, x + T / 2, wy) end
  local first = i % 2 == 1 and i or i - 1       -- the piece's first tile
  local alone = first == n                      -- (the odd one over)
  if alone then first = n - 1 end
  local middle = x0 + first * T
  -- the two strips meet where the tiles' shared edge reaches the front
  local edge = iso.point(middle, wy + 8) - iso.point(middle, wy)
  if i == first and not alone then return putStrip(pose, middle, wy, false, nil, edge) end
  return putStrip(pose, middle, wy, false, edge, nil)
end

-- The same, down a column (pieces against the left wall, or painted that way).
local function downColumn(pose, i, x, y, wx, flip)
  local middle = y - (i - 1) * T + T
  local edge = iso.point(wx + 8, middle) - iso.point(wx, middle)
  if i == 1 then return putStrip(pose, wx, middle, flip, edge, nil) end
  return putStrip(pose, wx, middle, flip, nil, edge)
end

-- Against the left wall, and not in the back row: turned to face the room
local function onLeftWall(col, row)
  return map.backTo(col, row) == "left"
end

-- Is there a fireplace on the right-hand side of the room, back from here?
-- (then an armchair turns that way)
local function nearHearth(col, row)
  for up = 1, 3 do
    if map.letter(col + 1, row - up) == "@" then return true end
  end
  return false
end

-- Beside the hearth an armchair is turned toward the fire's side of the room
furniture.armchairFlip = nearHearth

-- Which picture the chair ("C") on this tile is, whether it's mirrored, and how
-- deep in its tile it stands. region = the room (nil = an ordinary one).
-- nil for a school desk, which has its seat painted on. (src/sit.lua asks too.)
function furniture.chairAt(col, row, region)
  if region == "in_school" then return nil end
  if region == "in_church" then return "pew_back", false, 11 end        -- facing the altar
  -- a chair turns to face the table beside it
  if map.letter(col, row - 1) == "T" then return "chair_back", false, 12 end
  if map.letter(col - 1, row) == "T" then return "chair_back", true, 12 end
  if map.letter(col - 1, row) == "z" then return "chair", true, 12 end   -- its back to the bookshelf
  return "chair", map.letter(col + 1, row) == "T", 12
end

-- An oval looking glass hung on the back wall, its foot over world point
-- (wx, wy). The wall runs down to the right on screen, so the oval leans with it.
local function lookingGlass(wx, wy)
  local sx, sy = iso.point(wx, wy)
  love.graphics.push()
  love.graphics.translate(sx, sy - 28)
  love.graphics.shear(0, 0.5)
  love.graphics.setColor(1, 1, 1)
  if sprites.drawPainted("base.farm_more", "mirror", 0, 0, 9) then love.graphics.pop() return end
  love.graphics.setColor(palette.get("bark"))
  love.graphics.ellipse("fill", 0, 0, 6, 8.5)
  love.graphics.setColor(palette.get("lake_light"))
  love.graphics.ellipse("fill", 0, 0, 4.8, 7.3)
  love.graphics.setColor(palette.get("cream", 0.7))
  love.graphics.setLineWidth(1)
  love.graphics.line(-2.2, 1.5, 1.8, -4)
  love.graphics.pop()
  love.graphics.setColor(1, 1, 1)
end

-- How each letter is drawn: col, row = its tile; x, y = the tile's back corner
-- in world pixels; room = the room's own entry in data/interiors.lua (or nil).
local pieces = {
  u = function(col, row, x, y)
    if not put("counter_sink", x + 13, y + 10) then return false end
    -- Marguerite's bread, on the drainboard (src/opening.lua)
    if map.regionOfRow(row) == "house" and require("src.opening").breadOut() then
      local sx, sy = iso.point(x + 18, y + 12)
      sprites.drawToolIcon("base.rye_loaf", math.floor(sx) - 8, math.floor(sy) - 25, 0, 1, 1)
    end
    return true
  end,
  i = function(col, row, x, y) return put("fridge", x + 12, y + 10) end,
  K = function(col, row, x, y)
    if not put("stove", x + 12, y + 10) then return false end
    local sx, sy = iso.point(x + 12, y + 10)
    fires.stove(sx, sy + art.furniture.stove.sides / 6)
    return true
  end,
  o = function(col, row, x, y)
    return put("armchair", x + 12, y + 12, furniture.armchairFlip(col, row))
  end,
  q = function(col, row, x, y)
    -- the hero's own has a looking glass over it (src/mirror.lua)
    if map.regionOfRow(row) == "house_up" then lookingGlass(x + 12, y + 1) end
    return put("dresser", x + 12, y + 7)
  end,
  A = function(col, row, x, y)
    if map.boxGone(col, row) then return true end
    return put((col * 3 + row) % 3 == 0 and "boxes" or "box", x + 12, y + 12)
  end,
  T = function(col, row, x, y, room)
    if room and room.region == "in_church" then
      local i, n = run("T", col, row, 1, 0)
      return alongRow("altar", i, n, x, y + 12)
    elseif room and room.region == "in_school" then
      return put(map.letter(col, row - 1) == "W" and "blackboard" or "school_desk", x + 12, y + 12)
    end
    return put("table", x + 12, y + 12)
  end,
  C = function(col, row, x, y, room)
    if room and room.region == "in_church" then
      local i, n = run("C", col, row, 1, 0)
      return alongRow("pew_back", i, n, x, y + 11)        -- facing the altar
    elseif room and room.region == "in_school" then
      return put("school_desk", x + 12, y + 12)
    end
    local pose, flip = furniture.chairAt(col, row)
    return put(pose, x + 12, y + 12, flip)
  end,
  z = function(col, row, x, y)
    if onLeftWall(col, row) then return put("bookshelf", x + 8, y + 12, true) end
    return put("bookshelf", x + 12, y + 8)
  end,
  -- a bed, two tiles long, its head at the back
  y = function(col, row, x, y)
    local i = run(map.letter(col, row), col, row, 0, 1)     -- (y, or B for the hero's own)
    return downColumn("bed", i, x, y, x + 12, false)
  end,
  ["{"] = function(col, row, x, y)
    if map.letter(col, row - 1) == "{" or map.letter(col, row + 1) == "{" then      -- along the right wall
      return downColumn("tub", (run("{", col, row, 0, 1)), x, y, x + 31, true)
    end
    local i, n = run("{", col, row, 1, 0)
    return alongRow("tub", i, n, x, y + 12)
  end,
  ["}"] = function(col, row, x, y) return put("toilet", x + 12, y + 11) end,
  ["|"] = function(col, row, x, y) return put("sink", x + 13, y + 9) end,
  ['"'] = function(col, row, x, y) return put("shower", x + 12, y + 12) end,
  [":"] = function(col, row, x, y) return put("raised_bed", x + 12, y + 12) end,
  [";"] = function(col, row, x, y)
    local i = run(";", col, row, 0, 1)
    return downColumn("potting_bench", i, x, y, x + 8, true)
  end,
  ["("] = function(col, row, x, y, room)
    local pose = room and room.counter or "counter"
    local i, n = run("(", col, row, 1, 0)
    if n > 1 then return alongRow(pose, i, n, x, y + 12) end
    i, n = run("(", col, row, 0, 1)
    if n > 1 then return downColumn(pose, i, x, y, x + 11, true) end
    return put(pose, x + 12, y + 12)
  end,
  [")"] = function(col, row, x, y, room)
    local kinds = room and room.shelves or { "goods" }
    local pose = "shelf_" .. kinds[(col + row) % #kinds + 1]
    -- (on the left wall they sit a little further back, so the run meets the
    -- back wall's shelves in the corner: Hans 2026-12-23 "make them meet")
    if onLeftWall(col, row) then return put(pose, x + 7, y + 6, true) end
    -- (the corner one moves along a little, so its end lines up with the
    -- left wall's shelves in front of it: Hans 2026-12-23 "misaligned here")
    if map.letter(col, row + 1) == ")" and onLeftWall(col, row + 1) then return put(pose, x + 12 + CORNER, y + 8) end
    return put(pose, x + 12, y + 8)
  end,
  ["?"] = function(col, row, x, y) return put("spiral_stairs", x + 12, y + 12) end,
  ["'"] = function(col, row, x, y) return put("hatch", x + 12, y + 12) end,
  ["\\"] = function(col, row, x, y) return put("lamp", x + 12, y + 12) end,
}

-- The floor letter that belongs under a piece of furniture in one of the town's
-- rooms (H planks if the room doesn't say); nil anywhere else, or for a floor.
function furniture.floorUnder(ch, name)
  local room = rooms[name]
  if not pieces[ch] or room and room.farm then return nil end
  if room then return room.floor or "H" end
  if name and name:find("^home_") then return "H" end
end

-- Draw the furniture letter ch; false if there's no painting for it.
-- name = the room's name in src/map.lua (indoorName).
function furniture.draw(ch, col, row, x, y, name)
  if not pieces[ch] or not sprites.painted["base.furniture"] then return false end
  -- on the farmhouse's own wall tiles: move up to the thin wall's face
  local side, onTile = map.backTo(col, row)
  if onTile then
    if side == "back" then x, y = x + map.cornerSlide(col, row), y + 5 else x = x + 5 end
  end
  return pieces[ch](col, row, x, y, rooms[name])
end

-- An outdoor thing with the middle of its footprint at screen point (sx, sy)
function furniture.outdoor(pose, sx, sy, flip, alpha)
  if not sprites.painted["base.outdoor"] then return false end
  love.graphics.setColor(1, 1, 1, alpha or 1)
  local image = sprites.yardPaint(pose)
  if image then
    local stills = require("src.stills")
    if stills.listening then stills.refuse(); return true end
    local anchor = sprites.painted["base.outdoor"].def.anchor
    sy = sy + art.outdoor[pose].sides / 6
    if not sprites.exact then sx, sy = iso.snap(sx), iso.snap(sy) end
    local s = painted.scale
    love.graphics.draw(image, sx, sy, 0, flip and -s or s, s, anchor[1], anchor[2])
    return true
  end
  -- in winter, the same thing with snow on it, if that's painted
  local size = art.outdoor[pose].size or 1
  local foot = sy + art.outdoor[pose].sides / 6 * size
  if require("src.day").season().key == "winter"
    and sprites.drawPainted("base.outdoor_winter", pose, 0, sx, foot, flip, size) then return true end
  if size ~= 1 then return sprites.drawPainted("base.outdoor", pose, 0, sx, foot, flip, size) end
  return furniture.at("outdoor", pose, sx, sy, flip)
end

return furniture
