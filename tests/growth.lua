-- Three "years" of 40 days, the length the pace was set for (the calendar's year is
-- longer since 2026-12-22, and the experience numbers haven't changed). Use the actual care, spawn, combat and reward rules.
love={math={random=math.random},graphics={}}
local growth=require("src.growth")
local data=require("data.companion_skills")
local pets=require("src.critters")
local bond=require("src.bond")
local wild=require("src.wildlife")
local fight=require("src.encounter")
local input=require("src.input")
local player=require("src.player")
local map=require("src.map")
local year=40
local cat="base.barn_cat"
assert(#data.levels==30)
for level,xp in ipairs(data.levels) do
  assert(growth.level({fightXP=xp})==level)
end

local function load(id,xp,points,day)
  pets.loadData({[id]={tame=true,bell=id,fightXP=xp,bond=points}},day)
  pets.place="outside"
  return pets.get(id)
end

local a=load(cat,6,60,1)
assert(growth.level(a)==5 and bond.pet(a,1))
pets.loadData(pets.saveData(),1)
a=pets.get(cat)
for i=0,50 do bond.walk(a,i*10,0,"place",1) end
assert(a.walked>=480 and a.fightXP==7 and not bond.pet(a,1))
growth.care(a,2)
assert(a.fightXP==8)
local walker=load(cat,0,40,3)
for i=0,50 do bond.walk(walker,i*10,0,"place",3) end
assert(walker.fightXP==1 and bond.pet(walker,3) and walker.fightXP==1)
assert(growth.effort(a,{level=9,terrain="woodland"})+1==growth.effort(a,{level=9,terrain="shallows"}))
local rabbit=load("base.cottontail",0,40,1)
pets.practise(rabbit,1)
assert(rabbit.fightXP==1 and rabbit.lessons==1)
assert(bond.pet(rabbit,1) and rabbit.fightXP==1)
local maxed=load(cat,data.levels[30],100,1)
growth.award(maxed)
assert(maxed.fightXP==data.levels[30] and growth.level(maxed)==30)
print("PASS thresholds, saved daily care cap, farm lessons, affinity and level cap")

-- Place the pair beside the visitor. Use a signature when available, guard
-- mid-rush if possible, then let automatic attacks run. No manual dodging.
local function bout(id,xp,points,day)
  local region="cedar_hollow"
  wild.restore()
  load(id,xp,points,day)
  player.x,player.y=map.entryOf(region)
  wild.update(0,region,player,day)
  local rival=wild.list[2]
  if not rival then return end
  assert(rival.level==(day%3==0 and 30 or 14))
  if rival.level~=30 then return end
  player.x,player.y=rival.x,rival.y
  pets.update(0,12,player,true)
  local target={}
  input.gamepadpressed("b")
  fight.controls(player,target,input)
  input.endFrame()
  assert(target.rivalLevel==30)
  if not fight.active then return false end
  for i=1,600 do
    local s=fight.active
    if i%8==0 and s.commandWait==0 then
      local guard=s.enemy=="warn" and not s.guard and s.partner.fightStamina<4
      input.gamepadpressed(guard and "leftshoulder" or "rightshoulder")
    end
    fight.controls(player,{},input)
    input.endFrame()
    wild.update(0.05,region,player,day)
    pets.update(0.05,12,player,true)
    fight.update(0.05,player)
    if not fight.active then return rival.tired~=nil end
  end
  error("Encounter did not end")
end

local profiles={
  {name="casual",care=5,interval=3},
  {name="farm",care=6,interval=10},
  {name="dedicated",care=7,interval=1},
}
local function simulate(profile,id)
  local partner=load(id,0,40,1)
  local levels,first={},nil
  -- Keep this career separate from the trial fights, which load fresh copies.
  for d=1,3*year do
    if (d-1)%7<profile.care then bond.pet(partner,d) end
    -- Assume one finished ordinary encounter on each outing.
    if d%profile.interval==0 then
      wild.restore()
      wild.day=d
      wild.resolve({partner=partner,patch="north_woods.2"},"escape")
    end
    if d%year==0 then levels[#levels+1]=growth.level(partner) end
    if d%3==0 and not first and bout(id,partner.fightXP,bond.points(partner),d) then first=d end
  end
  print(profile.name,id,table.concat(levels," / "),"first veteran win",first)
  return first
end
for _,profile in ipairs(profiles) do
  for id in pairs(data.companions) do
    local first=assert(simulate(profile,id),"no veteran win within three years")
    if profile.name=="dedicated" then
      assert(first<=2*year,"frequent outings should give an earlier chance")
    else
      assert(first>2*year,"veteran too easy before year three")
    end
  end
end
for id in pairs(data.companions) do
  local checked=false
  for d=3,3*year,3 do
    local result=bout(id,data.levels[30],100,d)
    if result~=nil then
      assert(result and bout(id,0,40,d)==false)
      checked=true
      break
    end
  end
  assert(checked)
end
