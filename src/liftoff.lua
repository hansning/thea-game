-- src/liftoff.lua: the roof lifts off when Thea goes indoors (Hans,
-- 2026-12-15; which buildings: data/liftoff.lua).
--
-- How it works: the rooms are still their own band of rows in the map
-- (src/map.lua), so the rules, saving and furniture don't change. Only the
-- drawing is clever: the rooms are drawn shifted so their way out (E) lands
-- on the farm's door (D). main.lua draws the farm first (without the house),
-- then a paper haze beyond a ring round the house, then the rooms on top,
-- then the house's painting fading out (or back in when she leaves).
-- An upper floor (the attic) lines up with the floor below it and is drawn
-- one storey higher; the floor below dims while Thea is up there.
--
-- Positions: "world" = the map's own world units; "farm frame" = where a
-- point inside the rooms sits on the farm (world + offset).

local map = require("src.map")
local data = require("data.liftoff")

local liftoff = {
  fade = 0,         -- 0 = roof on, 1 = roof fully lifted off
  door = nil,       -- the building's front door on the farm (src/map.lua doors)
  floor = nil,      -- the region of the floor Thea is on (nil outside)
  shiftX = 0,       -- the camera's leftover jump after walking through (eases to 0)
  shiftY = 0,
}

local T = map.TILE

