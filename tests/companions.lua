-- Run from the game root with Lua 5.1.
local function noop() end
love={math={random=math.random}, graphics=setmetatable({}, {__index=function() return noop end}),
  timer={getTime=function() return 0 end}}
-- (the parchment frames ask for a picture: a stand-in will do)
love.graphics.newImage=function() return {setFilter=noop,getDimensions=function() return 256,192 end} end
love.graphics.newSpriteBatch=function() return {add=noop} end
local pets=require("src.critters")
local bond=require("src.bond")
local map=require("src.map")
local pause=require("src.pause")
require("src.hud").smallFont={getHeight=function() return 26 end}
local input=require("src.input")
local player=require("src.player")
pets.loadData(nil,1)
local cat=pets.get("base.barn_cat")
local rabbit=pets.get("base.cottontail")
assert(bond.hearts(cat)==2 and not pets.ring(rabbit))
local state={menu="pause",menuIndex=1}
local function key(k)
  input.keypressed(k)
  pause.update(state,input,{},0.05)
  input.endFrame()
  if state.menu then pause.draw(state,{}) end
end
for i=1,4 do key("down") end; key("z")
assert(state.bellIndex==1)
key("down"); key("z")
assert(state.bellIndex==2 and pets.bell==nil)
key("up"); key("z")
assert(not state.menu and pets.bell==cat.id)
player.x, player.y = map.entryOf("north_woods")
pets.place="outside"
for i=1,60 do
  player.update(0.05,1,0)
  pets.update(0.05,12,player,true)
end
assert(pets.follower()==cat and player.distanceTo(cat.x,cat.y)<70)
assert(bond.pet(cat,1) and not bond.pet(cat,1))
for i=0,100 do bond.walk(cat,i*10,0,"place",1) end
assert(bond.points(cat)==50)
pets.loadData(pets.saveData(),1)
cat=pets.get("base.barn_cat")
rabbit=pets.get("base.cottontail")
assert(pets.bell==cat.id and bond.points(cat)==50 and not bond.pet(cat,1))
assert(bond.pet(cat,2))
for i=1,3 do pets.feed(rabbit) end
assert(bond.hearts(rabbit)==2 and pets.ring(rabbit))
pets.update(0.05,12,player,true)
assert(pets.follower()==rabbit and cat.state~="follow")
pets.practise(rabbit,2); pets.practise(rabbit,2)
assert(bond.points(rabbit)==45)
assert(pets.ring(rabbit))
pets.loadData(pets.saveData(),2)
assert(pets.bell==false)
pets.update(0.05,12,player,true)
assert(not pets.follower())
pets.loadData({["base.red_fox"]={tame=true,skill=2}},3)
local fox=pets.get("base.red_fox")
assert(bond.hearts(fox)==2 and fox.skill==2)
bond.earn(fox,99)
assert(bond.hearts(fox)==5 and bond.points(fox)==100)
print("Passed bell, follow, switching, recall, daily bond, legacy saves and cap")
