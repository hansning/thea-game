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
local bag = require("src.bag")
local compost = require("src.compost")
farm.setup()
local function action(p,t,id) return farm.apply{type=t, plot=p.id, crop=id} end
local p,q
bag.add("base.wood",6)
for _,r in ipairs(bag.recipes) do if r.id=="base.compost_bin" then assert(bag.craft(r)) end end
for _,a in ipairs(farm.plots) do
  if a.field and farm.canApply{type="setBin",plot=a.id} then
    if not p then p=a else q=a;break end
  end
end
assert(p and q and action(p,"setBin") and p.blocked and not action(q,"setBin"))
assert(action(p,"moveBin") and not p.blocked and action(q,"setBin"))
assert(not action(q,"bin"))
bag.add("base.compost",2)
bag.add("base.fibre",1)
assert(action(q,"bin") and not action(q,"moveBin"))
assert(compost.target(farm.bin,q).note:find("2 scraps, 1 fibre"))
local function dawn(i) assert(farm.apply{type="gardenMorning",day=i}) end
farm.season="spring"
dawn(1)
assert(not farm.bin.left and not action(q,"bin"))
p.soil="bed"
assert(action(p,"plant","base.tomato"))
p.weeds=true
assert(action(p,"weed") and bag.count("base.compost")==1 and not action(p,"weed"))
assert(action(p,"eaten"))
bag.add("base.compost",2)
bag.add("base.fibre",2)
assert(action(q,"bin") and farm.bin.left==5 and not action(q,"moveBin"))
assert(bag.count("base.compost")==1 and bag.count("base.fibre")==1)
farm.season="winter";dawn(2);assert(farm.bin.left==5)
farm.season="spring"
for i=1,2 do dawn(i+2);assert(farm.bin.left==5-i and not action(q,"bin")) end
assert(save.write{day=4,farm=farm.saveData(),bag={items=bag.items,built=bag.built}})
local saved=assert(save.load())
local pc,pr,qc,qr=p.col,p.row,q.col,q.row
farm.setup()
farm.loadData(saved.farm,false,saved.version)
p,q=farm.plotAt(pc,pr),farm.plotAt(qc,qr)
assert(q.blocked and farm.bin.left==3)
for i=3,5 do dawn(i+2);assert(farm.bin.left==5-i) end
-- The backpack stacks without a slot cap.
for i=1,200 do bag.add("test.item"..i,99) end
assert(action(q,"bin") and bag.count("base.finished_compost")==4 and compost.empty(farm.bin))
assert(action(q,"moveBin"))
p.soil="hard";assert(not action(p,"spread"))
for _,soil in ipairs({"loose","bed"}) do
  p.soil=soil
  assert(action(p,"spread") and not action(p,"spread"))
  assert(action(p,"plant","base.tomato") and not action(p,"spread"))
  local boosted=farm.hoursLeft(p,1)
  local yield=farm.yield(p)
  p.growth=crops[p.crop].growTime
  assert(action(p,"harvest") and p.crop and p.composted)
  assert(action(p,"eaten") and not p.composted)
  assert(action(p,"plant","base.tomato") and farm.yield(p)==yield)
  assert(p.tired and math.abs(farm.hoursLeft(p,1)*0.85-boosted*1.25)<0.001)
  -- Compare with the ordinary rate after a winter rest.
  farm.season="winter"; dawn(1); farm.season="spring"
  assert(not p.tired)
  assert(math.abs(farm.hoursLeft(p,1)-boosted*1.25)<0.001)
  assert(action(p,"eaten"))
end
files={}
assert(save.write{day=1,farm=farm.saveData(),bag={items={["base.compost"]=8}}})
local slot=save.load().file
files[slot]=files[slot]:gsub("version=%d+","version=14",1)
local old=assert(save.load())
farm.loadData(old.farm,false,old.version)
assert(old.version==14 and not farm.bin and old.bag.items["base.compost"]==8)
print("PASS compost")
