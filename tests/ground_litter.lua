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
local L,day,map,bag=require("src.ground_litter"),require("src.day"),require("src.map"),require("src.bag")
for n=1,require("data.calendar").daysPerYear do
  day.number=n
  local before=#farm.leaves
  L.morning(farm,true,{})
  if day.season().key=="autumn" then
    assert(#farm.leaves<=before+3 and #farm.leaves>0)
    for _,t in ipairs(farm.leaves) do assert(map.isTree(t.col,t.row-1) and map.letter(t.col,t.row-1)~="P") end
  else assert(#farm.leaves==0) end
  if day.season().frozen then assert(#farm.puddles==0) else assert(#farm.puddles>0) end
end
day.number=61
L.morning(farm,true,{rain=true})
assert(#farm.puddles==0)
day.nextMorning()
L.morning(farm,true,{})
local a,b=farm.leaves[1],farm.puddles[1]
assert(a and b)
save.write({day=day.number,farm=farm.saveData()})
local d=save.load()
farm.setup()
farm.loadData(d.farm,false,d.version)
assert(L.at(farm,farm.puddles,b.col,b.row))
local n=bag.count("base.fibre")
assert(L.gather(farm,a.col,a.row) and not L.gather(farm,a.col,a.row))
assert(bag.count("base.fibre")==n+1)
for _,p in ipairs(farm.plots) do
  if L.open(farm,p.col,p.row) then
    for _,k in ipairs({"blocked","cover","glass","trellis","crop","vineOf"}) do
      p[k]=true
      assert(not L.open(farm,p.col,p.row))
      p[k]=nil
    end
    p.soil="bed"
    assert(not L.open(farm,p.col,p.row))
    break
  end
end
for i,h in ipairs({8,11,14,18}) do day.hour=h;assert(L.stage()==4-i) end
L.morning(farm,true,{id="base.frost"})
assert(#farm.puddles==0)
d.farm.leaves,d.farm.puddles=nil,nil
farm.setup()
farm.loadData(d.farm,false,21)
assert(#farm.leaves==0 and #farm.puddles==0)
