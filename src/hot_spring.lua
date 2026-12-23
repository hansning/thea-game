-- src/hot_spring.lua: the natural hot spring on Lookout Ridge (data/places.lua
-- "spring"): the pool, its steam, and Thea or Leo soaking in it. They leave their
-- clothes and towel on the bench, and only head and shoulders show above the
-- cloudy water (assets/sprites/painted/soaking.png).
local map = require("src.map")
local iso = require("src.iso")
local sprites = require("src.sprites")
local palette = require("data.palette")
local places = require("data.places")
local day = require("src.day")
local input = require("src.input")
local player = require("src.player")
local stats = require("src.stats")

local spring = {}
local T = map.TILE
local REACH = 2            -- the pool covers its middle tile and this many each way (its X rocks)

-- The pool of the place a row is in: its column and row on the big grid, or nil
local function poolAt(row)
  local r = map.regions[map.regionOfRow(row) or ""]
  local p = r and r.place and places.places[r.place]
  if p and p.spring then return p.spring[1], r.first + p.spring[2] - 1, p.spring end
end

-- Is this X tile part of the pool (so no rock is drawn on it)?
function spring.covers(col, row)
  local c, r = poolAt(row)
  return c and math.abs(col - c) <= REACH and math.abs(row - r) <= REACH or false
end

-- Is this tile close by the pool (its bench is)?
function spring.near(col, row)
  local c, r = poolAt(row)
  return c and math.abs(col - c) + math.abs(row - r) <= 8 or false
end

-- What Thea can do at this tile (src/find_target.lua): soak, or look at the bench
function spring.target(col, row)
  local c, r, def = poolAt(row)
  if not c then return nil end
  if map.letter(col, row) == "X" and spring.covers(col, row) then
    return { kind = "soak", col = c, row = r, label = player.soaking and "Get out" or "Soak" }
  end
  if map.letter(col, row) == "-" and spring.near(col, row) then
    return { kind = "look", col = col, row = row, label = "Look", letter = "-", text = def.bench }
  end
end

-- Into the water: she sits in the middle of the pool until she moves or presses
-- a button. player.soaking remembers where she stood.
function spring.enter(col, row)
  player.soaking = { x = player.x, y = player.y, t = 0, back = player.facing == "up" or player.facing == "left" }
  player.x, player.y = (col - 0.5) * T, (row - 0.5) * T
end

function spring.leave()
  local s = player.soaking
  if not s then return end
  player.x, player.y, player.soaking = s.x, s.y, nil
end

-- dt = real seconds; gameDt = world seconds (the water rests her by the world's clock)
function spring.update(dt, gameDt)
  local s = player.soaking
  if not s then return end
  if s.leaving then spring.leave(); return end      -- (a frame later, so the same press doesn't put her back in)
  s.t = s.t + dt
  local _, _, def = poolAt(select(2, player.feetTile()))
  player.energy = math.min(math.max(player.energy, stats.energyMax()), player.energy + (def and def.rest or 1) * gameDt)
  local dx, dy = input.getMove()
  if s.t > 0.5 and (dx ~= 0 or dy ~= 0 or input.wasPressed("use") or input.wasPressed("back")) then s.leaving = true end
end

-- The pool with its bucket and steam (called for every X tile; drawn once)
function spring.draw(here, col, row, add)
  local c, r = poolAt(row)
  if col ~= c or row ~= r or not sprites.hasPainted("base.hot_spring") then return end
  local wx, wy = (c - 0.5) * T, (r - 0.5) * T
  local sx, sy = iso.point(wx, wy)
  sy = sy - iso.liftAt(wx, wy)
  add(wx, wy, function()
    love.graphics.setColor(1, 1, 1)
    sprites.drawPainted("base.hot_spring", day.season().key == "winter" and "winter" or "pool", 0, sx, sy)
  end)
end

-- Steam: a few soft puffs that rise and fade. Drawn over the world each frame.
function spring.drawSteam(here, camX, camY, viewW, view)
  local c, r = poolAt(here.first)
  if not c then return end
  local x, y = iso.point((c - 0.5) * T, (r - 0.5) * T)
  y = y - iso.liftAt((c - 0.5) * T, (r - 0.5) * T)
  if x < camX - 90 or x > camX + viewW + 90 or y < camY - 40 or y > camY + view + 90 then return end
  local t = love.timer.getTime()
  for i = 1, 6 do
    local k = (t * 0.11 + i / 6) % 1                     -- 0 = just off the water, 1 = gone
    love.graphics.setColor(palette.get("cream", 0.6 * math.sin(k * math.pi)))
    sprites.drawPainted("base.cave_light", "glow", 0, x + math.sin(i * 2.4) * 26 + math.sin(t * 0.5 + i) * 4,
      y - 6 + math.cos(i * 1.7) * 8 - k * 38, false, 0.7 + k * 0.8)
  end
  love.graphics.setColor(1, 1, 1)
end

-- Whoever is soaking, instead of the usual picture (src/player.lua draw)
function spring.drawSoaker(x, y)
  local s = player.soaking
  local who = player.hero == "theo" and "leo" or "thea"
  love.graphics.setColor(1, 1, 1)
  local bob = math.sin(love.timer.getTime() * 1.4) * 0.6
  sprites.drawPainted("base.soaking", who .. (s.back and "_back" or "_front"), 0, x, y + bob)
end

return spring
