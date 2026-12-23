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
local function free(c,r)
  local p = farm.plotAt(c,r)
  return p and farm.canApply{type="plant",plot=p.id}
end
local x,y
for _,p in ipairs(farm.plots) do
  local c,r = p.col,p.row
  if free(c,r) and free(c-1,r) and free(c+1,r) and free(c+1,r+1) and free(c,r+1) and free(c,r-1) then
    x,y = c,r
    break
  end
end
local bag = require("src.bag")
local p,q=farm.plotAt(x,y),farm.plotAt(x-1,y)
p.soil,q.soil="bed","bed"
local old=farm.saveData()
local function act(t,crop,young)
  return farm.apply{type=t,plot=p.id,crop=crop,seedling=young}
end
local function pick()
  p.growth=crops[p.crop].growTime
  assert(act("harvest"))
end
for _,c in pairs(crops) do assert(c.family and (not c.flower or c.family=="daisy")) end
assert(act("plant","base.carrot"))
local hours,yield=farm.hoursLeft(p,1),farm.yield(p)
pick()
assert(p.lastFamily=="carrot" and not p.tired)
assert(farm.plantHint(p,"base.cilantro"):find("different") and not farm.plantHint(p,"base.onion"))
assert(farm.rowFrom(q,"plant","right",2)[1]==p)
assert(act("plant","base.carrot") and p.tired and farm.yield(p)==yield)
assert(math.abs(farm.hoursLeft(p,1)*0.85-hours)<0.001)
assert(act("eaten") and p.lastFamily=="carrot")
assert(act("plant","base.tomato",true) and not p.tired)
assert(farm.apply{type="frost"} and not p.crop and p.lastFamily=="carrot")
assert(act("plant","base.tomato"))
for i=1,crops[p.crop].picks do pick();assert(p.lively and p.lastFamily=="nightshade") end
assert(not p.crop and act("plant","base.pepper",true) and p.tired)
assert(save.write{day=1,farm=farm.saveData()})
local saved=assert(save.load())
farm.setup(); farm.loadData(saved.farm,false,saved.version)
p=farm.plotAt(x,y)
assert(p.tired and p.lastFamily=="nightshade" and saved.version>=18)
assert(act("eaten"))
bag.add("base.finished_compost")
assert(act("spread") and p.lively and not p.tired and not farm.plantHint(p,"base.pepper"))
assert(act("plant","base.pepper") and not p.tired)
stats.points=12
while stats.value("intelligence")<3 do assert(stats.add("intelligence")) end
while stats.value("observation")<2 do assert(stats.add("observation")) end
p.growth=crops[p.crop].growTime
assert(act("saveSeed"))
for i=1,require("data.farming").seedMornings do assert(farm.apply{type="gardenMorning",day=i}) end
assert(act("gatherSeed") and p.lastFamily=="nightshade" and p.lively)
assert(act("plant","base.squash"))
p.wet,p.growth=2,crops[p.crop].growTime
farm.update(1,0,1)
assert(p.vines and p.vines>0)
pick()
assert(p.lastFamily=="gourd" and not farm.plotAt(x-1,y).lastFamily)
assert(farm.apply{type="cover",plot=p.id,cover="base.cold_frame"})
assert(act("plant","base.squash") and p.tired)
assert(farm.apply{type="frost"} and p.crop)
farm.season="winter";assert(farm.apply{type="gardenMorning",day=1})
assert(not p.lastFamily and not p.tired)
farm.setup();farm.loadData(old,false,17)
for _,plot in ipairs(farm.plots) do assert(not plot.lastFamily and not plot.tired) end
print("Soil memory checks passed")
