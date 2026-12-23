-- src/insects.lua: bees, butterflies and fireflies flying around the farm.
-- They are just for looking at (for now), but they follow their real cycles:
-- which season, which hours, and what weather (see data/insects.lua).

local kinds = require("data.insects")
local day = require("src.day")
local calendar = require("data.calendar")
local weather = require("src.weather")
local map = require("src.map")
local sprites = require("src.sprites")
local palette = require("data.palette")

local iso = require("src.iso")
local insects = { list = {} }
insects.extraBees = 0   -- more bees visit once there's a bee hotel
insects.hive = nil      -- where the beehive is, in pixels, once its bees have moved in (main.lua)

-- Is this kind of insect out right now?
function insects.isOut(def)
  local season = day.season()
  local when = def.seasons[season.key]
  if not when then return false end
  if type(when) == "table" then
    local d = day.dayOfSeason()
    if d < calendar.partStart(when[1]) or d > calendar.partEnd(when[2]) then return false end
  end
  if def.restsIn and def.restsIn[weather.today.id] then return false end
  local from = def.from == "sunset" and season.sunset + def.fromOffset or def.from
  local to = def.to == "sunset" and season.sunset + def.toOffset or def.to
  return day.hour >= from and day.hour < to
end

-- Names of everything out this season (for the calendar)
function insects.thisSeason()
  local names = {}
  for _, def in pairs(kinds) do
    if def.seasons[day.season().key] and (not def.hive or insects.hive) then table.insert(names, def) end
  end
  table.sort(names, function(a, b) return a.name < b.name end)
  return names
end

local function spawn(id, def, near)
  local x = near and near.x or math.random(24, map.farmWidth - 24)
  local y = near and near.y or math.random(48, map.farmHeight - 24)
  return { id = id, def = def, x = x, y = y, tx = x, ty = y, t = math.random() * 5 }
end

-- Pick a new spot to fly to: bees go from flower to flower (crops and the
-- yard); butterflies wander widely; fireflies drift a little.
local function newTarget(bug, home)
  local range = bug.def.flight == "drift" and 30 or (bug.def.flight == "bee" and 70 or 120)
  local cx, cy = bug.x, bug.y
  if bug.def.flight == "bee" and home then cx, cy = home.x, home.y end
  bug.tx = math.max(12, math.min(map.farmWidth - 12, cx + (math.random() - 0.5) * range * 2))
  bug.ty = math.max(30, math.min(map.farmHeight - 12, cy + (math.random() - 0.5) * range * 2))
end

-- home = where bees gather (the bee hotel, or the yard)
-- near = where Thea is: butterflies and fireflies turn up around her
function insects.update(dt, home, near)
  -- add or remove insects so the right ones are out
  for id, def in pairs(kinds) do
    local want = insects.isOut(def) and def.count or 0
    if id == "base.bumblebee" and want > 0 then want = want + insects.extraBees end
    if def.hive and not insects.hive then want = 0 end   -- honeybees need the hive
    local have = 0
    for _, b in ipairs(insects.list) do if b.id == id then have = have + 1 end end
    if have < want then
      local spot = def.hive and insects.hive or (def.flight == "bee" and home or near)
      if spot then   -- somewhere around that spot, not right on it
        spot = { x = spot.x + math.random(-150, 150), y = spot.y + math.random(-150, 150) }
        spot.x = math.max(12, math.min(map.farmWidth - 12, spot.x))
        spot.y = math.max(30, math.min(map.farmHeight - 12, spot.y))
      end
      table.insert(insects.list, spawn(id, def, spot))
    end
    if have > want then
      for i = #insects.list, 1, -1 do
        if insects.list[i].id == id then table.remove(insects.list, i); break end
      end
    end
  end
  for _, bug in ipairs(insects.list) do
    bug.t = bug.t + dt
    local dx, dy = bug.tx - bug.x, bug.ty - bug.y
    local dist = math.sqrt(dx * dx + dy * dy)
    local speed = bug.def.flight == "drift" and 8 or (bug.def.flight == "bee" and 30 or 22)
    if dist < 2 then newTarget(bug, bug.def.hive and insects.hive or home)
    else
      bug.x = bug.x + dx / dist * speed * dt
      bug.y = bug.y + dy / dist * speed * dt
    end
  end
end

function insects.draw()
  love.graphics.setColor(1, 1, 1)
  for _, bug in ipairs(insects.list) do
    local f = bug.def.frames
    local frame
    if bug.def.flight == "drift" then
      frame = (bug.t % 2.2 < 0.8) and f[1] or f[2]          -- slow blink
    else
      frame = (bug.t % 0.2 < 0.1) and f[1] or f[2]          -- quick wing flaps
    end
    local bob = bug.def.flight == "flutter" and math.floor(math.sin(bug.t * 6) * 2) or 0
    local sx, sy = iso.point(bug.x, bug.y)       -- where it is in the isometric view
    local sheet = sprites.painted["base.insects"]
    if sheet then
      -- painted (wings up, wings down), at half size like every painting
      local lit = bug.def.flight == "drift" and bug.t % 2.2 < 0.8
      if lit then
        love.graphics.setColor(palette.get("wheat_light", 0.35))
        love.graphics.circle("fill", sx, sy - 16 + bob, 7)
        love.graphics.setColor(palette.get("wheat_light", 0.7))
        love.graphics.circle("fill", sx, sy - 16 + bob, 3.5)
        love.graphics.setColor(1, 1, 1)
      end
      local goingRight = bug.tx - bug.x > bug.ty - bug.y
      local wings = bug.t % 0.2 < 0.1 and 1 or 2
      love.graphics.draw(sheet.image, sheet.quads[bug.def.row][wings], sx, sy - 16 + bob, 0,
        goingRight and -0.5 or 0.5, 0.5, 12, 12)
    else love.graphics.draw(sprites.insectsImage, sprites.insects[frame],
      math.floor(sx - 4), math.floor(sy - 20 + bob)) end
  end
end

return insects
