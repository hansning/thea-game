-- Wild encounters and save serialization, with the two save slots in memory.
local files={}
love={math={random=math.random},graphics={}}
local pets=require("src.critters")
local input=require("src.input")
local save=require("src.save")
love.filesystem={
  write=function(k,v) files[k]=v;return true end,
  read=function(k) return files[k] end,
  getInfo=function(k) return files[k]~=nil end,
}
local map=require("src.map")
local clock=require("src.day")
local wild=require("src.wildlife")
local shiny=require("src.shiny")
local guide=require("src.field_guide")
local fight=require("src.encounter")
local p={}
local function visit(region,day)
  wild.restore()
  p.x,p.y=map.entryOf(region)
  wild.update(0,region,p,day)
  return wild.list
end
local function geese(region,day)
  local n=0
  for _,a in ipairs(visit(region,day)) do
    if a.id=="base.canada_goose" then n=n+1 end
  end
  return n
end
local S=require("data.calendar").daysPerSeason
for day=3*S+1,4*S do
  assert(geese("marsh",day)==0 and geese("sandbar",day)==2)
end
assert(geese("marsh",4*S+1)==1 and geese("sandbar",4*S+1)==1)
clock.hour=12
local raccoon=visit("north_woods",1)[2]
for i=1,10 do wild.update(.05,"north_woods",p,1) end
assert(raccoon.dozing)
p.x,p.y=raccoon.x,raccoon.y
for i=1,5 do wild.update(.05,"north_woods",p,1) end
assert(not raccoon.dozing)
clock.hour=8
local wet,hot,autumn=false,false,false
for day=1,4*S do
  clock.hour=12
  local rabbit=visit("north_woods",day)[1]
  rabbit.state,rabbit.think,rabbit.timer="wander",0,0
  wild.update(0,"north_woods",p,day)
  if wild.weather.rain or wild.weather.snow then
    assert(rabbit.dozing)
    wet=true
  elseif wild.weather.id=="base.hot" then
    assert(rabbit.dozing)
    hot=true
  elseif wild.season.key=="autumn" then
    assert(rabbit.state=="forage" and rabbit.timer==3)
    autumn=true
  end
end
assert(wet and hot and autumn)
clock.hour=8
local function find(region,day,index)
  local a=visit(region,day)[index]
  assert(a.shiny and not wild.discovery)
  local tree=map.isTree
  map.isTree=function() return true end
  p.x,p.y=a.x+3*map.TILE,a.y
  wild.update(0,region,p,day)
  map.isTree=tree
  assert(not wild.discovery)
  p.x,p.y=a.x,a.y
  wild.update(0,region,p,day)
  assert(shiny.found(a.id))
  return a
end
find("north_woods",2,1)
assert(wild.discovery=="Rose cottontail")
find("north_woods",2,1)
assert(not wild.discovery)
find("marsh",12,1)
local amber=find("north_woods",44,2)
amber.tired=8
input.gamepadpressed("a")
fight.controls(p,{},input)
input.endFrame()
for i=1,10 do fight.update(.05,p) end
local id="base.rescue_raccoon"
assert(pets.get(id).shiny)
assert(save.write{day=44,animals=pets.saveData(),guide=guide.saveData()})
guide.loadData(nil)
pets.reset()
local saved=assert(save.load())
guide.loadData(saved.guide)
pets.loadData(saved.animals,saved.day)
assert(pets.get(id).shiny)
for _,species in ipairs(require("data.wildlife").collection) do assert(shiny.found(species)) end
pets.loadData({[id]={resident=true}},1)
assert(not pets.get(id).shiny)
print("PASS migration, dozing, sightings, lasso, saved colours and legacy coats")
