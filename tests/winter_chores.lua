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

-- Winter branch chores stay close to the farmhouse door.
local map=require("src.map")
local door
for _,d in ipairs(map.doors) do
  if d.region=="house" and not d.stairs and not d.boat then door=d;break end
end
assert(door,"farmhouse door not found")

local function pickWood(dayNum,list)
  day.number=dayNum
  pickups.list=list
  chores.morning({},{wind=true})
  return farm.chores[1]
end

-- No branches at all.
assert(pickWood(first,{})==nil and #farm.chores==0)

-- Near and far branches together: near always wins, regardless of list order.
local near5={kind="branch",col=door.col+5,row=door.row}
local near6={kind="branch",col=door.col+6,row=door.row}
local far40={kind="branch",col=door.col+40,row=door.row}
local far80={kind="branch",col=door.col+80,row=door.row}
for _,list in ipairs({{far80,near5},{near5,far80}}) do
  local c=assert(pickWood(first,list))
  assert(c.col==near5.col and c.row==near5.row)
end

-- Day-number rotation among multiple near branches.
local seen={}
for d=first,first+1 do
  local c=assert(pickWood(d,{near6,near5,far80}))
  assert(c.col==near5.col or c.col==near6.col)
  seen[c.col]=true
end
assert(seen[near5.col] and seen[near6.col])

-- Only far branches: the closest wins, regardless of list order.
for _,list in ipairs({{far80,far40},{far40,far80}}) do
  local c=assert(pickWood(first,list))
  assert(c.col==far40.col and c.row==far40.row)
end

-- Exactly 30 tiles away counts as near (straight and diagonal); 31 does not.
local exact30={kind="branch",col=door.col+30,row=door.row}
local exact30Diag={kind="branch",col=door.col+18,row=door.row+24}
local dist31={kind="branch",col=door.col+31,row=door.row}
local exactSeen={}
for d=first,first+1 do
  local c=assert(pickWood(d,{near5,exact30,dist31}))
  exactSeen[c.col]=true
end
assert(exactSeen[near5.col] and exactSeen[exact30.col] and not exactSeen[dist31.col])
local diagSeen={}
for d=first,first+1 do
  local c=assert(pickWood(d,{near5,exact30Diag,dist31}))
  diagSeen[c.col]=true
end
assert(diagSeen[near5.col] and diagSeen[exact30Diag.col] and not diagSeen[dist31.col])

-- Ties break deterministically (smaller row, then smaller col), regardless of list order.
local tieRowA={kind="branch",col=door.col+36,row=door.row}
local tieRowB={kind="branch",col=door.col,row=door.row+36}
for _,list in ipairs({{tieRowA,tieRowB},{tieRowB,tieRowA}}) do
  local c=assert(pickWood(first,list))
  assert(c.col==tieRowA.col and c.row==tieRowA.row)
end
local tieColA={kind="branch",col=door.col-10,row=door.row+36}
local tieColB={kind="branch",col=door.col+10,row=door.row+36}
for _,list in ipairs({{tieColA,tieColB},{tieColB,tieColA}}) do
  local c=assert(pickWood(first,list))
  assert(c.col==tieColA.col and c.row==tieColA.row)
end

-- Same answer when run twice (including with reversed pickups order).
local a=assert(pickWood(first,{far80,near6,near5,far40}))
local b=assert(pickWood(first,{far40,near5,near6,far80}))
assert(a.kind==b.kind and a.col==b.col and a.row==b.row)

-- Check every windy or snowy day of one winter on the real map.
farm.setup()
hens.loadData()
local weather=require("src.weather")
local farthest,farthestDay=-1,nil
local woodDays=0
for n=first,first+calendar.daysPerSeason-1 do
  local today,yesterday=weather.forDay(n),weather.forDay(n-1)
  if today.wind or today.snow or yesterday.wind or yesterday.snow then
    day.number=n
    pickups.newDay(n,true,today.wind)
    chores.morning(today,yesterday)
    for _,c in ipairs(farm.chores) do
      if c.kind=="wood" then
        woodDays=woodDays+1
        local d=math.sqrt((c.col-door.col)^2+(c.row-door.row)^2)
        if d>farthest then
          farthest,farthestDay=d,{day=n,col=c.col,row=c.row,today=today.id,yesterday=yesterday.id}
        end
      end
    end
  end
end
assert(farthest<=33,"a winter branch chore is too far from the farmhouse")   -- (30, and the branch lands beside its tree)
assert(woodDays>0,"expected at least one winter branch chore")
print(string.format("farthest winter branch chore: %.2f tiles on day %d at (%d,%d) (yesterday=%s, today=%s)",
  farthest,farthestDay.day,farthestDay.col,farthestDay.row,farthestDay.yesterday,farthestDay.today))
