-- src/kerbs.lua: a row of small kerb stones along the edges of the town's
-- streets, sidewalks and squares (Hans, 2026-12-23: "the paths in town could
-- use a better definition along the border").
-- They're painted into the ground picture once (src/world_draw.lua paints a
-- square of ground at a time), so they cost nothing while she walks.
local iso = require("src.iso")
local map = require("src.map")
local palette = require("data.palette")

local kerbs = {}
local T = map.TILE

-- c, Z = cobbles; s, N, ! = flagstones (the notice board and stalls stand on them)
local PAVED = { c = "road", Z = "road", s = "stone", N = "stone", ["!"] = "stone" }
local STONES = { "limestone", "fur_grey", "limestone", "limestone" }
-- the four sides of a tile: the neighbour there, where the edge starts, and
-- which way it runs (in tiles)
local SIDES = { { 0, -1, 0, 0, 1, 0 }, { 0, 1, 0, 1, 1, 0 }, { -1, 0, 0, 0, 0, 1 }, { 1, 0, 1, 0, 0, 1 } }

-- a stone's four corners, from a box in world pixels, standing up pixels high
local function face(x1, y1, x2, y2, up)
  local pts = {}
  for _, p in ipairs({ { x1, y1 }, { x2, y1 }, { x2, y2 }, { x1, y2 } }) do
    local sx, sy = iso.point(p[1], p[2])
    pts[#pts + 1] = sx
    pts[#pts + 1] = sy - iso.liftAt(p[1], p[2]) - up
  end
  return pts
end

-- One side of one tile. wide = how far across the kerb is, in world pixels
local function edge(col, row, side, wide)
  local ax, ay = (col - 1 + side[3]) * T, (row - 1 + side[4]) * T
  local along = side[5] == 1
  local at, n = 0, (col * 31 + row * 17 + side[3] * 7 + side[4] * 13) % 97
  while at < T do
    n = (n * 29 + 11) % 97                        -- (always the same stones in the same place)
    local long = math.min(6 + n % 4, T - at)
    if T - at - long < 4 then long = T - at end   -- no slivers at the end
    local a, b = at + 0.4, at + long - 0.4
    local x1, y1, x2, y2
    if along then x1, y1, x2, y2 = ax + a, ay - wide / 2, ax + b, ay + wide / 2
    else x1, y1, x2, y2 = ax - wide / 2, ay + a, ax + wide / 2, ay + b end
    love.graphics.setColor(palette.get("fur_dark", 0.75))         -- its dark foot
    love.graphics.polygon("fill", face(x1 - 0.6, y1 - 0.6, x2 + 0.6, y2 + 0.6, -0.4))
    love.graphics.setColor(palette.get(STONES[n % #STONES + 1]))
    love.graphics.polygon("fill", face(x1, y1, x2, y2, 0.8))
    at = at + long
  end
end

-- Every kerb among tiles c1..c2, r1..r2 of a place (map.regions[...])
function kerbs.draw(region, c1, c2, r1, r2)
  if region.indoors then return end
  for row = math.max(r1, region.first), math.min(r2, region.last) do
    for col = math.max(c1, 1), math.min(c2, region.cols) do
      local here = PAVED[map.letter(col, row)]
      if here then
        for i, side in ipairs(SIDES) do
          local c, r = col + side[1], row + side[2]
          local inside = c >= 1 and c <= region.cols and r >= region.first and r <= region.last
          local ch = inside and map.letter(c, r)
          local there = ch and PAVED[ch]
          -- (nothing along a building's wall, at the dock, or off the map)
          if ch and not there and not ch:match("[%d&D=]") then edge(col, row, side, 5)
          -- between the road and its sidewalk: a narrower one, laid once
          elseif there and there ~= here and here == "road" then edge(col, row, side, 3) end
        end
      end
    end
  end
end

return kerbs
