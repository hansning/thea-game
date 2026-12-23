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
local chores=require("src.winter_chores")
local day,calendar=require("src.day"),require("data.calendar")
local hens,pickups=require("src.hens"),require("src.pickups")
local bag=require("src.bag")
local snow={snow=true}
local first
for n=1,calendar.daysPerYear do
  if day.seasonOf(n).frozen then first=n;break end
end
day.number=first
pickups.list={}
chores.morning(snow,snow)
assert(#farm.chores==0)
local p=farm.plotAt(30,26)
p.soil="bed"
assert(farm.apply{type="cover",cover="base.tunnel",plot=p.id})
hens.place(32,26)
hens.flock={{breed="base.chantecler"}}
for _,hero in ipairs({"thea","theo"}) do
  assert(require("data.heroes")[hero])
  for _,n in ipairs({first,first+calendar.daysPerSeason-1}) do
    day.number=n
    chores.morning(snow,{})
    assert(#farm.chores==2)
    local before=stats.xp
    for _,col in ipairs({30,32}) do
      local t=assert(chores.target(col,26))
      local line=assert(chores.finish(t.col,t.row))
      assert(not line:find("Thea") and not line:find("Leo"))
      assert(not chores.finish(t.col,t.row))
    end
    assert(stats.xp==before+2)
  end
end
chores.morning(snow,{})
local before=stats.xp
assert(save.write({farm=farm.saveData(),day=day.number}))
local d=save.load()
farm.setup()
farm.loadData(d.farm,false,d.version)
assert(#farm.chores==2 and chores.target(30,26))
chores.finish(30,26)
assert(save.write({farm=farm.saveData(),day=day.number}))
d=save.load()
farm.loadData(d.farm,false,d.version)
assert(#farm.chores==1 and not chores.target(30,26))
chores.morning({},{})
assert(#farm.chores==0 and #hens.flock==1 and stats.xp==before+1)
d.farm.chores=nil
farm.loadData(d.farm,false,26)
assert(#farm.chores==0)
local extra=0
for n=first,first+calendar.daysPerSeason-1 do
  day.number=n
  pickups.list={{kind="branch",col=45,row=15}}
  chores.morning({},{wind=true})
  assert(#farm.chores==1)
  local wood=bag.count("base.wood")
  assert(chores.finish(45,15) and #pickups.list==0)
  local gain=bag.count("base.wood")-wood
  assert(gain==1 or gain==2)
  extra=extra+gain-1
  pickups.list={{kind="branch",col=45,row=15}}
  chores.morning(snow,snow)
  assert(#farm.chores==2)
end
assert(extra<=3)
day.nextMorning()
chores.morning(snow,snow)
assert(#farm.chores==0)
