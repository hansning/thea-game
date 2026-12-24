-- src/fish_shadows.lua: soft dark fish shapes drifting under the lake (data/fish.lua).
-- Just for looks: they circle slowly, dart away when the hero comes close, and
-- drift back a little later. Only the ones on screen are drawn, and none
-- in winter, when the lake is frozen over.

local data = require("data.fish")
local map = require("src.map")
local iso = require("src.iso")
local palette = require("data.palette")
local day = require("src.day")

local shadows = { list = {} }
local T = map.TILE
local time = 0

for i, def in ipairs(data.list) do
  shadows.list[i] = { def = def, x = 0, y = 0, dx = 1, dy = 0, show = 1, lap = i * 1.7 }
end

-- Where a fish is on its slow lap: a lopsided loop about a tile across
local function onLap(f)
  local a = f.lap + time * 2 * math.pi / f.def.turn
  return (f.def.col - 0.5) * T + math.cos(a) * 20,
    (map.regions.farm.first + f.def.row - 1.5) * T + math.sin(a) * 13 + math.sin(a * 2) * 4
end

-- dt = real seconds; region = the place the hero is in; player = where
function shadows.update(dt, region, player)
  if region ~= "farm" then return end
  time = time + dt
  for _, f in ipairs(shadows.list) do
    if f.gone then
      f.gone = f.gone + dt
      f.x, f.y = f.x + f.dx * data.dart * dt, f.y + f.dy * data.dart * dt
      f.show = math.max(0, 1 - f.gone * 1.8)
      if f.gone > data.away then f.gone, f.show = nil, 0 end
    else
      local x, y = onLap(f)
      local gapX, gapY = x - player.x, y - player.y
      local gap = math.sqrt(gapX * gapX + gapY * gapY)
      if gap < data.shy then
        if f.show > 0 then                  -- off it goes, straight away from her
          f.gone, f.dx, f.dy = 0, gapX / math.max(gap, 1), gapY / math.max(gap, 1)
        end
      else
        local mx, my = x - f.x, y - f.y
        local step = math.sqrt(mx * mx + my * my)
        if step > 0.001 and step < T then f.dx, f.dy = mx / step, my / step end
        f.x, f.y = x, y
        f.show = math.min(1, f.show + dt * 0.7)
      end
    end
  end
end

-- One fish: a long body and a tail that swings, flat on the water
local function drawFish(f)
  local x, y = iso.point(f.x, f.y)
  local nx, ny = iso.point(f.x + f.dx * 10, f.y + f.dy * 10)
  local ux, uy = nx - x, ny - y
  local long = math.max(0.001, math.sqrt(ux * ux + uy * uy))
  ux, uy = ux / long, uy / long
  local half = f.def.size / 2
  local wide = half * 0.36
  local swing = math.sin(time * (f.gone and 26 or 5) + f.lap) * half * 0.35
  love.graphics.setColor(palette.get("ink", 0.26 * f.show))
  local tailX, tailY = x - ux * half, y - uy * half
  love.graphics.polygon("fill", x + ux * half, y + uy * half,
    x + ux * half * 0.4 - uy * wide, y + uy * half * 0.4 + ux * wide,
    x - ux * half * 0.3 - uy * wide * 0.8, y - uy * half * 0.3 + ux * wide * 0.8,
    tailX, tailY,
    x - ux * half * 0.3 + uy * wide * 0.8, y - uy * half * 0.3 - ux * wide * 0.8,
    x + ux * half * 0.4 + uy * wide, y + uy * half * 0.4 - ux * wide)
  local endX, endY = tailX - ux * half * 0.5 - uy * swing, tailY - uy * half * 0.5 + ux * swing
  love.graphics.polygon("fill", tailX, tailY, endX - uy * wide * 0.8, endY + ux * wide * 0.8,
    endX + uy * wide * 0.8, endY - ux * wide * 0.8)
end

-- x0 to y1 = the part of the world on screen, in screen pixels
function shadows.draw(region, x0, y0, x1, y1)
  if region ~= "farm" or day.season().frozen then return end
  for _, f in ipairs(shadows.list) do
    if f.show > 0 then
      local x, y = iso.point(f.x, f.y)
      if x > x0 - 20 and x < x1 + 20 and y > y0 - 20 and y < y1 + 20 then drawFish(f) end
    end
  end
  love.graphics.setColor(1, 1, 1)
end

return shadows
