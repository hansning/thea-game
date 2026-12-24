-- tests/sit.lua: sitting on chairs and pews (src/sit.lua).
-- Run from the repo folder with:  luajit tests/sit.lua
love = { graphics = {}, keyboard = { isDown = function() return false end },
  joystick = { getJoysticks = function() return {} end }, timer = { getDelta = function() return 0 end } }
package.path = "./?.lua;" .. package.path
local map = require("src.map")
local input = require("src.input")
local moving, pressed = 0, nil
input.getMove = function() return moving, 0 end
input.wasPressed = function(job) return job == pressed end
local player = require("src.player")
local sit = require("src.sit")
local bad = 0
local function check(ok, msg) if not ok then bad = bad + 1; print("FAIL " .. msg) end end

-- which rooms have seats
local seats = {}
for row = 1, map.rows do
  for col = 1, map.cols do
    if map.letter(col, row) == "C" then
      local t = sit.target(col, row)
      local region = map.regionOfRow(row)
      if t then seats[region] = t.seat end
    end
  end
end
for _, room in ipairs({ "in_cafe", "in_inn", "in_church", "house", "in_community_hall" }) do
  check(seats[room], "somewhere to sit in " .. room)
end
check(seats.in_church and seats.in_church.back and seats.in_church.over, "a pew is seen from behind, and covers the legs")

-- the café's street chairs
local chair
for _, t in ipairs(map.townThings) do if t.kind.pose == "chair" then chair = chair or t end end
check(chair, "the café has chairs outside")
local fx, fy = player.facingVector()
player.x, player.y = chair.x - fx * 14, chair.y - fy * 14
local out = sit.target(map.tileOf(chair.x, chair.y))
check(out and out.seat.wx == chair.x, "a street chair can be sat on")

-- down, and up again
local function down() moving, pressed = 0, nil; sit.start(seats.in_cafe); player.sitting.leaving = nil end
down()
check(player.isBusy(), "she stays put while sitting")
pressed = "use"; sit.update(0.1)
check(player.sitting and not player.sitting.leaving, "the press that sat her down doesn't get her up")
pressed = nil; sit.update(1); sit.update(1)
check(player.sitting, "she stays sitting")
check(sit.target(1, 1).label == "Get up", "the hint says get up")
moving = 1; sit.update(0.1); sit.update(0.1)
check(not player.sitting, "a step gets her up")
down(); pressed = "use"; sit.update(0.4); sit.update(0.1)
check(not player.sitting, "a button gets her up")

-- the bend: from behind the legs are left out
check(#sit.rows(false) == 4 and #sit.rows(true) == 2, "legs only from the front")
if bad > 0 then os.exit(1) end
print("sit: all good")
