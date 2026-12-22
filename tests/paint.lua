love = {graphics={}, math={random=math.random}}
require("data.testing").on = false
local farm = require("src.farm")
local map = require("src.map")
local bag = require("src.bag")
local market = require("src.market")
local paints = require("data.paints")
require("src.stats").newGame()
farm.setup()
market.money = 100
local pump = "base.old_pump"
local function paint(id)
  return farm.apply{type="paint", id=pump, tin=id}
end
for _,stock in ipairs(require("data.hardware").stock) do
  if paints.tins[stock.item] then assert(market.buyStock(stock)) end
end
local red = "base.paint_red"
assert(not paint(red) and bag.count(red)==1)
assert(farm.apply{type="rebuild", id=pump})
assert(not paint(paints.default) and bag.count(paints.default)==1)
assert(not farm.apply{type="paint",id="base.home_dock",tin=red})
local old = farm.saveData()
old.colours = nil
for _,tin in ipairs({"base.paint_red","base.paint_blue","base.paint_yellow"}) do
  assert(paint(tin) and farm.paintOf(pump)==tin and bag.count(tin)==0)
  bag.add(tin)
  assert(not paint(tin) and bag.count(tin)==1)
  bag.take(tin)
end
assert(not paint(red))
local saved = farm.saveData()
farm.setup()
farm.loadData(saved)
assert(farm.paintOf(pump)=="base.paint_yellow")
assert(paint(paints.default))
farm.loadData(old)
assert(farm.paintOf(pump)==paints.default)
for _,rep in ipairs(map.repairs) do
  if rep.id==pump then
    local plot = farm.plotAt(rep.tiles[1][1],map.regions.farm.first+rep.tiles[1][2]-1)
    assert(map.isMended(pump) and farm.standingOn(plot)=="pump")
  end
end
print("PASS paint purchases, repair, repaint, no waste, empty tin, pump and old saves")

local shed = "base.garden_shed"
bag.add(red)
assert(not farm.apply{type="paint",id=shed,tin=red} and bag.count(red)==1)
bag.take(red)
assert(farm.apply{type="rebuild",id=shed})
for id,target in pairs(paints.targets) do
  if target.letter then
    local p = map.find(target.letter)[1]
    assert(farm.paintTarget(p.col,p.row)==id)
  end
  for _,tin in ipairs(paints.order) do
    local action = {type="paint",id=id,tin=tin}
    bag.add(tin,2)
    assert(farm.apply(action) and farm.paintOf(id)==tin)
    assert(not farm.apply(action) and bag.count(tin)==1)
    bag.take(tin)
  end
  assert(not farm.apply{type="paint",id=id,tin=red})
end
local save = require("src.save")
local files = {}
love.filesystem = {
  read=function(k) return files[k] end,
  write=function(k,v) files[k]=v; return true end,
  getInfo=function(k) return files[k]~=nil end,
}
assert(save.write{day=1,farm=farm.saveData()})
farm.setup()
farm.loadData(assert(save.load()).farm)
for id in pairs(paints.targets) do assert(farm.paintOf(id)=="base.paint_yellow") end
files = {}
old.colours = {[pump]=red}
assert(save.write{day=1,farm=old})
local slot = assert(save.load()).file
files[slot] = files[slot]:gsub("version=%d+", "version=11", 1)
local legacy = assert(save.load())
assert(legacy.version==11)
farm.loadData(legacy.farm)
assert(farm.paintOf(pump)==red and not farm.paintOf(shed))
