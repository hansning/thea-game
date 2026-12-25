-- tests/rest.lua: resting in Dad's armchair (src/rest.lua) makes the hours go by
-- quickly, and gets Thea up again when something needs her.
-- Run from the repo folder with:  luajit tests/rest.lua
love = { graphics = {}, keyboard = { isDown = function() return false end },
  joystick = { getJoysticks = function() return {} end }, timer = { getDelta = function() return 0 end } }
package.path = "./?.lua;" .. package.path
local map = require("src.map")
local input = require("src.input")
local moving, pressed = 0, nil
input.getMove = function() return moving, 0 end
input.wasPressed = function(job) return job == pressed end
local day = require("src.day")
local farm = require("src.farm")
local farming = require("data.farming")
local player = require("src.player")
local raccoon = require("src.raccoon")
local villagers = require("src.villagers")
local rest = require("src.rest")
local bad = 0
local function check(ok, msg) if not ok then bad = bad + 1; print("FAIL " .. msg) end end

-- her own armchair, and nobody else's
local own, others = 0, 0
for row = 1, map.rows do
  for col = 1, map.cols do
    if map.letter(col, row) == "o" then
      if rest.target(col, row) then own = own + 1 else others = others + 1 end
    end
  end
end
check(own == 1, "one armchair to rest in at home (got " .. own .. ")")
print("other armchairs, only looked at", others)

farm.setup()
local beds = {}
for _, plot in ipairs(farm.plots) do
  if #beds < 8 and plot.soil ~= "water" then beds[#beds + 1] = plot end
end
local function plant(raccoonComes)
  for i, plot in ipairs(beds) do
    plot.soil, plot.crop, plot.growth, plot.wet = "bed", "base.carrot", 0, farming.wetTime
    plot.mulched = i <= 2                  -- two of the eight stay wet far longer
  end
  raccoon.state, raccoon.visitedTonight = "away", not raccoonComes
end
-- One rest, frame by frame as main.lua does it. Returns what she said, and the real seconds
local function doze(hour, limit)
  day.hour, pressed, moving = hour, nil, 0
  rest.start(1, 1)
  local t, dt = 0, 1 / 30
  while player.resting and t < (limit or 60) do
    local said = rest.update(dt)
    if said then return said, t end
    local gameDt = dt * rest.speed(1)
    if day.update(gameDt) then rest.stop(); return "bed", t end
    farm.update(gameDt, 1, 1)
    raccoon.update(dt, day.hour)
    t = t + dt
  end
  return nil, t
end

plant(false)
local said, secs = doze(7)
check(said and said:find("thirsty"), "she gets up when the beds dry out")
check(day.hour > 14 and day.hour < 16, "about eight hours after watering (got " .. day.hour .. ")")
check(secs < 20, "in under 20 real seconds (got " .. secs .. ")")
check(beds[8].growth > 0, "and the crops grew meanwhile")
check(rest.speed(1.5) == 1.5, "then the clock goes back to the player's own speed")
for _, v in ipairs(villagers.list) do
  check(v.spot == villagers.spotAt(v.def, day.hour) and (v.spot == "home") == not v.present,
    v.id .. " is where the routine says")
end

for _, plot in ipairs(beds) do plot.wet = 0 end
said = doze(10)
check(said and said:find("Evening") and day.hour < farming.restUntil + 0.1, "with nothing watered she rests until evening")
check(doze(21) == "bed", "sitting down late goes on until bedtime")

plant(true)
raccoon.visitHour = 20.5
said = doze(20.2)
check(said and said:find("rustling"), "the raccoon coming gets her up")
check(raccoon.isActive() and #farm.cropPlots() == 8, "before it has eaten anything")

-- a button gets her up, a frame later
plant(false)
day.hour = 9
rest.start(1, 1)
check(player.isBusy() and rest.target(1, 1) == nil, "she's busy while she sits")
for _ = 1, 20 do rest.update(1 / 30) end
pressed = "use"
rest.update(1 / 30)
check(player.resting, "the press that gets her up doesn't sit her down again")
pressed = nil
rest.update(1 / 30)
check(not player.resting and not player.isBusy(), "and then she's up")
print(bad == 0 and "PASS resting" or bad .. " failed")
os.exit(bad == 0 and 0 or 1)
