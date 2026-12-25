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

-- Measured on the standing picture, in its own pixels (the heroes stand alike in
-- every outfit): its soles, the bend at the hips, the knees (just under the apron's
-- hem), where the body meets a seat behind, and how low the hands hang. LEFT, RIGHT = the body between the arms.
local FEET, HIP, KNEE, SEAT, HANDS = 98, 62, 73, 66, 68
local LEFT, MIDDLE, RIGHT = 38, 49, 62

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

-- The bent picture, in parts. Each has two rows of corners: { how far down the
-- painting, where that goes from the hips }, and from which x to which x it reaches.
-- knee = where the knees are from the hips, floor = how far below them the soles are.
-- Several parts, because from behind they're drawn in another order (sit.figure).
function sit.parts(back, knee, floor)
  local kx, ky = knee and knee[1] or 0, knee and knee[2] or 0
  local down = math.min(FEET - KNEE, floor or FEET)       -- (legs never stretch)
  local still = { 0, 0 }
  local parts = {
    thighs = { { HIP, still }, { KNEE, { kx, ky } } },
    shins = { { KNEE, { kx, ky } }, { FEET, { kx, ky + down } } },
  }
  if back then
    parts.body = { { "top", still }, { SEAT, { 0, SEAT - HIP } } }
  else
    -- (the hands hang beside the lap, so they aren't bent with it)
    parts.body = { { "top", still }, { HIP, still } }
    parts.left = { { HIP, still }, { HANDS, { 0, HANDS - HIP } }, to = LEFT }
    parts.right = { { HIP, still }, { HANDS, { 0, HANDS - HIP } }, from = RIGHT }
    parts.thighs.from, parts.thighs.to = LEFT, RIGHT
  end
  return parts
end

local meshes = {}            -- one for each part, reused
local function meshOf(name, corners)
  if not meshes[name] then meshes[name] = love.graphics.newMesh(corners, "strip", "dynamic") end
  return meshes[name]
end

-- The hero, sitting. hips, knees = { x, y } on screen, floor = the y of the ground
-- under the knees (no knees = the legs can't be seen). back = seen from behind; flip =
-- mirrored (as painted they face the right). between = draws the seat between the shins
-- and the rest, when they hang down behind it. Returns false if a picture is missing.
function sit.figure(hips, knees, floor, back, flip, between)
  local sprites = require("src.sprites")
  local hero = heroes[player.hero] or heroes.thea
  local sheet = sprites.painted[require("src.wardrobe").sheet() or hero.walk]
  local pose = sheet and sheet.def.poses[back and "stand_back" or "stand_front"]
  if not pose then return false end
  local k = painted.scale * (hero.size or 1)
  local parts = sit.parts(back, knees and { math.abs(knees[1] - hips[1]) / k, (knees[2] - hips[2]) / k },
    knees and (floor - knees[2]) / k)
  local qx, qy, qw = sheet.quads[pose.row][pose.frames[1]]:getViewport()
  local iw, ih = sheet.image:getDimensions()
  local room = sheet.def.anchor[2] - FEET               -- (a hat makes the picture taller)
  local function draw(name)
    local mesh, part = meshOf(name, 4), parts[name]
    local x1, x2 = part.from or 0, part.to or qw
    for i, row in ipairs(part) do
      local y, dx, dy = row[1], row[2][1], row[2][2]
      if y == "top" then y = -room; dy = y - HIP end
      local v = (qy + room + y) / ih
      mesh:setVertex(i * 2 - 1, x1 + dx - MIDDLE, dy, (qx + x1) / iw, v)
      mesh:setVertex(i * 2, x2 + dx - MIDDLE, dy, (qx + x2) / iw, v)
    end
    mesh:setTexture(sheet.image)
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(mesh, hips[1], hips[2], 0, flip and -k or k, k)
  end
  -- the farthest part first: from behind that's the shins, from the front the body
  if back then
    if knees then
      draw("shins")
      if between then between() end
      draw("thighs")
    end
    draw("body")
  else
    draw("body"); draw("shins"); draw("thighs"); draw("left"); draw("right")
  end
  return true
end

-- Part of a seat's painting drawn again (shape = cover or bench in data/seats.lua).
-- name = its mesh's, if its picture has another shape too
function sit.cover(shape, sheetId, poseName, x, y, flip, scale, name)
  local sheet = require("src.sprites").painted[sheetId]
  if not (sheet and shape) then return end
  local pose = sheet.def.poses[poseName]
  local qx, qy = sheet.quads[pose.row][pose.frames[1]]:getViewport()
  local iw, ih = sheet.image:getDimensions()
  local mesh = meshOf(name or poseName, #shape * 2)
  for i, c in ipairs(shape) do
    mesh:setVertex(i * 2 - 1, c[1], c[2], (qx + c[1]) / iw, (qy + c[2]) / ih)
    mesh:setVertex(i * 2, c[3], c[4], (qx + c[3]) / iw, (qy + c[4]) / ih)
  end
  mesh:setTexture(sheet.image)
  love.graphics.setColor(1, 1, 1)
  local anchor = sheet.def.anchor
  love.graphics.draw(mesh, x, y, 0, flip and -scale or scale, scale, anchor[1], anchor[2])
end

-- The hero where a seat's marks say (data/seats.lua). seatFlip = the seat's painting
-- is mirrored, flip = the hero's is
function sit.onMarks(marks, sheet, x, y, seatFlip, scale, back, flip, between)
  local function at(mark) return { sit.point(mark, sheet, x, y, seatFlip, scale) } end
  local floor = at({ 0, marks.floor })[2]
  return sit.figure(at(marks.hips), at(marks.knees), floor, back, flip, between)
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
    if not sit.figure({ x, y - marks.high }, nil, nil, true, flip) then return false end
    s.over()
    return true
  end
  local function chair() require("src.sprites").drawPainted(sheet, s.pose, 0, x, y, s.flip) end
  if not sit.onMarks(marks, sheet, x, y, s.flip, scale, s.back, flip, chair) then return false end
  sit.cover(marks.cover, sheet, s.pose, x, y, s.flip, scale)
  return true
end

return sit
