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
local market = require("src.market")
local id = "base.trellis"
local tomato,peas = "base.tomato","base.snow_pea"
local p,q = farm.plotAt(x,y),farm.plotAt(x-1,y)
p.soil,q.soil = "bed","bed"
local function act(t,crop)
  return farm.apply{type=t,plot=p.id,crop=crop}
end
assert(not act("setTrellis"))
bag.add("base.wood",2)
bag.add("base.fibre")
for _,r in ipairs(bag.recipes) do if r.id==id then assert(bag.craft(r)) end end
assert(bag.count(id)==1 and bag.count("base.wood")==0 and bag.count("base.fibre")==0)
for _,crop in ipairs({tomato,peas,"base.green_bean"}) do
  for _,support in ipairs({false,true}) do
    if support then
      assert(act("setTrellis") and not act("setTrellis"))
      if p.lastFamily=="pea" then
        assert(farm.plantHint(p,peas):find("different"))
        farm.season="winter"; assert(farm.apply{type="gardenMorning",day=1}); farm.season="spring"
      end
      assert(farm.plantHint(p,peas)=="The peas would love this.")
      assert(farm.rowFrom(q,"plant","right",3)[1]==p)
    end
    assert(act("plant",crop))
    assert(not act("liftTrellis"))
    local total=0
    for i=1,crops[crop].picks do
      p.growth=crops[crop].growTime
      assert(act("harvest"))
      assert(farm.lastPicked==(support and crop~="base.green_bean" and 4 or 3))
      total=total+farm.lastPicked
    end
    assert(not p.crop)
    if crop==tomato then
      local earnings=market.bunches(crop,total)*market.price(crop).sell
      print("tomato",support,total,earnings)
      assert(earnings==(support and 60 or 45))
    end
    if support then assert(act("liftTrellis") and not act("liftTrellis") and bag.count(id)==1) end
  end
end
assert(act("plant",peas))
p.growth=crops[peas].growTime*0.6
assert(not act("setTrellis") and bag.count(id)==1)
assert(act("eaten") and act("plant",tomato) and act("setTrellis"))
assert(farm.apply{type="frost"} and not p.crop and p.trellis)
assert(act("plant",tomato) and farm.apply{type="eaten",by="base.raccoon",plot=p.id} and p.trellis)
assert(farm.apply{type="plant",plot=q.id,crop="base.squash"})
q.growth,q.wet=crops[q.crop].growTime,10
farm.update(1,0,1)
assert(not p.vineOf and q.vines and q.vines>0)
assert(farm.apply{type="eaten",plot=q.id})
assert(farm.apply{type="cover",plot=p.id,cover="base.cold_frame"})
assert(act("plant",tomato) and farm.apply{type="frost"} and p.trellis and p.crop==tomato)
stats.points=10
while stats.value("intelligence")<3 do assert(stats.add("intelligence")) end
while stats.value("observation")<2 do assert(stats.add("observation")) end
-- No live pairing currently helps tomatoes. Exercise composition with a test helper.
local pairsData=require("data.good_neighbours").pairs
local original=pairsData[tomato]
pairsData[tomato]={helper="base.onion",reason="test"}
assert(farm.apply{type="plant",plot=q.id,crop="base.onion"})
assert(farm.apply{type="gardenMorning",day=1})
assert(p.helped and farm.yield(p)==5)
pairsData[tomato]=original
p.growth=crops[tomato].growTime
assert(act("saveSeed"))
assert(save.write{day=1,farm=farm.saveData()})
local saved=assert(save.load())
assert(saved.version>=16)
farm.setup()
farm.loadData(saved.farm,false,saved.version)
p=farm.plotAt(x,y)
assert(p.trellis and p.ribbon==3 and p.cover)
for i=2,4 do assert(farm.apply{type="gardenMorning",day=i}) end
assert(act("gatherSeed") and p.trellis and not p.crop and act("liftTrellis"))
print("PASS trellis")
