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
