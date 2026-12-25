-- src/livestock.lua: cows, sheep and the like on the neighbours' farms
-- (data/livestock.lua). They stand, amble a few steps and stand again. They
-- are put out afresh each time Thea walks in, so nothing is saved.
local map = require("src.map")
local iso = require("src.iso")
local sprites = require("src.sprites")
local palette = require("data.palette")
local data = require("data.livestock")

local livestock = { list = {}, region = nil }
local T = map.TILE
local AWAKE = 22 * T      -- only those this near Thea move or are drawn (just past the screen's edge)
local HELLO = 40          -- close enough to say hello, in world pixels
local STEP = 4            -- the most tiles it ambles in one go
local SIDE = 20           -- pixels it keeps from Thea: it stops rather than walk into her

-- Is this open ground an animal can stand on?
local function open(x, y)
  if map.isSolid(x, y) then return false end
  local c, r = map.tileOf(x, y)
  local ch = map.letter(c, r)
  return ch ~= "~" and ch ~= "Z"
end
-- and nothing in the way between two points
local function clear(x1, y1, x2, y2)
  local n = math.ceil(math.max(math.abs(x2 - x1), math.abs(y2 - y1)) / 8)
  for i = 0, n do
    local x, y = x1 + (x2 - x1) * i / math.max(1, n), y1 + (y2 - y1) * i / math.max(1, n)
    if not (open(x - 4, y - 4) and open(x + 4, y - 4) and open(x - 4, y + 4) and open(x + 4, y + 4)) then return false end
  end
  return true
end

local function enter(name)
  livestock.region, livestock.list = name, {}
  local region = map.regions[name or ""]
  if not (region and region.place) then return end
  for _, herd in ipairs(data.herds) do
    if herd.place == region.place then
      local f = herd.field
      local x0, y0 = (f[1] - 1) * T, (region.first + f[2] - 2) * T
      local x1, y1 = x0 + f[3] * T, y0 + f[4] * T
      for i = 1, herd.count do
        for _ = 1, 40 do                              -- (a spot with a tree on it: roll again)
          local x, y = x0 + math.random() * (x1 - x0), y0 + math.random() * (y1 - y0)
          if clear(x - 8, y, x + 8, y) then
            table.insert(livestock.list, { kind = data.kinds[herd.kind], x = x, y = y, box = { x0, y0, x1, y1 },
              right = i % 2 == 0, wait = math.random() * 6, beat = math.random() * 6, said = i % 3 })
            break
          end
        end
      end
    end
  end
end

-- regionName = where Thea is, or nil on the area map
function livestock.update(dt, regionName, player)
  if regionName ~= livestock.region then enter(regionName) end
  for _, a in ipairs(livestock.list) do
    local px, py = player.x - a.x, player.y - a.y
    a.near = math.abs(px) < AWAKE and math.abs(py) < AWAKE
    if a.near then
      if a.tx then
        local dx, dy = a.tx - a.x, a.ty - a.y
        local far, step = math.sqrt(dx * dx + dy * dy), a.kind.speed * dt
        local toward = dx * px + dy * py > 0 and px * px + py * py < SIDE * SIDE
        if far <= step or toward then a.tx, a.wait = nil, 3 + math.random() * 8
        else a.x, a.y = a.x + dx / far * step, a.y + dy / far * step end
      else
        a.wait = a.wait - dt
        if a.wait <= 0 then
          local x = a.x + (math.random() * 2 - 1) * STEP * T
          local y = a.y + (math.random() * 2 - 1) * STEP * T
          local b = a.box
          if x > b[1] and x < b[3] and y > b[2] and y < b[4] and clear(a.x, a.y, x, y) then
            a.tx, a.ty = x, y
            a.right = (x - a.x) - (y - a.y) > 0       -- (right on the screen)
          else a.wait = 0.5 end                       -- (try another way in a moment)
        end
      end
    end
  end
end

-- The one Thea could say hello to right now: beside her and not behind her
function livestock.inReach(player)
  local fx, fy = player.facingVector()
  local best, near
  for _, a in ipairs(livestock.list) do
    if a.near then
      local dx, dy = a.x - player.x, a.y - player.y
      local d = math.sqrt(dx * dx + dy * dy)
      if d < (near or HELLO) and dx * fx + dy * fy > -4 then best, near = a, d end
    end
  end
  return best
end

-- She says hello: it stands still for a bit, and she thinks something
function livestock.hello(a)
  a.tx, a.wait = nil, 6
  a.said = a.said % #a.kind.hello + 1
  return a.kind.hello[a.said]
end

-- Into the list of standing things (src/world_draw.lua)
function livestock.draw(add)
  for _, a in ipairs(livestock.list) do
    if a.near then
      add(a.x, a.y, function()
        local x, y = iso.point(a.x, a.y)
        y = y - iso.liftAt(a.x, a.y)
        love.graphics.setColor(palette.get("ink", 0.22))
        love.graphics.ellipse("fill", x, y - 1, a.kind.shadow, a.kind.shadow * 0.28)
        -- (one painting each: a little rise and fall with each step as it walks)
        local hop = a.tx and math.abs(math.sin((love.timer.getTime() + a.beat) * 5)) * 1.5 or 0
        love.graphics.setColor(1, 1, 1)
        sprites.drawPainted("base.livestock", a.kind.pose, 0, x, y - hop, a.right)
      end)
    end
  end
end

return livestock
