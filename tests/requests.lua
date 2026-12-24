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
local R,day,bag=require("src.requests"),require("src.day"),require("src.bag")
local villagers=require("src.villagers")
local market=require("src.market")
local list=require("data.requests")
local game={heroName=function() return "Thea" end,say=function() end}
local state={}
villagers.reset()
farm.carrots=0
day.number=1
R.load(nil)
assert(R.current.key=="kindling")
R.board(game,state)
assert(state.letter.text:find("Thea"))
state.letter.confirm()
save.write({day=1,request=R.current})
R.load(save.load().request)
assert(R.current.accepted)
local a=villagers.get("base.ambrose")
bag.add("base.wood",2)
assert(not R.ask(game,state,a))
bag.add("base.wood")
assert(not R.ask(game,state,villagers.get("base.owen")))
day.number=R.current.untilDay
assert(R.ask(game,state,a) and bag.count("base.wood")==3)
state.letter.confirm()
assert(bag.count("base.wood")==0 and a.friendship==1 and market.money==18)
day.number=1
R.load(false)
assert(not R.current)
R.load(nil)
day.number=11
assert(R.morning() and market.money==18)
game.heroName=function() return "Theo" end
testing.on=true
R.board(game,state)
assert(state.letter.text:find("Theo"))
local hens,bees=require("src.hens"),require("src.bees")
hens.flock={}
assert(not R.eligible(list[7]) and not R.eligible(list[8]))
hens.flock={{breed="base.chantecler"}}
bees.hive,bees.honey={},3
R.load(false)
local total,seen=0,{}
for n=1,require("data.calendar").daysPerYear do
  day.number=n
  for _,r in ipairs(list) do bag.items["base."..r.item]=r.n end
  farm.carrots=5
  R.morning()
  if R.current then
    total=total+R.current.reward
    print(n,R.current.key,R.current.reward)
    R.current=nil
  end
  for _,r in ipairs(list) do
    if R.eligible(r) then
      seen[r.key]=true
      R.current={key=r.key,accepted=true,untilDay=n,reward=1}
      local id="base."..r.item
      bag.items[id]=r.n      -- (several notes ask for the same thing, in different amounts)
      if id=="base.carrot" then farm.carrots=r.n end
      bag.items[id.."_seeds"]=7
      assert(R.ask(game,state,villagers.get("base."..r.who)))
      state.letter.confirm()
      assert(not R.current and bag.count(id.."_seeds")==7 and bag.have(id)==0)
    end
  end
end
for _,r in ipairs(list) do assert(seen[r.key],r.key) end
print("Annual gross",total)

-- A first winter without livestock or stored goods still has three
-- distinct jobs, each twice, and a reload keeps the posted choice.
testing.on=false
hens.flock,bees.hive,bag.items,farm.cellar={},nil,{},nil
local calendar=require("data.calendar")
local totals,previous={},nil
for n=1,calendar.daysPerYear do
  day.number=n
  if day.season().frozen and day.weekday()==1 then
    R.load(nil)
    local k=R.current.key
    assert(k~=previous)
    totals[k]=(totals[k] or 0)+1
    previous=k
    save.write({day=n,request=R.current})
    local d=save.load()
    assert(d.version==save.VERSION and d.version>=25)
    R.load(d.request)
    assert(R.current.key==k)
  end
end
assert(totals.path==2 and totals.ties==2 and totals.kindling==2)
