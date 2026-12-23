-- src/shy_animals.lua: small wild animals to find and watch (data/shy_animals.lua).
-- They come back to the same spots each time Thea walks in, so nothing is saved.
local map = require("src.map")
local iso = require("src.iso")
local sprites = require("src.sprites")
local palette = require("data.palette")
local quests = require("src.quests")
local data = require("data.shy_animals")

local shy = { list = {}, region = nil }
local T = map.TILE
local WATCH = 88          -- close enough to watch, in world pixels (about 3.5 tiles)
local CROWD = 30          -- too close, even at a walk
local RUN = 110           -- running this near scares them too
local FLUTTER = 5         -- seconds a bat flies about before it settles again

local function spotAt(region, spot) return (spot[1] - 0.5) * T, (region.first + spot[2] - 1.5) * T end

local function enter(name)
  shy.region, shy.list = name, {}
  local region = map.regions[name or ""]
  if not (region and region.place) then return end
  for _, def in ipairs(data) do
    if def.place == region.place then
      for i = 1, def.each and #def.spots or 1 do
        local x, y = spotAt(region, def.spots[i])
        shy.list[#shy.list + 1] = { def = def, place = def.place, key = def.each and def.id .. i or def.id,
          x = x, y = y, spot = i, region = region, right = i % 2 == 0, seen = 0 }
      end
    end
  end
  quests.arrive(region.place)
end

function shy.isOut(a, hour)
  local h = a.def.hours
  return not h or (hour >= h[1] and hour < h[2]) or hour + 24 < h[2]
end

-- regionName = where Thea is, or nil on the area map
function shy.update(dt, regionName, player, hour)
  if regionName ~= shy.region then enter(regionName) end
  for _, a in ipairs(shy.list) do
    a.out = shy.isOut(a, hour)
    local d = math.sqrt((a.x - player.x) ^ 2 + (a.y - player.y) ^ 2)
    a.still = math.max(0, (a.still or 0) - dt)           -- (just watched: it's settled for a bit)
    if a.go then
      if a.def.flies then
        a.go = a.go - dt
        if a.go <= 0 then a.go = nil end
      else
        local dx, dy = a.tx - a.x, a.ty - a.y
        local far, step = math.sqrt(dx * dx + dy * dy), a.def.speed * dt
        a.right = dx - dy > 0                             -- (right on the screen)
        if far <= step then a.x, a.y, a.go = a.tx, a.ty, nil
        else a.x, a.y = a.x + dx / far * step, a.y + dy / far * step end
      end
    elseif a.out and ((player.running and d < RUN) or (d < CROWD and not a.def.flies and a.still <= 0)) then
      a.go = FLUTTER
      if not a.def.flies then
        a.spot = a.spot % #a.def.spots + 1
        a.tx, a.ty = spotAt(a.region, a.def.spots[a.spot])
      end
    end
  end
end

-- The animal Thea could watch right now: near enough, settled, and not behind her
function shy.inReach(player)
  local fx, fy = player.facingVector()
  local best, near
  for _, a in ipairs(shy.list) do
    local dx, dy = a.x - player.x, a.y - player.y
    local d = math.sqrt(dx * dx + dy * dy)
    if a.out and not a.go and d < (near or WATCH) and dx * fx + dy * fy > -8 then best, near = a, d end
  end
  return best
end

-- She watches it: returns what she thinks
function shy.watch(a)
  a.still = 6
  a.seen = a.seen % #a.def.watch + 1
  return a.def.watch[a.seen]
end

-- Into the list of standing things (src/world_draw.lua)
function shy.draw(add)
  for _, a in ipairs(shy.list) do
    if a.out then
      add(a.x, a.y, function()
        local x, y = iso.point(a.x, a.y)
        y = y - iso.liftAt(a.x, a.y)
        local t = love.timer.getTime()
        local pose, hop, right = a.def.pose, 0, a.right
        if a.go then
          pose = pose .. "_go"
          if a.def.flies then                             -- round and round, and home again
            local k = math.sin(a.go / FLUTTER * math.pi)
            right = math.cos(t * 2.4) > 0
            x, y = x + math.sin(t * 2.4) * 34 * k, y - math.sin(t * 5) * 7 * k - 8 * k
          else hop = math.abs(math.sin(t * 11)) * 2.5 end
        end
        if not a.def.up then
          love.graphics.setColor(palette.get("ink", 0.22))
          love.graphics.ellipse("fill", x, y, 9, 2.5)
        end
        love.graphics.setColor(1, 1, 1)
        sprites.drawPainted("base.shy_animals", pose, 0, x, y - (a.def.up or 0) - hop, not right)
      end)
    end
  end
end

return shy
