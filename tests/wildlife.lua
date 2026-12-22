-- Run from the project root with Lua 5.1 or LuaJIT.
love = { graphics = {}, keyboard = {isDown=function() return false end},
  joystick = {getJoysticks=function() return {} end} }
local input = require("src.input")
local map = require("src.map")
local wild = require("src.wildlife")
local player = require("src.player")
local function tick(name, frames)
  for i=1,frames do
    wild.update(0.05, name, player)
    for _, a in ipairs(wild.list) do
      assert(not map.isSolid(a.x,a.y) and map.tileAt(a.x,a.y) ~= "~")
      assert((a.x-a.home.x)^2+(a.y-a.home.y)^2 <= (a.spec.range*map.TILE)^2)
    end
  end
end
local function visit(name, count)
  wild.update(0,nil,player)
  player.x, player.y = map.entryOf(name)
  tick(name,1)
  assert(#wild.list == count)
  for _,a in ipairs(wild.list) do assert(#a.node.links > 0) end
end

-- Walk the actual entry paths. Thea never has to press an encounter button.
for _, place in ipairs({ "north_woods", "marsh" }) do
  visit(place, place == "marsh" and 2 or 4)
  local seen = {}
  for step=1,100 do
    if step <= 25 then input.press("right") end
    player.update(0.05,input.getMove())
    input.endFrame()
    tick(place,1)
    for _,a in ipairs(wild.list) do seen[a.state] = true end
  end
  assert(seen.alert and seen[place == "marsh" and "chase" or "flee"], place)
end

for i=1,2 do
  visit("north_woods",4)
  local a = wild.list[i]
  player.x, player.y = a.x-48,a.y
  tick("north_woods",3)
  assert(a.state == "alert")
  tick("north_woods",16)
  assert(a.state == "flee" and (a.x-player.x)^2+(a.y-player.y)^2 > 48^2)
  tick("north_woods",300)
end
visit("north_woods",4)
local rabbit = wild.list[1]
player.x, player.y = rabbit.x, rabbit.y+170
tick("north_woods",18)
assert(rabbit.state == "wander")
tick("north_woods",40)
assert(rabbit.state == "forage")
assert(wild.list[4].timer == 0.8, "distant visitor must sleep")

visit("marsh",2)
local goose = wild.list[1]
player.x, player.y = goose.x-72,goose.y
tick("marsh",10)
assert(goose.state == "alert" and not goose.moving)
player.x = goose.x-110
tick("marsh",4)
assert(goose.state ~= "chase" and goose.state ~= "alert")
player.x = goose.x-72
tick("marsh",36)
assert(goose.state == "chase" and goose.x < goose.home.x)
player.x,player.y = map.entryOf("marsh")
tick("marsh",5)
assert(goose.state == "return")
tick("marsh",40)
assert(goose.x == goose.home.x and goose.y == goose.home.y)
tick("farm",1)
assert(#wild.list == 0)
print("Wildlife passed: spawn, forage, flee, warning, pursuit, return, unloading")
