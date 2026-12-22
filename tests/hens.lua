love = {graphics={},math={random=math.random}}
require("data.testing").on = false
local hens = require("src.hens")
local breeds = require("data.breeds")
local bag = require("src.bag")
local market = require("src.market")
local farm = require("src.farm")
local day = require("src.day")
local save = require("src.save")
local menus = require("src.menus")
local map = require("src.map")
require("src.stats").newGame()
farm.setup()
local recipe
for _,r in ipairs(require("data.recipes")) do if r.id=="base.coop" then recipe=r end end
for _,need in ipairs(recipe.needs) do bag.add(need[1],2*need[2]) end
assert(bag.craft(recipe) and not bag.craft(recipe))
local c,r = map.tileOf(map.startX,map.startY)
local year = require("data.calendar").daysPerSeason*4
local totals = {}
local function order(id)
  return hens.order(id,market)
end
assert(not order(breeds.order[1]))
for i,id in ipairs(breeds.order) do
  hens.loadData(nil)
  hens.place(c,r)
  market.money = 0
  assert(not order(id))
  market.money = breeds.price
  assert(order(id) and market.money==0 and #hens.flock==0)
  assert(hens.newDay("spring")==1)
  local winter = 0
  for d=1,year do
    local before = hens.ready()
    local season = day.seasonOf(d).key
    hens.newDay(season)
    if season=="winter" then winter=winter+hens.ready()-before end
  end
  totals[i] = hens.ready()
  assert((winter>0)==(id=="base.chantecler"))
  assert(hens.eggs[breeds.kinds[id].egg]==totals[i])
  print(id,totals[i],"winter",winter)
end
assert(totals[2]>totals[1] and totals[2]>totals[3] and totals[3]>0)

local files = {}
love.filesystem = {
  read=function(k) return files[k] end,
  write=function(k,v) files[k]=v;return true end,
  getInfo=function(k) return files[k]~=nil end,
}
local function reload()
  assert(save.write{day=1,hens=hens.saveData()})
  local loaded = assert(save.load())
  assert(loaded.version==save.VERSION and loaded.version>=12)
  hens.loadData(loaded.hens)
end
market.money=1000
for _,id in ipairs(breeds.order) do assert(order(id)) end
local money = market.money
assert(not order(breeds.order[1]) and market.money==money)
reload()
assert(hens.newDay("summer")==3)
local ids = {}
for i,h in ipairs(hens.flock) do
  assert(h.id and not ids[h.id])
  ids[h.id] = h.breed
end
for i=1,10 do hens.newDay("summer") end
local waiting = hens.ready()
hens.update(0.1,false)
assert(#hens.walk==4)
day.hour=day.sunset()
hens.update(0.1,day.isNight())
assert(#hens.walk==0)
hens.place(nil)
reload()
assert(not hens.coop and hens.ready()==waiting)
hens.place(c+1,r)
reload()
assert(hens.coop.col==c+1 and hens.ready()==waiting and #hens.flock==4)
for _,h in ipairs(hens.flock) do assert(ids[h.id]==h.breed) end
hens.collect(bag)
assert(hens.ready()==0)
local profit, kinds = 0, 0
for _,row in ipairs(menus.rows({menu="stand"},{carrots=0})) do
  local egg = breeds.eggs[row.crop]
  if egg then
    assert(bag.take(row.crop,row.have))
    market.putOut(row.crop,row.have)
    profit,kinds = profit+row.have*egg.sell,kinds+1
  end
end
assert(kinds==2 and breeds.eggs["base.blue_egg"].sell>breeds.eggs["base.egg"].sell)
assert(market.overnight()==profit and market.money==money+profit)
hens.loadData(nil)
assert(not hens.coop and #hens.flock==0 and hens.ready()==0)
print("PASS craft, orders, laying, moving, sunset, stand, old and current saves")
