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
  if r.liftoff and data.buildings[name] == nil then data.buildings[name] = true end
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
  if not d.stairs and data.buildings[d.region] == true then frontDoor[d.region] = d end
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
function liftoff.raise(region) return liftoff.level(region) * data.storey end

-- A point inside the rooms, in the farm frame (points outside stay put)
function liftoff.toFarm(x, y, region)
  if not (region and data.buildings[region] and liftoff.doorFor(region)) then return x, y end
  local ox, oy = liftoff.offset(region)
  return x + ox, y + oy
end

-- Thea has just walked through a lift-off door (or up or down the stairs):
-- fromX, fromY and toX, toY are where she was and is now, in the farm frame.
-- The camera keeps the difference and lets it ease away, so the view doesn't jump.
function liftoff.walkedThrough(fromX, fromY, toX, toY)
  liftoff.shiftX, liftoff.shiftY = fromX - toX, fromY - toY
end

-- Each frame: fade the roof toward on (outside) or off (inside the building).
-- region = the region Thea is in now.
function liftoff.update(dt, region)
  local d = liftoff.doorFor(region)
  if d then liftoff.door, liftoff.floor = d, region else liftoff.floor = nil end
  local target = d and 1 or 0
  local step = dt / data.fadeTime
  if liftoff.fade < target then liftoff.fade = math.min(target, liftoff.fade + step)
  elseif liftoff.fade > target then liftoff.fade = math.max(target, liftoff.fade - step) end
  local keep = math.max(0, 1 - step * 1.5)
  liftoff.shiftX, liftoff.shiftY = liftoff.shiftX * keep, liftoff.shiftY * keep
  if math.abs(liftoff.shiftX) + math.abs(liftoff.shiftY) < 0.2 then liftoff.shiftX, liftoff.shiftY = 0, 0 end
  if liftoff.fade == 0 and not d then liftoff.door = nil end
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
