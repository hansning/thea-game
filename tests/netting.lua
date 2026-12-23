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
local p,q=farm.plotAt(30,26),farm.plotAt(29,26)
local function arrival(a)
  return rules.firstDay + (-(a.col+3*a.row+rules.firstDay))%rules.interval
end
local bag=require("src.bag")
local net="base.insect_net"
local function cover(a,id) return farm.apply{type="cover",plot=a.id,cover=id or net} end
bag.add("base.wood",1)
bag.add("base.fibre",4)
for _,recipe in ipairs(bag.recipes) do
  if recipe.id==net then
    assert(require("data.hardware").priceOf(recipe)==60 and bag.craft(recipe))
  end
end
assert(bag.count(net)==3)
assert(not cover(p))
for _,id in ipairs({"base.bok_choy","base.gai_lan","base.cauliflower"}) do
  plant(p,id)
  assert(cover(p))
  dawn(arrival(p))
  assert(not p.pest)
  assert(act(p,"uncover"))
  dawn(arrival(p))
  assert(p.pest=="caterpillar" and cover(p))
  dawn(arrival(p))
  assert(p.pest=="caterpillar" and act(p,"pickPest"))
  assert(act(p,"uncover") and act(p,"eaten"))
end
plant(p,"base.tomato")
plant(q,"base.tomato")
local normal=farm.hoursLeft(p,1)
assert(cover(p) and cover(q,"base.tunnel"))
assert(require("src.yard_draw").tunnelPiece(q.col,q.row)=="alone")
assert(normal==farm.hoursLeft(p,1))
dawn(arrival(p))
assert(p.pest=="aphids")
p.wet,q.wet=0,0
assert(farm.apply{type="rain"} and p.wet>0 and q.wet==0)
assert(farm.apply{type="frost"} and not p.crop and q.crop)
bag.add("base.trellis")
assert(not act(p,"setTrellis"))
assert(act(p,"uncover") and act(p,"setTrellis") and not cover(p))
assert(act(p,"liftTrellis") and cover(p))
assert(save.write({day=10,farm=farm.saveData()}))
local saved=save.load()
farm.setup()
farm.loadData(saved.farm,false,saved.version)
assert(farm.plotAt(30,26).cover==net)
farm.setup()
farm.loadData(old,false,25)
assert(not farm.plotAt(30,26).cover)
