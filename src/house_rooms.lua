-- src/house_rooms.lua: the farmhouse's painted rooms (Hans, 2026-12-22).
-- The parts are one tile wide (data/painted.lua "base.house_rooms", made by
-- tools/build_farmhouse_rooms.py from Hans's flat Gemini panels) and are put
-- together here from the house plan (data/farmhouse.lua), so a room can be
-- moved or added without painting anything again. If the pictures aren't
-- loaded, src/world_draw.lua draws its plain boxes instead.

local iso = require("src.iso")
local map = require("src.map")
local sprites = require("src.sprites")
local palette = require("data.palette")
local fires = require("src.fires")

local rooms = {}
local T = map.TILE

-- Which walls show old, cracked plaster until the house is mended: tiles
-- counted from the back corner, along the back wall and down the left one
local CRACKED = {
  house    = { back = { [5] = true }, left = { [2] = true } },
  house_up = { back = { [5] = true }, left = { [4] = true } },
}

-- The floor under a tile: lino in the kitchen and bathroom, boards everywhere
-- else. The floor runs on under the thin walls, so a wall tile takes the
-- floor of the room beside it. nil = not a farmhouse room.
local LINO = { j = true, K = true, u = true, i = true, ["{"] = true, ["}"] = true, ["|"] = true, ['"'] = true }
function rooms.floor(col, row, ch)
  if ch == "E" or ch == "n" then return nil end
  local region = map.regionOfRow(row)
  local r = CRACKED[region] and map.rooms[region]
  if not r then return nil end
  if ch == "W" or map.onWall(col, row) or select(2, map.backTo(col, row)) then
    local left, top = r.x / T + 1, r.y / T + 1
    ch = map.letter(math.max(left + 1, math.min(left + r.w / T - 2, col)),
                    math.max(top + 1, math.min(top + r.h / T - 2, row)))
  end
  return LINO[ch] and "house_lino" or "house_boards"
end

-- Is this one of the farmhouse's storeys?
function rooms.has(region) return CRACKED[region] ~= nil end

-- Draw a part on the tile whose back corner is at world point (x, y);
-- false if the pictures aren't loaded.
function rooms.part(pose, x, y, tint)
  local sx, sy = iso.point(x, y)
  love.graphics.setColor(tint and tint[1] or 1, tint and tint[2] or 1, tint and tint[3] or 1)
  return sprites.drawPainted("base.house_rooms", pose, 0, sx, sy)
end

-- One tile of wall. b = its strip (map.wallStrips), windows = the room's
-- windows (world_draw roomWindows), dark = how dark it is outside (0 to 1).
function rooms.wall(region, col, row, b, windows, dark)
  local cracked = CRACKED[region]
  if not cracked or b.inner then return false end
  local x, y = (col - 1) * T, (row - 1) * T
  if b[2] == 18 then return rooms.part("low_front", x, y) end
  if b[1] == 18 then return rooms.part("low_side", x, y) end
  local r = map.rooms[region]
  local side = b[4] == 6 and "back" or "left"
  local n = side == "back" and col - r.x / T or row - r.y / T      -- counted from the corner
  local pose, window = n == 1 and "corner" or cracked[side][n] and "cracked" or "plain", nil
  local along = side == "back" and x + 12 or y + 12
  for _, w in ipairs(windows) do
    if w.side == side and along > w.from and along < w.to then window, pose = w, "window" end
  end
  if not rooms.part(side .. "_" .. pose, x, y) then return false end
  if window and dark > 0.05 then             -- the glass goes dusk blue at night
    local function glass(a, up)
      local sx, sy
      if side == "back" then sx, sy = iso.point(a, window.at) else sx, sy = iso.point(window.at, a) end
      return sx, sy - up
    end
    local ax, ay = glass(along - 4, 10)
    local bx, by = glass(along + 4, 10)
    local cx, cy = glass(along + 4, 27)
    local dx, dy = glass(along - 4, 27)
    love.graphics.setColor(palette.get("lake_dark", 1.5 * dark))
    love.graphics.polygon("fill", ax, ay, bx, by, cx, cy, dx, dy)
  end
  return true
end

-- One tile of wall in a town home (Hans 2026-12-23: "can we paint these
-- walls properly"): the farmhouse's painted plaster parts, moved to where a
-- town room's walls stand (they hug the floor: map.wallStrips), so each
-- part sits on its strip instead of the tile's back edge. false = not a
-- home (world_draw draws its plain boxes).
function rooms.townWall(region, col, row, b, windows, look)
  -- every town room and the barn get the painted plaster (Hans 2026-12-23:
  -- "let's paint all the walls inside"); the greenhouse keeps its glass
  if b.inner or (look and look.glass) then return false end
  if b.notch then return true end                     -- (the parts meet without a post)
  local x, y = (col - 1) * T, (row - 1) * T
  -- homes keep the plaster's own cream; other buildings wash it halfway
  -- toward their own wall colour, so the store, the bar and the barn differ
  local tint
  if look and region:sub(1, 5) ~= "home_" then
    local r, g, bl = palette.get(look.walls[2])
    tint = { 0.5 + r * 0.5, 0.5 + g * 0.5, 0.5 + bl * 0.5 }
  end
  if b.top then
    local pose = "back_plain"
    for _, w in ipairs(windows) do
      if w.side == "back" and x + 12 > w.from and x + 12 < w.to then pose = "back_window" end
    end
    return rooms.part(pose, x, y + b[2], tint)
  end
  if b.left then
    local pose = "left_plain"
    for _, w in ipairs(windows) do
      if w.side == "left" and y + 12 > w.from and y + 12 < w.to then pose = "left_window" end
    end
    return rooms.part(pose, x + b[1], y, tint)
  end
  -- the low front and right-hand walls: from the strip's own back edge
  if b[3] - b[1] > b[4] - b[2] then return rooms.part("low_front", x, y + b[2] - 18, tint) end
  return rooms.part("low_side", x + b[1] - 18, y, tint)
end

-- The fireplace, with a fire in it (src/fires.lua). back = it stands against
-- the back wall, not the left one (the same painting, turned round)
-- The painted chimney stops short of the wall top, with a flat top (Hans
-- 2026-12-23: "this chimney needs addressing"). So the stack is carried on
-- up to the top of the wall by repeating a band of its own stones, and gets
-- the same dark cut top as the walls. In the sheet's own pixels: the stack's
-- columns in each picture, the band repeated, its top face, and the wall top.
local STACK = { fireplace = { 14, 44 }, fireplace_back = { 52, 82 } }
local BAND, TOPFACE, WALLTOP = { 52, 60 }, { 46, 52 }, 35
local band, cap                      -- two quads, made once
local function chimney(pose, sx, sy)
  local sheet = sprites.painted["base.house_rooms"]
  local p = sheet and sheet.def.poses[pose]
  if not p then return end
  local qx, qy = sheet.quads[p.row][p.frames[1]]:getViewport()
  local W, H = sheet.image:getDimensions()
  local c = STACK[pose]
  local s = require("data.painted").scale
  local ax, ay = sheet.def.anchor[1], sheet.def.anchor[2]
  band = band or love.graphics.newQuad(0, 0, 1, 1, W, H)
  cap = cap or love.graphics.newQuad(0, 0, 1, 1, W, H)
  band:setViewport(qx + c[1], qy + BAND[1], c[2] - c[1], BAND[2] - BAND[1], W, H)
  cap:setViewport(qx + c[1], qy + TOPFACE[1], c[2] - c[1], TOPFACE[2] - TOPFACE[1], W, H)
  love.graphics.setColor(1, 1, 1)
  -- (a band's top row at sheet row "at" lands where that row would be)
  local function put(quad, at) love.graphics.draw(sheet.image, quad, sx, sy, 0, s, s, ax - c[1], ay - at) end
  local h = BAND[2] - BAND[1]
  local at = BAND[1] - h
  while at > WALLTOP do put(band, at); at = at - h end
  put(band, WALLTOP)
  love.graphics.setColor(palette.get("fence"))         -- the top, in the wall trim's wood colour
  put(cap, WALLTOP - (TOPFACE[2] - TOPFACE[1]) + 2)
  love.graphics.setColor(1, 1, 1)
end

function rooms.fireplace(x, y, back)
  local pose = back and "fireplace_back" or "fireplace"
  if not rooms.part(pose, x, y) then return false end
  local sx, sy = iso.point(x, y)
  chimney(pose, sx, sy)
  fires.hearth(sx + (back and 6 or -6), sy + 4, back)     -- (the middle of the painted opening)
  return true
end

return rooms
