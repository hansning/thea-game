-- tests/hot_spring.lua: the hot spring on Lookout Ridge (src/hot_spring.lua) can
-- be reached from the road, rests Thea, and lets her out where she got in.
-- Run from the repo folder with:  luajit tests/hot_spring.lua
local moving, pressed = 0, nil
love = { graphics = {}, keyboard = { isDown = function() return false end },
  joystick = { getJoysticks = function() return {} end }, timer = { getDelta = function() return 0 end } }
package.path = "./?.lua;" .. package.path
local map = require("src.map")
local input = require("src.input")
input.getMove = function() return moving, 0 end
input.wasPressed = function(job) return job == pressed end
local player = require("src.player")
local spring = require("src.hot_spring")
local def = require("data.places").places["base.lookout_ridge"]
local stats = require("src.stats")
local bad = 0
local function check(ok, msg) if not ok then bad = bad + 1; print("FAIL " .. msg) end end

local first = map.regions.lookout_ridge.first
local col, row = def.spring[1], first + def.spring[2] - 1
local T = map.TILE
check(map.letter(col, row + 2) == "X" and map.letter(col, row + 3) ~= "X", "the pool's rim is solid and there's room to stand in front")
local t = spring.target(col, row + 2)
check(t and t.kind == "soak" and t.label == "Soak", "facing the rim offers a soak")
check(not spring.target(col, row + 4), "but not from further off")
check(spring.target(21, first + 17).kind == "look", "the bench can be looked at")

-- in, resting, and out again
player.x, player.y, player.facing = (col - 0.5) * T, (row + 2.6) * T, "up"
local x, y = player.x, player.y
player.energy = 10
spring.enter(col, row)
check(player.isBusy() and player.soaking.back, "she's in the water, looking away from us")
for _ = 1, 40 do spring.update(1, 1) end
check(player.energy == 50, "an hour's soak gives 40 energy (got " .. player.energy .. ")")
for _ = 1, 400 do spring.update(1, 1) end
check(player.energy == stats.energyMax(), "never more than she can have")
-- hold X: under to the nose, and slowly up again
local holding = true
input.isDown = function(job) return holding and job == "sink" end
for _ = 1, 20 do spring.update(0.1, 0) end
check(player.soaking and player.soaking.down == 1, "holding X sinks her and doesn't get her out")
holding = false
for _ = 1, 10 do spring.update(0.1, 0) end
check(player.soaking.down > 0.4 and player.soaking.down < 1, "she comes up slowly")
for _ = 1, 30 do spring.update(0.1, 0) end
check(player.soaking.down == 0, "and all the way")
pressed = "use"
spring.update(0.1, 0.1)
check(player.soaking, "the press that gets her out doesn't reach the farm")
pressed = nil
spring.update(0.1, 0.1)
check(not player.isBusy() and player.x == x and player.y == y, "and she stands where she got in")
print(bad == 0 and "PASS the hot spring" or bad .. " failed")
os.exit(bad == 0 and 0 or 1)
