love = {graphics={},math={random=math.random}}
local testing = require("data.testing")
testing.on = false
local stats = require("src.stats")
local farm = require("src.farm")
local map = require("src.map")
local pets = require("src.critters")
local raccoon = require("src.raccoon")
local route = require("src.animal_route")
local bag = require("src.bag")
stats.newGame("base.engineer")
farm.setup()
pets.loadData(nil,1)
local T = map.TILE
local function centre(i) return (i-.5)*T end
local function check(a)
  local c,r = map.tileOf(a.x,a.y)
  if r<1 then
    assert(c>=map.farmExit.c1 and c<=map.farmExit.c2 and a.y>=map.doorY)
  else
    assert(not map.isSolid(a.x,a.y) and map.heightAt(c,r)>=0, "blocked at "..c..","..r)
  end
end

-- Walk every open starting field tile from the gate, including the fenced bed.
local tested=0
for _,p in ipairs(farm.plots) do
  if p.field and not p.blocked and not farm.standingOn(p) then
    p.crop="base.carrot"
    raccoon.x,raccoon.y=map.doorX,map.doorY
    raccoon.state,raccoon.targetPlot,raccoon.scaredBy="sneaking",p,nil
    for i=1,2400 do
      raccoon.update(1/30,22)
      check(raccoon)
      if raccoon.state=="eating" then break end
    end
    assert(raccoon.state=="eating")
    p.crop=nil
    tested=tested+1
  end
end
assert(tested>60)
print("Crop routes",tested)

-- A house, both ponds and the far meadow. Check every step, including
-- the last one, and reject any jump across the obstacle.
local function walk(c,r,tc,tr)
  local a={x=centre(c),y=centre(r)}
  check(a)
  for i=1,4000 do
    local x,y=a.x,a.y
    local arrived=route.step(a,centre(tc),centre(tr),60,1/20)
    check(a)
    assert((a.x-x)^2+(a.y-y)^2<=9.001)
    if arrived then return end
  end
  error("stuck on way to "..tc..","..tr)
end
walk(22,13,22,20)
walk(37,29,44,29)
walk(45,65,60,65)
walk(100,76,39,2)

local bird="base.birdhouse"
local post=farm.plotAt(46,15)
bag.add(bird)
assert(farm.apply{type="setDecor",plot=post.id,item=bird})
walk(45,15,47,15)
local rabbit=pets.get("base.cottontail")
rabbit.state,rabbit.resident,rabbit.timer="wander",true,0
rabbit.x,rabbit.y=post.x-12.1,post.y
rabbit.tx,rabbit.ty=post.x-11.9,post.y
pets.update(.05,12,nil,false)
check(rabbit)
assert(not rabbit.tx)

local cat=pets.get("base.barn_cat")
pets.bell=cat.id
cat.x,cat.y,cat.state=post.x-24,post.y,"follow"
local hero={x=post.x+24,y=post.y,facingVector=function() return 0,1 end}
for i=1,120 do
  local x,y=cat.x,cat.y
  pets.update(.05,12,hero,true)
  check(cat)
  assert((cat.x-x)^2+(cat.y-y)^2<=(cat.def.runSpeed*.05)^2+.001)
end
assert(cat.x>post.x+12)
-- Hens turn back at the same post and stay on dry ground near the pond.
local hens=require("src.hens")
hens.flock={{breed="base.chantecler"}}
for _,spot in ipairs({{45,15},{37,29}}) do
  hens.coop={col=spot[1],row=spot[2]}
  hens.walk={}
  for i=1,900 do
    hens.update(1/30,false)
    check(hens.walk[1])
  end
end
assert(farm.apply{type="liftDecor",plot=post.id})
assert(not map.isSolid(post.x,post.y))

-- A departing visitor must reach the gate before it disappears.
for _,id in ipairs({"base.cottontail","base.red_fox"}) do
  local a=pets.get(id)
  a.state,a.resident,a.tame="leaving",false,false
  a.x,a.y=centre(100),centre(76)
  for i=1,5000 do
    pets.update(.05,1,hero,false)
    check(a)
    if a.state=="away" then break end
  end
  assert(a.state=="away" and a.x==map.doorX and a.y==map.doorY)
end


-- A new arrival must get through the road opening before wandering.
rabbit.state,rabbit.timer="away",0
for i=1,120 do
  pets.update(.05,12,hero,false)
  check(rabbit)
end
assert(rabbit.y>0)

-- A decoration placed after a route was chosen must still block the next step.
local walker={x=centre(43),y=post.y}
for i=1,240 do
  if i==5 then assert(farm.apply{type="setDecor",plot=post.id,item=bird}) end
  local arrived=route.step(walker,centre(48),post.y,60,1/30)
  check(walker)
  if arrived then break end
end
assert(walker.x==centre(48) and walker.y==post.y)
