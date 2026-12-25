-- Minimal versions of the tables written by gatherSave at each layout change.
-- Exercise the slot reader, migration and real game gathering code in memory.
love={graphics={},math={random=math.random},keyboard={isDown=function() return false end}}
require("data.testing").on=false
local farm,save=require("src.farm"),require("src.save")
local game={state={canCapacity=14},SHED="base.garden_shed",applyUpgrades=function() end,heroName=function() return "Thea" end}
require("src.game_save")(game)
require("src.sprites").wear=function() end   -- no pictures here
local files={}
love.filesystem={getInfo=function(k) return files[k]~=nil end,read=function(k) return files[k] end,
  write=function(k,v) files[k]=v;return true end, remove=function(k) files[k]=nil end}
local current=save.VERSION
local function fixture(v)
  -- v1 indexed plots, v2 coordinates, v7 and v8 fenced beds, v21 larger yard.
  local p={crop="base.carrot",soil="bed",wet=1,growth=10}
  if v>=2 then
    p.col,p.row=21,27
    if v>=8 then p.row=35 end
    if v>=21 then p.col,p.row=14,27 end
    if v>=32 then p.col,p.row=30,26 end   -- (Mum's garden moved under the house)
  end
  local f={carrots=2,plots={p}}
  local d={day=3,farm=f,water=5,toolIndex=1,speedIndex=1,pickups={},
    bag={items={["base.wood"]=4},built={["base.big_can"]=true}}}
  if v>=2 then d.beeHotel=false end
  if v>=3 then
    d.carried={"base.scythe","base.broadfork"}
    d.animals={["base.cottontail"]={trust=2,tame=true}}
  end
  if v>=4 then d.market={money=37,stand={},ordered={},mail={}} end
  if v>=5 then d.explored={} end
  local rabbit=d.animals and d.animals["base.cottontail"]
  if v>=6 then rabbit.nickname="Pip" end
  if v>=7 then f.rebuilt={"base.garden_shed"} end
  if v>=9 then rabbit.profile={mood="gentle",talent="resilience"} end
  if v>=10 then rabbit.stage,rabbit.look="grown","grown" end
  if v>=11 then f.colours={["base.old_pump"]="base.paint_red"} end
  if v>=12 then d.hens={flock={{id="hen_1",breed="base.chantecler",progress=2}}} end
  if v>=13 then p.helped=true end
  if v>=14 then p.crop,p.ribbon,p.growth="base.tomato",2,require("data.crops")["base.tomato"].growTime end
  if v>=15 then f.bin={col=46,row=15,left=3} end
  if v>=16 then p.trellis=true end
  if v>=17 then f.cellar={col=47,row=15,stock={}} end
  if v>=18 then d.calendar={daysPerSeason=30,shift=0} end
  if v>=19 then p.lastFamily="mustard" end
  if v>=20 then f.sawLadybugs=true end
  if v>=22 then d.plants={starts={north_woods=630},picked={["20,634"]=2}} end
  if v>=23 then f.puddles={{col=39,row=2}} end
  if v>=24 then f.plots[2]={col=45,row=15,soil="grass",decor="base.birdhouse",blocked=true,tint="base.paint_blue"} end
  if v>=25 then d.request={key="kindling",reward=18,untilDay=10,accepted=true} end
  if v>=26 then d.wardrobe=require("src.wardrobe").saveData() end
  if v>=27 then f.chores={{kind="snow",col=40,row=15}} end
  if v>=28 then f.toadHouse={col=48,row=15,occupied=true} end
  return d
end
local function writeVersion(v)
  save.VERSION=v
  assert(save.write(fixture(v)))
  save.VERSION=current
end
for v=1,current do
  files={}
  writeVersion(v)
  for pass=1,2 do
    local d=assert(save.load())
    if pass==1 and v<current then assert(files["thea-backup-v"..v..".sav"]==files[d.file]) end
    farm.setup()
    game.applySave(d)
    assert(game.state.learned["base.shed_tools"]==true, "older farms have the shed's tools")
    local out=game.gatherSave()
    assert(out.market.money==(v>=4 and 37 or require("data.market").startMoney))
    assert(out.bag.items["base.wood"]==4 and out.bag.built["base.big_can"])
    assert(out.water==5 and out.carried[2]=="base.broadfork" and out.farm.carrots==2)
    local crops=farm.cropPlots()
    assert(#crops==1 and crops[1].crop==(v>=14 and "base.tomato" or "base.carrot") and crops[1].growth>0, "v"..v.." crops "..#crops)
    local p=crops[1]
    if v>=7 then assert(p.col==30 and p.row==26 and farm.rebuilt["base.garden_shed"], "v"..v..": "..p.col..","..p.row) end
    local a=out.animals["base.cottontail"]
    if v>=3 then assert(a.tame and a.trust==2) end
    if v>=6 then assert(a.nickname=="Pip") end
    if v>=9 then assert(a.profile.talent=="resilience") end
    if v>=10 then assert(a.look=="grown") end
    if v>=11 then assert(out.farm.colours["base.old_pump"]=="base.paint_red") end
    if v>=12 then assert(out.hens.flock[1].progress==2) end
    if v>=13 then assert(p.helped) end
    if v>=14 then assert(p.ribbon==2) end
    if v>=15 then assert(out.farm.bin.left==3) end
    if v>=16 then assert(p.trellis) end
    if v>=17 then assert(out.farm.cellar.col==47) end
    if v>=19 then assert(p.lastFamily=="mustard") end
    if v>=20 then assert(out.farm.sawLadybugs) end
    if v>=22 then assert(out.plants.picked["20,"..(require("src.map").regions.north_woods.first+4)]==2) end
    if v>=23 then assert(out.farm.puddles[1].col==39) end
    if v>=24 then assert(farm.decor[1].tint=="base.paint_blue") end
    if v>=25 then assert(out.request.accepted) end
    if v>=27 then assert(out.farm.chores[1].kind=="snow") end
    if v>=28 then assert(out.farm.toadHouse.occupied) end
    assert(save.write(out))
  end
end
files={}
writeVersion(1)
local first=save.load()
files["thea-backup-v1.sav"]=nil
assert(save.load() and files["thea-backup-v1.sav"])
assert(save.write(fixture(25)))
local newest=save.load().file
local full=files[newest]
for _,bad in ipairs({"",full:sub(1,math.floor(#full/2))}) do
  files[newest]=bad
  assert(save.load().file==first.file)
end
writeVersion(current+1)
local future=files[newest]
assert(save.load().file==first.file and not save.write(fixture(25)))
files[first.file]=nil
assert(not save.load() and not save.write(fixture(25)) and files[newest]==future)

-- A farm saved on its first morning, before she got to the shed: the tools still hang there
do
  local d=fixture(31)
  d.version,d.learned,d.farm.rebuilt=31,{},{}
  farm.setup()
  game.applySave(d)
  assert(game.state.learned["base.shed_tools"]==false and farm.rebuilt["base.garden_shed"])
end
