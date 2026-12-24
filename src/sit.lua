-- src/sit.lua: Thea or Leo sits down on a chair or a pew, in whatever they're wearing.
--
-- There's no painting of anybody sitting. The usual standing picture is bent
-- instead, at two joints: the hips and the knees. From the hips up it's only set
-- lower, the thighs reach forward, and the shins hang down from the knees. So it
-- works for every outfit, haircut and hat, now and later (Hans, 2026-12-23).
-- Seen from behind, the chair's own back hides the legs.
-- (Dad's armchair, with its quilt, is src/rest.lua. The canoe uses sit.figure: src/player.lua.)
--
-- player.sitting = where: wx, wy = the middle of the seat's footprint in world
-- pixels, back = seen from behind, flip = mirrored, over = draws the chair again
-- in front of whoever sits there (from behind).
local map = require("src.map")
local iso = require("src.iso")
local furniture = require("src.furniture")
local heroes = require("data.heroes")
local painted = require("data.painted")
local input = require("src.input")
local player = require("src.player")

local sit = {}
local T = map.TILE

-- Heights in the standing picture (its feet are at 98), and how far the thighs
-- bring the knees forward and down on screen. Pixels in the painting. (The hips are
-- a little low, so the hands hang whole beside them.)
local HIP, KNEE, FEET, MIDDLE = 65, 78, 98, 49
local THIGH = { 12, 9 }
local SEAT, PEW = 8.5, 10.5   -- how high a chair and a pew are, in world pixels

-- ------------------------------------------------------------ finding a seat
-- A chair or pew on this tile indoors, or nil
local function indoors(col, row)
  if map.letter(col, row) ~= "C" or not map.isInside(col, row) then return nil end
  local region = map.regionOfRow(row)
  local pose, flip, deep = furniture.chairAt(col, row, region)
  if not pose then return nil end
  local x, y = (col - 1) * T, (row - 1) * T
  local back = pose:find("_back$") ~= nil
  return { wx = x + T / 2, wy = y + deep, back = back, flip = flip, high = pose == "pew_back" and PEW or SEAT,
           over = back and function() furniture.draw("C", col, row, x, y, region) end or nil }
end

-- One of the café's chairs out on the street (data/town_things.lua), near (x, y)
local function outdoors(x, y)
  for _, t in ipairs(map.townThings) do
    if t.kind.pose == "chair" and math.abs(t.x - x) < 11 and math.abs(t.y - y) < 11 then
      return { wx = t.x, wy = t.y, flip = t.flip, high = SEAT }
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
-- The bent picture as rows of corners: how far along the painting (y), and
-- where that row goes, from the hips. Seen from behind it stops at the hips.
function sit.rows(back)
  local rows = { { y = "top", dx = 0, dy = 0 }, { y = HIP, dx = 0, dy = 0 } }
  if not back then
    rows[3] = { y = KNEE, dx = THIGH[1], dy = THIGH[2] }
    rows[4] = { y = FEET + 2, dx = THIGH[1], dy = THIGH[2] + FEET + 2 - KNEE }
  end
  return rows
end

local meshes = {}            -- one for each view, reused
-- The hero, sitting, with their hips at (x, y). back = seen from behind; flip = mirrored
-- (as painted they face the right). Returns false if a picture is missing.
function sit.figure(x, y, back, flip)
  local sprites = require("src.sprites")
  local hero = heroes[player.hero] or heroes.thea
  local sheet = sprites.painted[require("src.wardrobe").sheet() or hero.walk]
  local pose = sheet and sheet.def.poses[back and "stand_back" or "stand_front"]
  if not pose then return false end
  local rows = sit.rows(back)
  local mesh = meshes[back or false]
  if not mesh then
    mesh = love.graphics.newMesh(#rows * 2, "strip", "dynamic")
    meshes[back or false] = mesh
  end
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
  local k = painted.scale * (hero.size or 1)
  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(mesh, x, y, 0, flip and -k or k, k)
  return true
end

-- On a chair or a pew. Returns false if a picture is missing (then she stands beside it)
function sit.draw()
  local s = player.sitting
  -- a chair seen from the front is painted facing the lower left, the heroes the lower right
  local flip = s.flip or false
  if not s.back then flip = not flip end
  local x, y = iso.point(s.wx, s.wy)
  y = y - iso.liftAt(s.wx, s.wy) - s.high
  if not sit.figure(iso.snap(x), iso.snap(y), s.back, flip) then return false end
  if s.over then s.over() end
  return true
end

return sit
