love = {graphics={},math={random=math.random}}
local testing = require("data.testing")
testing.on = false
local stats = require("src.stats")
local farm = require("src.farm")
local crops = require("data.crops")
local guide = require("src.field_guide")
local save = require("src.save")
local files = {}
love.filesystem = {
  read=function(k) return files[k] end,
  write=function(k,v) files[k]=v; return true end,
  getInfo=function(k) return files[k]~=nil end,
}
stats.newGame("base.engineer")
farm.setup()
farm.season = "spring"
local rules=require("data.pests")
local old=farm.saveData()
local function dawn(d) assert(farm.apply{type="gardenMorning",day=d}) end
local function plant(p,id)
  p.soil="bed"
  assert(farm.apply{type="plant",plot=p.id,crop=id})
  p.growth=crops[id].growTime*.65
end
local function act(p,t) return farm.apply{type=t,plot=p.id} end
local p,q=farm.plotAt(32,26),farm.plotAt(31,26)
local function arrival(a)
  return rules.firstDay + (-(a.col+3*a.row+rules.firstDay))%rules.interval
end
local function morning(n,rain) assert(farm.apply{type="gardenMorning",day=n,rained=rain}) end
local bag=require("src.bag")
local house="base.toad_house"
local h=farm.plotAt(34,26)
local far=farm.plotAt(30,26)
local function move(a) return act(a,"moveToadHouse") end
local function place(a) return act(a,"setToadHouse") end
assert(not place(h))
bag.add("base.stone",4)
for _,r in ipairs(bag.recipes) do
  if r.id==house then assert(bag.craft(r) and not bag.canCraft(r)) end
end
assert(#guide.dampGarden()==2)
plant(p,"base.carrot")
p.growth=0
morning(arrival(p),false)
assert(not p.pest)
p.mulched=true
local time,yield=farm.hoursLeft(p,1),farm.yield(p)
morning(arrival(p),true)
assert(p.pest=="slug" and farm.hoursLeft(p,1)>time and farm.yield(p)==yield)
morning(arrival(p)+1,false)
assert(p.pest=="slug" and act(p,"pickPest") and not p.pest)
assert(act(p,"eaten"))
for _,season in ipairs({"spring","summer","autumn"}) do
  farm.season=season
  for _,id in ipairs({"base.bok_choy","base.gai_lan"}) do
    plant(p,id)
    morning(arrival(p),true)
    assert(p.pest=="slug" and act(p,"pickPest"))
    assert(act(p,"eaten"))
  end
end
plant(p,"base.bok_choy")
plant(far,"base.gai_lan")
p.pest,far.pest="slug","slug"
assert(place(h) and not place(q))
morning(8,false)
assert(not farm.toadHouse.occupied and p.pest)
morning(9,false)
assert(farm.toadHouse.occupied and p.pest)
assert(save.write{day=9,farm=farm.saveData(),bag={built=bag.built,items=bag.items}})
local saved=save.load()
farm.setup()
farm.loadData(saved.farm,false,saved.version)
p,h,far=farm.plotAt(32,26),farm.plotAt(34,26),farm.plotAt(30,26)
assert(farm.toadHouse.occupied and h.blocked and p.pest=="slug")
morning(10,false)
assert(not p.pest and far.pest=="slug")
assert(move(h) and not h.blocked and place(farm.plotAt(31,26)) and not farm.toadHouse.occupied)
farm.season="winter"
morning(12,true)
assert(not p.pest and not far.pest and not farm.toadHouse.occupied)
farm.setup()
farm.loadData(old,false,26)
assert(not farm.toadHouse)
farm.season="spring"
-- Three eligible plants in the same overnight slot. The first two visitors
-- share the cap even though the second one is an aphid.
local plots=farm.plots
local candidates={}
local n=rules.firstDay
for i=1,#plots do
  local a=plots[(i+n*37-1)%#plots+1]
  if a.field and farm.canApply{type="plant",plot=a.id} and (a.col+3*a.row+n)%rules.interval==0 then
    candidates[#candidates+1]=a
    plant(a,#candidates==2 and "base.tomato" or "base.bok_choy")
    if #candidates==3 then break end
  end
end
morning(n,true)
assert(candidates[1].pest=="slug" and candidates[2].pest=="aphids" and not candidates[3].pest)
