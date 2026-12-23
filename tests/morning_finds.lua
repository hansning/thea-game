love={graphics={},math={random=math.random}}
require("data.testing").on=false
local pets=require("src.critters")
local bag=require("src.bag")
local farm=require("src.farm")
local pickups=require("src.pickups")
require("src.stats").newGame("base.engineer")
farm.setup()
local c,r="base.barn_cat","base.rescue_raccoon"
local old={[c]={tame=true},[r]={tame=true}}
pets.loadData(old,1)
local cat,coon=pets.get(c),pets.get(r)
assert(cat.skill==0 and coon.skill==0)
assert(not pets.canOfferLesson(cat,1))
require("src.bond").pet(cat,1)
assert(pets.canOfferLesson(cat,1))
assert(#pets.morningJobs(false,2)==0) -- no planted seed to return
farm.plotAt(28,26).crop="base.carrot"
cat.tame,coon.tame=false,false
for d=1,30 do assert(#pets.morningJobs(false,d)==0) end
local previous={0,0}
for level=0,3 do
  pets.loadData(old,1)
  cat,coon=pets.get(c),pets.get(r)
  cat.skill,coon.skill=level,level
  bag.items={}
  for d=1,require("data.calendar").daysPerSeason do
    local news=pets.morningJobs(false,d)
    assert(#news<=2 and #pets.morningJobs(false,d)==0)
  end
  local seeds=bag.count("base.carrot_seeds")
  local stuff=bag.count("base.stone")+bag.count("base.wood")+bag.count("base.fibre")
  print(level,seeds,stuff)
  assert(seeds>previous[1] and stuff>previous[2])
  previous={seeds,stuff}
end
assert(#pets.morningJobs(true,2)==0)
pets.morningJobs(false,34)
assert(cat.findDay~=34)
pets.morningJobs(false,81)
assert(coon.findDay~=81)
local saved=pets.saveData()
local function replay()
  pets.loadData(saved,2)
  bag.items={["base.stone"]=10000}
  local news=pets.morningJobs(false,2)
  assert(#news==2 and bag.count("base.carrot_seeds")==1 and bag.count("base.fibre")==1)
  return table.concat(news)
end
assert(replay()==replay())
pets.loadData(pets.saveData(),2)
assert(#pets.morningJobs(false,2)==0)
local total=0
for d=1,#require("data.calendar").weekdays do
  pickups.newDay(d,false,false)
  for _,v in ipairs(pickups.list) do
    if v.kind=="branch" or v.kind=="stone" then total=total+1 end
  end
end
print("ordinary week",total)
