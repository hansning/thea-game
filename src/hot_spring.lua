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
-- Sinking: the picture's row where the water starts, how many of its rows go under
-- (so the water comes up to the nose), and the seconds down, back up, and for one tap
local SINK = { water = 54, rows = 15, time = 1.1, rise = 2.8, tap = 1.6 }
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
    return { kind = "soak", col = c, row = r, label = player.soaking and "Get out" or "Soak",
             note = player.soaking and "Mmm. (hold X to sink down)" or nil }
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
  -- hold X (the "sink" job): down to her nose, then slowly up again when it's let go.
  -- (a tap on a phone's Bag button, which is X, counts as holding it for a moment)
  if s.t > 0.3 and (input.wasPressed("sink") or input.wasPressed("menu")) then s.hold = SINK.tap end
  s.hold = math.max(0, (s.hold or 0) - dt)
  local under = s.t > 0.3 and (input.isDown("sink") or s.hold > 0)
  s.down = math.max(0, math.min(1, (s.down or 0) + (under and dt / SINK.time or -dt / SINK.rise)))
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

-- Whoever is soaking, instead of the usual picture (src/player.lua draw).
-- The picture's water stays put; everything above it slides down behind it.
local body, water
function spring.drawSoaker(x, y)
  local s = player.soaking
  local sheet = sprites.painted["base.soaking"]
  if not sheet then return end
  local def = sheet.def
  local pose = def.poses[(player.hero == "theo" and "leo" or "thea") .. (s.back and "_back" or "_front")]
  local fw, fh = def.frame[1], def.frame[2]
  local fx, fy = (pose.frames[1] - 1) * fw, (pose.row - 1) * fh
  if not body then
    body = love.graphics.newQuad(0, 0, 1, 1, sheet.image:getDimensions())
    water = love.graphics.newQuad(0, 0, 1, 1, sheet.image:getDimensions())
  end
  local t = love.timer.getTime()
  local k = s.down or 0
  local gone = SINK.rows * k * k * (3 - 2 * k)               -- (starts and stops gently)
  body:setViewport(fx, fy, fw, SINK.water - gone)
  water:setViewport(fx, fy + SINK.water, fw, fh - SINK.water)
  local bob = math.sin(t * 1.4) * 0.6
  local left, top, size = x - def.anchor[1] / 2, y - def.anchor[2] / 2 + bob, 0.5      -- (painted art is 2x)
  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(sheet.image, body, left, top + gone * size, 0, size, size)
  love.graphics.draw(sheet.image, water, left, top + SINK.water * size, 0, size, size)
  if k > 0 then                                             -- a ring spreads where she went under
    local ring = t * 0.5 % 1
    love.graphics.setColor(palette.get("cream", 0.5 * k * (1 - ring)))
    love.graphics.setLineWidth(1)
    love.graphics.ellipse("line", x, y + bob + 1, 13 + ring * 12, 4 + ring * 4)
    love.graphics.setColor(1, 1, 1)
  end
end

return spring
