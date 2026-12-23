-- src/climb.lua: climbing the crags (Hans, 2026-12-23). Facing a stepped crag or a
-- broken row, A takes Thea up in two hops. From the top, the way she's pushed is
-- where she hops next: over to another crag if one stands there, or down to the
-- ground. A or B brings her back down where she started. Tall crags are too steep.
local map = require("src.map")
local iso = require("src.iso")
local input = require("src.input")
local player = require("src.player")
local cave = require("src.cave")

local climb = {}
local T = map.TILE
local HOP = 0.3            -- seconds for one hop
local ARC = 9              -- how high a hop swings, in pixels
local REACH = 5            -- how many tiles away the next crag can be
-- Where feet stand on each crag's picture, in pixels at full size: across from its
-- middle and up from its foot, for the top and for the ledge halfway
local SPOTS = {
  [2] = { top = { 0, 78 }, half = { 29, 50 }, both = true },      -- (it has a ledge on each side)
  [3] = { top = { 31, 68 }, half = { -4, 47 } },
}

local function hereOf(row)
  local r = map.regions[map.regionOfRow(row) or ""]
  return r and r.place and not r.indoors and r or nil
end

-- A crag she could stand on: its shape, size and mirroring, or nil
local function climbable(col, row)
  local here = hereOf(row)
  if not here then return nil end
  local shape, scale, flip = cave.crag(here, col, row)
  if shape and SPOTS[shape] then return shape, scale, flip end
end

-- One spot on a crag. side = -1 or 1: which side of the screen she comes from
local function spot(col, row, which, side)
  local shape, scale, flip = climbable(col, row)
  local def = SPOTS[shape]
  local across, up = def[which][1], def[which][2]
  if which == "half" and def.both then across = across * side elseif flip then across = -across end
  return { x = (col - 0.5) * T, y = (row - 0.5) * T, across = across * scale, lift = up * scale - 7 }
end

-- The nearest crag to climb from (col, row), at most `reach` tiles off, more or less
-- that way (dx, dy = one long, on the grid; aim = how nearly, 1 = exactly)
function climb.nearest(col, row, reach, aim, dx, dy)
  local best, bestD
  local here = hereOf(math.floor(row))
  for r = math.floor(row - reach), math.ceil(row + reach) do
    for c = math.floor(col - reach), math.ceil(col + reach) do
      local cx, cy = c - col, r - row
      local d = math.sqrt(cx * cx + cy * cy)
      if d > 0.5 and d <= reach and (cx * dx + cy * dy) / d > aim and hereOf(r) == here
          and climbable(c, r) and (not best or d < bestD) then best, bestD = { c, r }, d end
    end
  end
  return best
end

-- What A does (src/find_target.lua): climb the crag in front of her, or come down
function climb.target()
  if player.perch then
    return { kind = "climb", down = true, col = player.perch.col, row = player.perch.row, label = "Climb down",
             note = "I can hop across, too (push toward a crag)" }
  end
  -- (the rocks are much wider than their tile, so the nearest one roughly ahead counts)
  local best = climb.nearest(player.x / T + 0.5, player.y / T + 0.5, 2.8, 0.6, player.facingVector())
  if best then return { kind = "climb", col = best[1], row = best[2], label = "Climb" } end
end

local function now()       -- where she is this moment, as the start of the next hop
  local p = player.perch
  return { x = player.x, y = player.y, across = p and p.across or 0, lift = p and p.lift or 0 }
end

-- Up onto a crag, by way of its ledge
function climb.up(col, row)
  local from = now()
  local sx = iso.point(player.x - (col - 0.5) * T, player.y - (row - 0.5) * T)
  local p = player.perch or { home = { x = player.x, y = player.y } }
  p.across, p.lift, p.col, p.row, p.t = from.across, from.lift, col, row, 0
  p.hops = { from, spot(col, row, "half", sx < 0 and -1 or 1), spot(col, row, "top", 1) }
  player.perch = p
  player.faceToward((col - 0.5) * T, (row - 0.5) * T)
end

local function downTo(x, y)
  local p = player.perch
  p.hops, p.t, p.landing = { now(), { x = x, y = y, across = 0, lift = 0 } }, 0, true
  player.faceToward(x, y)
end

-- Off the crag at once (sleep, saving), back where she climbed from
function climb.leave()
  local p = player.perch
  if p then player.x, player.y, player.perch = p.home.x, p.home.y, nil end
end

-- The nearest crag that way (dx, dy = one long, on the grid), else open ground
local function hopToward(dx, dy)
  local p = player.perch
  local best = climb.nearest(p.col, p.row, REACH, 0.8, dx, dy)
  if best then climb.up(best[1], best[2]); return end
  for d = 2, 5, 0.5 do
    local x, y = player.x + dx * d * T, player.y + dy * d * T
    local c, r = map.tileOf(x, y)
    if hereOf(r) == hereOf(p.row) and hereOf(r) and c >= 1 and c <= hereOf(r).cols and map.heightAt(c, r) >= 0
        and player.canStand(x, y) then downTo(x, y); return end
  end
end

-- dt = real seconds; dx, dy = the way she's pushed, on the grid
function climb.update(dt, dx, dy)
  local p = player.perch
  if not p then return end
  if p.hops then
    p.t = p.t + dt / HOP
    if p.t >= 1 then
      p.t = p.t - 1
      table.remove(p.hops, 1)
    end
    local a, b = p.hops[1], p.hops[2]
    if b then
      local k = p.t
      player.x, player.y = a.x + (b.x - a.x) * k, a.y + (b.y - a.y) * k
      p.across = a.across + (b.across - a.across) * k
      p.lift = a.lift + (b.lift - a.lift) * k + math.sin(k * math.pi) * ARC
    else
      player.x, player.y, p.across, p.lift, p.hops = a.x, a.y, a.across, a.lift, nil
      if p.landing then player.perch = nil else p.still = true end
    end
    return
  end
  -- (a fresh push for each hop, so holding the pad doesn't send her straight off again)
  if dx == 0 and dy == 0 then p.still = nil
  elseif not p.still then
    local d = math.sqrt(dx * dx + dy * dy)
    hopToward(dx / d, dy / d)
  end
  if not p.hops and input.wasPressed("back") then climb.down() end
end

function climb.down()
  local p = player.perch
  if p and not p.hops then downTo(p.home.x, p.home.y) end
end

return climb
