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
plant(p,"base.bok_choy")
for i=1,rules.firstDay-1 do dawn(i);assert(not p.pest) end
local yield,normal=farm.yield(p),farm.hoursLeft(p,1)
dawn(arrival(p))
assert(p.pest=="caterpillar" and farm.yield(p)==yield)
assert(math.abs(farm.hoursLeft(p,1)*.75-normal)<.001)
assert(act(p,"water") and p.pest and act(p,"pickPest") and not p.pest)
assert(not act(p,"pickPest"))
p.weeds=true; dawn(arrival(p)); assert(not p.pest)
p.weeds=nil
assert(act(p,"eaten"))
assert(farm.apply{type="cover",plot=p.id,cover="base.cold_frame"})
plant(p,"base.cauliflower")
local cover=farm.coverDefs[p.cover]
cover.blocksCaterpillars=true
dawn(arrival(p));assert(not p.pest)
cover.blocksCaterpillars=nil
dawn(arrival(p));assert(p.pest=="caterpillar")
farm.season="winter";dawn(arrival(p));assert(not p.pest)
farm.season="summer"
plant(q,"base.tomato")
q.growth=0;dawn(arrival(q));assert(not q.pest)
q.growth=crops[q.crop].growTime*.65
dawn(arrival(q));assert(q.pest=="aphids" and not act(q,"pickPest"))
assert(farm.apply{type="rain"} and q.pest)
assert(act(q,"water") and not q.pest)
dawn(arrival(q))
local far,near=farm.plotAt(33,26),farm.plotAt(29,29)
plant(far,"base.new_england_aster")
far.growth=crops[far.crop].growTime
plant(near,"base.shasta_daisy")
dawn(arrival(q)+1);assert(q.pest and not farm.ladybugNews)
near.growth=crops[near.crop].growTime
dawn(arrival(q)+2);assert(not q.pest and farm.ladybugNews)
dawn(arrival(q));assert(q.pest=="aphids" and not farm.ladybugNews)
assert(save.write{day=arrival(q),farm=farm.saveData()})
local saved=assert(save.load())
farm.setup();farm.loadData(saved.farm,false,saved.version)
q=farm.plotAt(29,26)
assert(saved.version>=19 and q.pest=="aphids" and farm.sawLadybugs)
dawn(arrival(q)+1);assert(not q.pest and not farm.ladybugNews)
farm.setup();farm.loadData(old,false,18)
assert(not farm.sawLadybugs)
for _,a in ipairs(farm.plots) do assert(not a.pest) end
local first=farm.plotAt(28,26)
for r=26,27 do for c=28,31 do farm.plotAt(c,r).soil="bed" end end
local row=farm.rowFrom(first,"plant","right",4)
assert(#row==3)
plant(first,"base.green_bean")
for _,a in ipairs(row) do plant(a,"base.green_bean") end
for _,a in ipairs(farm.plots) do
  if a.field and farm.canApply{type="plant",plot=a.id} then plant(a,"base.gai_lan") end
end
dawn(rules.firstDay)
local count=0
for _,a in ipairs(farm.plots) do
  if a.pest then
    count=count+1
    assert(not a.weeds and not farm.rowTile("plant",a) and not farm.rowTile("loosen",a))
  end
end
assert(count==2 and #guide.pests()==2)
print("Garden pest checks passed")
