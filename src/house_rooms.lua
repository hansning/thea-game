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

-- Only sheet columns u1..u2 of a part (to fill a small gap)
local slice
function rooms.slice(pose, x, y, u1, u2, tint)
  local sheet = sprites.painted["base.house_rooms"]
  local p = sheet and sheet.def.poses[pose]
  if not p then return false end
  local qx, qy, _, qh = sheet.quads[p.row][p.frames[1]]:getViewport()
  local W, H = sheet.image:getDimensions()
  slice = slice or love.graphics.newQuad(0, 0, 1, 1, W, H)
  slice:setViewport(qx + u1, qy, u2 - u1, qh, W, H)
  local sx, sy = iso.point(x, y)
  local s = require("data.painted").scale
  love.graphics.setColor(tint and tint[1] or 1, tint and tint[2] or 1, tint and tint[3] or 1)
  love.graphics.draw(sheet.image, slice, sx, sy, 0, s, s, sheet.def.anchor[1] - u1, sheet.def.anchor[2])
  love.graphics.setColor(1, 1, 1)
  return true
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
  local x, y = (col - 1) * T, (row - 1) * T
  -- homes keep the plaster's own cream; other buildings wash it halfway
  -- toward their own wall colour, so the store, the bar and the barn differ
  local tint
  if look and region:sub(1, 5) ~= "home_" then
    local r, g, bl = palette.get(look.walls[2])
    tint = { 0.5 + r * 0.5, 0.5 + g * 0.5, 0.5 + bl * 0.5 }
  end
  if b.notch then
    -- the back corner post: both walls' plaster is carried the last few
    -- pixels into the corner, so the two tops join without a dip
    -- (Hans 2026-12-23: "corner painting all look a bit funny")
    if b[1] == 18 and b[2] == 18 then
      rooms.slice("back_plain", x, y + 18, 72, 84, tint)
      rooms.slice("left_plain", x + 18, y, 12, 24, tint)
    end
    return true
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
-- up to the top of the wall by repeating a band of its own stones. In the
-- sheet's own pixels: the stack's columns in each picture, the band repeated,
-- and the wall top (the middle of the cut).
local STACK = { fireplace = { 14, 44 }, fireplace_back = { 52, 82 } }
local BAND, WALLTOP = { 52, 60 }, 35
-- Its top is cut along the slope of the wall it stands against, like the
-- walls' own cut tops (Hans 2026-12-23: "terminated at a wrong angle"): a
-- left wall's top rises to the right on screen, a back wall's falls.
local mesh                           -- one small mesh, reused (up to 5 corners)
local function clipBelow(pts, top)
  -- keep the part of a polygon below the line top(u) (Sutherland-Hodgman)
  local out = {}
  for i = 1, #pts do
    local p, q = pts[i], pts[i % #pts + 1]
    local pin, qin = p[2] >= top(p[1]), q[2] >= top(q[1])
    if pin then out[#out + 1] = p end
    if pin ~= qin then
      local dp, dq = p[2] - top(p[1]), q[2] - top(q[1])
      local t = dp / (dp - dq)
      out[#out + 1] = { p[1] + (q[1] - p[1]) * t, p[2] + (q[2] - p[2]) * t }
    end
  end
  return out
end
local function chimney(pose, sx, sy, back)
  local sheet = sprites.painted["base.house_rooms"]
  local p = sheet and sheet.def.poses[pose]
  if not p then return end
  local qx, qy = sheet.quads[p.row][p.frames[1]]:getViewport()
  local W, H = sheet.image:getDimensions()
  local c = STACK[pose]
  local s = require("data.painted").scale
  local ax, ay = sheet.def.anchor[1], sheet.def.anchor[2]
  local w, h = c[2] - c[1], BAND[2] - BAND[1]
  -- the cut line, in the sheet's pixels: half a pixel up or down per pixel across
  local drop = w / 2
  local lTop = back and WALLTOP - drop / 2 or WALLTOP + drop / 2
  local function top(u) return lTop + (back and 1 or -1) * (u - c[1]) / 2 end
  local lowest = math.max(top(c[1]), top(c[2]))
  local highest = math.min(top(c[1]), top(c[2]))
  local function X(u) return sx + (u - ax) * s end
  local function Y(v) return sy + (v - ay) * s end
  mesh = mesh or love.graphics.newMesh(5, "fan", "stream")
  mesh:setTexture(sheet.image)
  love.graphics.setColor(1, 1, 1)
  -- bands of its own stones, from the painted top upward, each cut by the line
  local at = BAND[1] - h
  while at + h > highest do
    local pts = { { c[1], at }, { c[2], at }, { c[2], at + h }, { c[1], at + h } }
    if at < lowest then pts = clipBelow(pts, top) end
    if #pts >= 3 then
      local verts = {}
      for i, q in ipairs(pts) do
        verts[i] = { X(q[1]), Y(q[2]), (qx + q[1]) / W, (qy + BAND[1] + q[2] - at) / H, 1, 1, 1, 1 }
      end
      for i = #verts + 1, 5 do verts[i] = verts[#verts] end
      mesh:setVertices(verts)
      mesh:setDrawRange(1, #pts)
      love.graphics.draw(mesh)
    end
    at = at - h
  end
  -- the cut top: a thin strip of the wall trim's wood, along the line
  local t = 3
  love.graphics.setColor(palette.get("fence"))
  love.graphics.polygon("fill", X(c[1]), Y(top(c[1])), X(c[2]), Y(top(c[2])),
    X(c[2]), Y(top(c[2]) + t), X(c[1]), Y(top(c[1]) + t))
  love.graphics.setColor(palette.get("ink"))
  love.graphics.line(X(c[1]), Y(top(c[1])), X(c[2]), Y(top(c[2])))
  love.graphics.setColor(1, 1, 1)
end

function rooms.fireplace(x, y, back)
  local pose = back and "fireplace_back" or "fireplace"
  if not rooms.part(pose, x, y) then return false end
  local sx, sy = iso.point(x, y)
  chimney(pose, sx, sy, back)
  fires.hearth(sx + (back and 6 or -6), sy + 4, back)     -- (the middle of the painted opening)
  return true
end

return rooms