-- The town rooms (data/interiors.lua) lift off too: src/map.lua marks them
for name, r in pairs(map.regions) do
  if r.liftoff and data.buildings[name] == nil then
    -- (a floor above another, like the lighthouse's lamp room, may sit higher: storey)
    data.buildings[name] = r.above and { above = r.above, storey = r.look and r.look.storey } or true
  end
end

-- The ground floor a region belongs to ("house" for both "house" and "house_up")
local function groundOf(region)
  local b = region and data.buildings[region]
  if not b then return nil end
  if type(b) == "table" and b.above then return groundOf(b.above) end
  return region
end
liftoff.groundOf = groundOf

-- Does this door lift a roof off (rather than zooming)?
function liftoff.handles(door)
  return door ~= nil and data.buildings[door.region] ~= nil
end

-- Each building's front door, by its ground floor's region
local frontDoor = {}
for _, d in ipairs(map.doors) do
  if not d.stairs and not d.boat and data.buildings[d.region] == true then frontDoor[d.region] = d end
end
-- The farm door of the building this region is part of, if it lifts off
function liftoff.doorFor(region)
  local g = groundOf(region)
  return g and frontDoor[g]
end

-- How far a floor's rooms are moved to sit on the farm, in world units
function liftoff.offset(region)
  local b = data.buildings[region]
  if type(b) == "table" and b.above then
    -- lined up with the floor below: same columns, its rows moved down to match
    local ox, oy = liftoff.offset(b.above)
    return ox, oy + (map.regions[b.above].first - map.regions[region].first) * T
  end
  local d = frontDoor[region]
  return (d.col - d.exit.col) * T, (d.row - d.exit.row) * T
end

-- How many storeys up a floor is (0 = the ground floor)
function liftoff.level(region)
  local b = data.buildings[region]
  if type(b) == "table" and b.above then return 1 + liftoff.level(b.above) end
  return 0
end

-- How far up the screen a floor is drawn (screen units)
function liftoff.raise(region)
  local b = data.buildings[region]
  if type(b) == "table" and b.above then return (b.storey or data.storey) + liftoff.raise(b.above) end
  return 0
end

-- A point inside the rooms, in the farm frame (points outside stay put)
function liftoff.toFarm(x, y, region)
  if not (region and data.buildings[region] and liftoff.doorFor(region)) then return x, y end
  local ox, oy = liftoff.offset(region)
  return x + ox, y + oy
end

-- Thea has just walked through a lift-off door (or up or down the stairs):
-- fromX, fromY and toX, toY are where she was and is now, in the farm frame.
-- The camera and Thea's picture keep the difference and let it ease away, so
-- neither jumps (world_draw draws her shifted by it).
function liftoff.walkedThrough(fromX, fromY, toX, toY)
  liftoff.shiftX, liftoff.shiftY = fromX - toX, fromY - toY
  liftoff.shift = { x = liftoff.shiftX, y = liftoff.shiftY, t = 0 }
end

-- Roofs that lift off right where they stand, over farm ground (Hans,
-- 2026-12-22: greenhouses Thea builds herself). There's no room to walk
-- into: the inside is the farm's own tiles under the roof. Other code fills
-- this list, each { col, row, w, h } in tiles (the rectangle under the roof),
-- and draws its roof with liftoff.roofAlpha(roof). While Thea's feet are in
-- one, that roof fades away and the paper haze rings it (main.lua).
liftoff.roofs = {}
liftoff.roof = nil        -- the roof Thea is under (or the one still fading back)

-- How solid to draw a roof from liftoff.roofs (1 = all there, 0 = lifted off)
function liftoff.roofAlpha(roof)
  if roof ~= liftoff.roof then return 1 end
  return 1 - liftoff.eased()
end

-- The roof (from liftoff.roofs) over a tile on the farm, if any
local function roofOver(col, row)
  for _, r in ipairs(liftoff.roofs) do
    if col >= r.col and col < r.col + r.w and row >= r.row and row < r.row + r.h then return r end
  end
end

-- Each frame: fade the roof toward on (outside) or off (inside the building).
-- region = the region Thea is in now; col, row = the tile under her feet.
function liftoff.update(dt, region, col, row)
  local d = liftoff.doorFor(region)
  if d then liftoff.door, liftoff.floor = d, region else liftoff.floor = nil end
  local under = not d and region == "farm" and col and roofOver(col, row) or nil
  if under then liftoff.roof = under end
  local target = (d or under) and 1 or 0
  local step = dt / data.fadeTime
  if liftoff.fade < target then liftoff.fade = math.min(target, liftoff.fade + step)
  elseif liftoff.fade > target then liftoff.fade = math.max(target, liftoff.fade - step) end
  -- the jump through the door eases away at walking pace: slow, quicker,
  -- slow again (smoothstep), so Thea and the camera glide through together
  local sh = liftoff.shift
  if sh then
    sh.t = math.min(1, sh.t + dt / data.walkThroughTime)
    local left = 1 - sh.t * sh.t * (3 - 2 * sh.t)
    liftoff.shiftX, liftoff.shiftY = sh.x * left, sh.y * left
    if sh.t >= 1 then liftoff.shift, liftoff.shiftX, liftoff.shiftY = nil, 0, 0 end
  end
  if liftoff.fade == 0 and not d then liftoff.door = nil end
  if liftoff.fade == 0 and not under then liftoff.roof = nil end
end

-- The paper haze round a building with its roof lifted off: clear in the
-- middle, fading to paper toward the edges, plain paper beyond. h = the
-- building's rectangle in world units { x, y, w, h }; lift = how high its
-- ground is drawn; fade = how far the roof is off (0 to 1); the camera's
-- corner and the view's size, to fill the rest. (The picture is made once.)
local hazeImage
local function hazePicture()
  if hazeImage then return hazeImage end
  local palette = require("data.palette")
  local size = 64
  local pic = love.image.newImageData(size, size)
  local r, g, b = palette.get("cream")
  for y = 0, size - 1 do
    for x = 0, size - 1 do
      local dx, dy = (x + 0.5) / size * 2 - 1, (y + 0.5) / size * 2 - 1
      local dist = math.sqrt(dx * dx + dy * dy)        -- 0 in the middle, 1 at the edge
      local a = math.min(1, math.max(0, (dist - 0.75) / 0.25))
      pic:setPixel(x, y, r, g, b, a * a * (3 - 2 * a))
    end
  end
  hazeImage = love.graphics.newImage(pic)
  hazeImage:setFilter("linear", "linear")
  return hazeImage
end
function liftoff.drawHaze(h, lift, fade, camX, camY, viewW, view)
  if fade <= 0 then return end
  local iso = require("src.iso")
  local palette = require("data.palette")
  local cx, cy = iso.point(h.x + h.w / 2, h.y + h.h / 2)
  -- (the building's diamond is (w + h) tiles x 16 wide; the haze reaches a ring beyond)
  local rx = ((h.w + h.h) / T * 8 + data.ring * 16) * 1.15
  local img = hazePicture()
  love.graphics.setColor(1, 1, 1, fade * data.paper)
  love.graphics.draw(img, cx - rx, cy - lift - rx * 0.6, 0, rx * 2 / img:getWidth(), rx * 1.2 / img:getHeight())
  -- beyond the haze picture's edges: plain paper
  local x1, y1, x2, y2 = cx - rx, cy - lift - rx * 0.6, cx + rx, cy - lift + rx * 0.6
  local vx1, vy1, vx2, vy2 = camX - 2, camY - 2, camX + viewW + 2, camY + view + 2
  love.graphics.setColor(palette.get("cream", fade * data.paper))
  love.graphics.rectangle("fill", vx1, vy1, vx2 - vx1, math.max(0, y1 - vy1))
  love.graphics.rectangle("fill", vx1, y2, vx2 - vx1, math.max(0, vy2 - y2))
  love.graphics.rectangle("fill", vx1, y1, math.max(0, x1 - vx1), y2 - y1)
  love.graphics.rectangle("fill", x2, y1, math.max(0, vx2 - x2), y2 - y1)
  love.graphics.setColor(1, 1, 1)
end

-- Is the in-place view on (inside, or the roof still fading back)?
function liftoff.active() return liftoff.door ~= nil end

-- Smooth start and stop for the fade
function liftoff.eased()
  local x = liftoff.fade
  return x * x * (3 - 2 * x)
end

liftoff.data = data
return liftoff
