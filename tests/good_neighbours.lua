love = {graphics={},math={random=math.random}}
local testing = require("data.testing")
testing.on = false
local stats = require("src.stats")
local farm = require("src.farm")
local crops = require("data.crops")
local guide = require("src.field_guide")
local save = require("src.save")
local rules = require("data.good_neighbours")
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
local function pick(p)
  p.growth=crops[p.crop].growTime
  assert(farm.apply{type="harvest",plot=p.id})
  return farm.lastPicked
end
local carrot,onion = "base.carrot","base.onion"
local function entry(id)
  for _,e in ipairs(guide.garden()) do if e.id==id then return table.concat(e.lines) end end
end
local a = plant(0,0,carrot)
local b = plant(1,0,onion)
dawn()
assert(not a.helped and not b.helped and farm.yield(a)==3)
guide.see(carrot)
assert(stats.add("observation") and stats.has("base.good_neighbours"))
assert(not entry(carrot):find("Good neighbour"))
guide.see(onion)
assert(entry(carrot):find(rules.pairs[carrot].reason,1,true))
dawn()
assert(pick(b)==4 and pick(a)==4)
assert(not a.helped and not b.helped)
local cases = {
  {carrot,onion,1,0,true}, {onion,carrot,-1,0,true},
  {"base.cauliflower",onion,0,1}, {"base.green_bean","base.corn",0,-1},
  {"base.corn","base.squash",1,0},
}
for _,case in ipairs(cases) do
  farm.setup()
  local id,helper,dx,dy,mutual = unpack(case)
  local friend = plant(dx,dy,helper)
  local before = farm.yield(friend)
  assert(farm.plantHint(centre(),id))
  local p = plant(0,0,id)
  assert(not p.helped)
  dawn()
  assert(p.helped and farm.yield(p)==4 and farm.yield(friend)==before+(mutual and 1 or 0),id)
  if helper=="base.squash" then
    farm.pollinated=function() return true end
    assert(farm.yield(friend)==before+require("data.bees").pollinated)
    farm.pollinated=nil
  end
  pick(friend)
  dawn(2)
  assert(pick(p)==4)
  if id=="base.green_bean" then
    assert(p.helped and pick(p)==4)
    assert(farm.apply{type="eaten",plot=p.id})
  end
  assert(not p.helped and not plant(0,0,id).helped)
end
farm.setup()
plant(1,1,onion)
assert(not farm.plantHint(centre(),carrot))
a=plant(0,0,carrot)
dawn()
assert(not a.helped)
plant(-1,0,onion)
plant(1,0,onion)
dawn()
assert(farm.yield(a)==4)
assert(not rules.pairs["base.bok_choy"])
assert(not farm.plantHint(centre(),"base.bok_choy"))
for _,crop in pairs(crops) do assert(crop.friends==nil) end
stats.newGame()
assert(not farm.helped(a) and farm.yield(a)==3 and not entry(carrot):find("Good neighbour"))
testing.on=true
assert(stats.has("base.good_neighbours") and farm.yield(a)==4)
print("PASS five directions, skill, guide, corners, bonus cap, bees, repeated picks and replanting")

farm.setup()
local day = 3-(x+2*y)%3
a=plant(0,0,carrot,"hard")
b=plant(1,0,onion)
local loose=plant(-1,0,carrot,"loose")
local grass=plant(0,1,carrot,"grass")
assert(farm.apply{type="mulch",plot=grass.id})
local old = farm.saveData()
local normal = farm.hoursLeft(a,1)
farm.season="winter"
dawn(day)
assert(not a.weeds)
farm.season="spring"
for n=day,day+2 do dawn(n) end
assert(a.weeds and a.helped and not b.weeds and not loose.weeds and not grass.weeds)
assert(farm.hoursLeft(a,1)>normal and farm.yield(a)==2)
assert(save.write{day=day,farm=farm.saveData()})
local saved = assert(save.load())
assert(saved.version==save.VERSION and saved.version>=13)
farm.setup()
farm.loadData(saved.farm)
a=centre()
assert(a.weeds and a.helped)
a.wet=100
farm.update(1,0,1)
local slow = a.growth
local drawn = farm.version
assert(farm.apply{type="weed",plot=a.id})
assert(farm.version>drawn, "pulling weeds redraws the crop (src/stills.lua)")
assert(not farm.apply{type="weed",plot=a.id} and not a.weeds and a.helped)
farm.update(1,0,1)
assert(math.abs(slow/(a.growth-slow)-0.75)<0.00001)
dawn(day+3)
assert(a.weeds and pick(a)==2 and not a.weeds)
-- A version 12 slot has no crop flags. The loader should back it up first.
files = {}
assert(save.write{day=day,farm=old})
local slot = assert(save.load()).file
files[slot] = files[slot]:gsub("version=%d+", "version=12", 1)
local legacy = assert(save.load())
assert(legacy.version==12 and files["thea-backup-v12.sav"]==files[slot])
farm.loadData(legacy.farm)
assert(not centre().helped and not centre().weeds)
dawn(day)
assert(centre().helped and centre().weeds)
print("PASS poor soil, weeds, mulch, hand weeding, growth, harvest, winter and saves")
