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
local function centre() return farm.plotAt(x,y) end
local function plant(dx,dy,id,soil)
  local p = farm.plotAt(x+dx,y+dy)
  p.soil=soil or "bed"
  assert(farm.apply{type="plant",plot=p.id,crop=id})
  return p
end
local function dawn(n) assert(farm.apply{type="gardenMorning",day=n or 1}) end
local market = require("src.market")
local function act(kind)
  return farm.apply{type=kind,plot=centre().id}
end
local function ripe(id)
  local p=plant(0,0,id)
  assert(not act("saveSeed"))
  p.growth=crops[id].growTime
  return p
end
local p=ripe("base.tomato")
assert(not stats.has("base.seed_saver") and not act("saveSeed"))
stats.points=10
while stats.value("intelligence")<3 do assert(stats.add("intelligence")) end
while stats.value("observation")<2 do assert(stats.add("observation")) end
assert(stats.has("base.seed_saver") and stats.has("base.good_neighbours"))
for n=1,5 do dawn(n) end
assert(not p.ribbon and act("saveSeed") and p.ribbon==3)
dawn(6)
assert(act("harvest") and not p.ribbon and p.crop and farm.picksLeft>0)
assert(act("eaten"))
ripe("base.corn")
assert(not act("saveSeed") and act("eaten"))
for _,id in ipairs({"base.green_bean","base.snow_pea","base.tomato","base.pepper"}) do
  p=ripe(id)
  local before=market.seeds(id)
  if id=="base.green_bean" then
    plant(1,0,"base.corn")
    dawn(1)
    assert(farm.helped(p))
    p.weeds=true
    assert(not act("saveSeed") and act("weed") and not p.weeds)
  end
  assert(act("saveSeed") and not act("saveSeed"))
  dawn(2)
  assert(p.ribbon==2 and not act("gatherSeed"))
  if id=="base.green_bean" then
    assert(farm.helped(p))
    assert(save.write{day=2,farm=farm.saveData()})
    local saved=assert(save.load())
    assert(saved.version==save.VERSION and saved.version>=14)
    farm.setup()
    farm.loadData(saved.farm,false,saved.version)
    p=centre()
    assert(p.ribbon==2 and farm.helped(p))
  end
  dawn(3)
  assert(not act("gatherSeed"))
  dawn(4)
  assert(p.ribbon==0 and not act("harvest"))
  assert(act("gatherSeed") and not act("gatherSeed"))
  assert(not p.crop and not p.ribbon and market.seeds(id)==before+6)
  local found=false
  for _,e in ipairs(guide.garden()) do
    if e.id==id then found=table.concat(e.lines):find(crops[id].seedNote,1,true) end
  end
  assert(found)
end
for _,a in ipairs(farm.plots) do if a.crop then assert(farm.apply{type="eaten",plot=a.id}) end end
p=ripe("base.tomato")
assert(act("saveSeed") and farm.apply{type="frost"})
assert(not p.crop and not p.ribbon)
p=ripe("base.snow_pea")
assert(act("saveSeed") and farm.apply{type="frost"} and p.ribbon)
require("src.critters").reset()
assert(require("src.raccoon").raidWhileAsleep())
assert(not p.crop and not p.ribbon)

files={}
ripe("base.pepper")
assert(save.write{day=1,farm=farm.saveData()})
local slot=assert(save.load()).file
files[slot]=files[slot]:gsub("version=%d+","version=13",1)
local old=assert(save.load())
assert(old.version==13 and files["thea-backup-v13.sav"]==files[slot])
assert(act("saveSeed"))
farm.loadData(old.farm,false,old.version)
assert(not centre().ribbon and act("harvest"))
print("PASS seed ribbons, skill, morning count, hazards, neighbours and saves")
