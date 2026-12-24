-- src/sit.lua: Thea or Leo sits down on a chair or a pew, in whatever they're wearing.
--
-- There's no painting of anybody sitting. The usual standing picture is bent
-- instead, at two joints: the hips and the knees. From the hips up it's only set
-- lower, the thighs reach forward, and the shins hang down from the knees. So it
-- works for every outfit, haircut and hat, now and later (Hans, 2026-12-23).
-- Where the seat, its front edge and its back are on each painting: data/seats.lua.
-- (Dad's armchair, with its quilt, is src/rest.lua. The canoe: src/boat.lua, src/player.lua.)
--
-- player.sitting = the seat: x, y = where its picture is anchored on screen, pose
-- and flip = which picture, marks = its lines in data/seats.lua, back = seen from
-- behind, over = draws a pew again in front of whoever sits there.
-- wx, wy = the middle of its footprint in world pixels (for sorting).
local map = require("src.map")
local iso = require("src.iso")
local furniture = require("src.furniture")
local heroes = require("data.heroes")
local painted = require("data.painted")
local input = require("src.input")
local seats = require("data.seats")
local player = require("src.player")

local sit = {}
local T = map.TILE

-- Heights in the standing picture, in its own pixels (its feet are at 98). The
-- hips are a little low, so the hands hang whole beside them.
local HIP, KNEE, FEET, MIDDLE = 65, 78, 98, 49

-- ------------------------------------------------------------ finding a seat
-- A chair or pew on this tile indoors, or nil
local function indoors(col, row)
  if map.letter(col, row) ~= "C" or not map.isInside(col, row) then return nil end
  local region = map.regionOfRow(row)
  local pose, flip, deep = furniture.chairAt(col, row, region)
  if not pose then return nil end
  local tx, ty = (col - 1) * T, (row - 1) * T
  local seat = { wx = tx + T / 2, wy = ty + deep, pose = pose, flip = flip, marks = seats[pose],
                 back = pose:find("_back$") ~= nil }
  seat.x, seat.y = iso.point(seat.wx, seat.wy)
  seat.y = seat.y - iso.liftAt(seat.wx, seat.wy)
  if seat.marks.high then
    seat.over = function() furniture.draw("C", col, row, tx, ty, region) end
  else
    seat.y = seat.y + furniture.drop(pose)
  end
  return seat
end

-- One of the café's chairs out on the street (data/town_things.lua), near (x, y)
local function outdoors(x, y)
  for _, t in ipairs(map.townThings) do
    if t.kind.pose == "chair" and math.abs(t.x - x) < 11 and math.abs(t.y - y) < 11 then
      local sx, sy = iso.point(t.x2, t.y2)               -- (as src/town_things.lua draws it)
      return { wx = t.x, wy = t.y, pose = "chair", flip = t.flip, marks = seats.chair, back = false,
               x = sx, y = sy + 1 - iso.liftAt(t.x, t.y) }
    end
  end
end

-- What Thea can do here (src/find_target.lua): col, row = the tile she faces
function sit.target(col, row)
  if player.sitting then return { kind = "sit", col = col, row = row, label = "Get up" } end
  local seat = indoors(col, row)
  if not seat and map.regionOfRow(row) == "village" then
    local fx, fy = player.facingVector()
    seat = outdoors(player.x + fx * 14, player.y + fy * 14)
  end
  return seat and { kind = "sit", col = col, row = row, label = "Sit down", seat = seat }
end

-- ------------------------------------------------------------ down and up
function sit.start(seat)
  player.sitting = seat
  seat.t = 0
end

function sit.stop() player.sitting = nil end

-- Once a frame. A step or a button gets her up (a frame later, so the same
-- press doesn't sit her down again)
function sit.update(dt)
  local s = player.sitting
  if not s then return end
  if s.leaving then sit.stop(); return end
  s.t = s.t + dt
  local dx, dy = input.getMove()
  if s.t > 0.3 and (dx ~= 0 or dy ~= 0 or input.wasPressed("use") or input.wasPressed("sweep")) then s.leaving = true end
end

-- ------------------------------------------------------------ the picture
-- Where a mark on a painting is on screen: (x, y) = where the painting is
-- anchored, scale = its size
function sit.point(mark, sheet, x, y, flip, scale)
  local anchor = painted.sheets[sheet].anchor
  local dx = (mark[1] - anchor[1]) * scale
  return x + (flip and -dx or dx), y + (mark[2] - anchor[2]) * scale
end

-- The bent picture as rows of corners: how far along the painting (y), and where
-- that row goes, from the hips. thigh = how far forward and down the knees are
-- (nil: seen from behind, so it stops at the hips).
function sit.rows(thigh)
  local rows = { { y = "top", dx = 0, dy = 0 }, { y = HIP, dx = 0, dy = 0 } }
  if thigh then
    rows[3] = { y = KNEE, dx = thigh[1], dy = thigh[2] }
    rows[4] = { y = FEET + 2, dx = thigh[1], dy = thigh[2] + FEET + 2 - KNEE }
  end
  return rows
end

local meshes = {}            -- one for each number of corners, reused
local function meshOf(corners)
  if not meshes[corners] then meshes[corners] = love.graphics.newMesh(corners, "strip", "dynamic") end
  return meshes[corners]
end

-- The hero, sitting, with their hips at (hx, hy) and their knees at (kx, ky), on
-- screen (no knees = seen from behind). flip = mirrored (as painted they face the
-- right). Returns false if a picture is missing.
function sit.figure(hx, hy, kx, ky, flip)
  local sprites = require("src.sprites")
  local hero = heroes[player.hero] or heroes.thea
  local sheet = sprites.painted[require("src.wardrobe").sheet() or hero.walk]
  local pose = sheet and sheet.def.poses[kx and "stand_front" or "stand_back"]
  if not pose then return false end
  local k = painted.scale * (hero.size or 1)
  local rows = sit.rows(kx and { math.abs(kx - hx) / k, (ky - hy) / k })
  local mesh = meshOf(#rows * 2)
  local qx, qy, qw = sheet.quads[pose.row][pose.frames[1]]:getViewport()
  local iw, ih = sheet.image:getDimensions()
  local room = sheet.def.anchor[2] - FEET               -- (a hat makes the picture taller)
  for i, r in ipairs(rows) do
    local y = r.y == "top" and -room or r.y
    local py = r.y == "top" and y - HIP or r.dy
    local v = (qy + room + y) / ih
    mesh:setVertex(i * 2 - 1, r.dx - MIDDLE, py, qx / iw, v)
    mesh:setVertex(i * 2, r.dx - MIDDLE + qw, py, (qx + qw) / iw, v)
  end
  mesh:setTexture(sheet.image)
  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(mesh, hx, hy, 0, flip and -k or k, k)
  return true
end

-- The part of a seat's painting that stands in front of whoever sits in it
function sit.cover(marks, sheetId, poseName, x, y, flip, scale)
  local sheet = require("src.sprites").painted[sheetId]
  if not (sheet and marks.cover) then return end
  local pose = sheet.def.poses[poseName]
  local qx, qy = sheet.quads[pose.row][pose.frames[1]]:getViewport()
  local iw, ih = sheet.image:getDimensions()
  local mesh = meshOf(#marks.cover * 2)
  for i, c in ipairs(marks.cover) do
    mesh:setVertex(i * 2 - 1, c[1], c[2], (qx + c[1]) / iw, (qy + c[2]) / ih)
    mesh:setVertex(i * 2, c[3], c[4], (qx + c[3]) / iw, (qy + c[4]) / ih)
  end
  mesh:setTexture(sheet.image)
  love.graphics.setColor(1, 1, 1)
  local anchor = sheet.def.anchor
  love.graphics.draw(mesh, x, y, 0, flip and -scale or scale, scale, anchor[1], anchor[2])
end

-- On a chair or a pew. Returns false if a picture is missing (then she stands beside it)
function sit.draw()
  local s = player.sitting
  local x, y, marks = iso.snap(s.x), iso.snap(s.y), s.marks
  local sheet, scale = "base.furniture", painted.scale
  -- a chair facing us is painted facing the lower left, the heroes the lower right
  local flip = s.flip or false
  if not s.back then flip = not flip end
  if marks.high then
    if not sit.figure(x, y - marks.high, nil, nil, flip) then return false end
    s.over()
    return true
  end
  local hx, hy = sit.point(marks.hips, sheet, x, y, s.flip, scale)
  local kx, ky
  if marks.knees then kx, ky = sit.point(marks.knees, sheet, x, y, s.flip, scale) end
  if not sit.figure(hx, hy, kx, ky, flip) then return false end
  sit.cover(marks, sheet, s.pose, x, y, s.flip, scale)
  return true
end

return sit
