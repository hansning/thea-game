love = {graphics={},math={random=math.random}}
local testing = require("data.testing")
testing.on = false
local stats = require("src.stats")
local farm = require("src.farm")
local crops = require("data.crops")
local save = require("src.save")
local files = {}
love.filesystem = {
  read=function(k) return files[k] end,
  write=function(k,v) files[k]=v; return true end,
  getInfo=function(k) return files[k]~=nil end,
}
stats.newGame("base.engineer")
local bag = require("src.bag")
local fresh = require("src.freshness")
local cellar = require("src.cellar")
local day = require("src.day")
local fm = require("src.farmers_market")
local carrot, onion, leaf = "base.carrot", "base.onion", "base.bok_choy"
farm.setup()
local old = farm.saveData()
bag.add("base.wood", 8)
bag.add("base.stone", 6)
for _, r in ipairs(bag.recipes) do
  if r.id == "base.cellar" then assert(bag.craft(r) and not bag.canCraft(r)) end
end
local p, q
for _, plot in ipairs(farm.plots) do
  if plot.field and farm.canApply{type="setCellar",plot=plot.id} then
    if not p then p = plot else q = plot; break end
  end
end
local function act(t, id) return farm.apply{type=t,plot=p.id,crop=id} end
assert(act("setCellar") and p.blocked and not farm.apply{type="setCellar",plot=q.id})
assert(act("moveCellar") and not p.blocked)
p = q
assert(act("setCellar"))
day.number, farm.carrots = 1, 80
for i=1,40 do assert(act("store",carrot)) end
assert(farm.carrots == 40 and cellar.size(farm.cellar) == 40)
assert(not act("store",carrot) and not act("moveCellar") and not act("store","base.wood"))
local function dawn()
  day.number = day.number + 1
  return fresh.spoil(day.number, farm.cellar.stock)
end
for i=1,4 do dawn() end
for i=1,60 do assert(act("withdraw",carrot) and act("store",carrot)) end
local function checkHistory()
  local n = 0
  for _, list in ipairs({fresh.batches[carrot], farm.cellar.stock[carrot]}) do
    for _, b in ipairs(list) do
      assert(b.day == 1)
      n = n + b.n * (b.cold or 0)
    end
  end
  assert(n == 40 * 4)
end
checkHistory()
assert(save.write{day=5,farm=farm.saveData(),freshness=fresh.saveData()})
local saved = assert(save.load())
farm.setup()
farm.loadData(saved.farm,false,saved.version)
fresh.loadData(saved.freshness)
p = farm.plotAt(q.col,q.row)
assert(p.blocked and saved.version >= 17)
checkHistory()
for i=1,40 do assert(act("withdraw",carrot)) end
assert(not act("withdraw",carrot))
-- A cold batch and a warmer one picked on the same date expire separately.
assert(fresh.spoil(13)[carrot] == 40)
assert(fresh.spoil(14)[carrot] == nil and fresh.spoil(15)[carrot] == 40)
farm.carrots = 0
bag.add(leaf, 2)
bag.add(onion, 1)
assert(act("store",leaf) and act("store",onion))
dawn()
bag.add(leaf, 1)
assert(act("store",leaf) and act("withdraw",leaf))
assert(fresh.batches[leaf][1].day == 5 and farm.cellar.stock[leaf][1].day == 5)
assert(act("store",leaf) and act("store",leaf))
assert(not dawn()[leaf])
assert(dawn()[leaf] == 1)  -- one warm night and two cold ones
assert(dawn()[leaf] == 1 and dawn()[leaf] == 1)
for _, id in ipairs({onion,"base.squash"}) do
  local k = crops[id].keeps
  assert(fresh.label(id,1,1+k,k) == fresh.label(id,1,1+k))
  assert(fresh.label(id,1,2+k,k+1) == "spoiled")
end
assert(act("withdraw",onion) and act("moveCellar"))
-- Even a market round trip keeps the original cold nights.
local per = require("data.market").crops[onion].per
bag.add(onion,per-1)
fm.hooks = { count=bag.count, take=bag.take, give=bag.add }
assert(fm.load(onion,true,day.number))
fm.loadData(fm.saveData())
fm.unloadAll()
assert(fresh.batches[onion][1].cold == 5 and fresh.batches[onion][1].day == 5)
farm.setup()
farm.loadData(old,false,16)
fresh.loadData({[carrot]={{3,2}}})
assert(not farm.cellar and fresh.batches[carrot][1].cold == nil)
print("Cellar checks passed")
