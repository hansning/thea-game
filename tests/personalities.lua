-- Daily profiles, care, combat and a real lasso followed by a save round trip.
love={math={random=math.random},graphics={}}
local pets=require("src.critters")
local wild=require("src.wildlife")
local map=require("src.map")
local input=require("src.input")
local fight=require("src.encounter")
local skills=require("src.companion_skills")
local bond=require("src.bond")
local profile=require("src.personality")
local data=require("data.personalities")
local save=require("src.save")
local files={}
love.filesystem={
  write=function(k,v) files[k]=v;return true end,
  read=function(k) return files[k] end,
  getInfo=function(k) return files[k]~=nil end,
}
local seen={}
for day=1,800 do
  local p=profile.roll("north_woods.2",day)
  assert(profile.summary(p)==profile.summary(profile.roll("north_woods.2",day)))
  seen[p.mood],seen[p.talent]=true,true
  if p.gift then seen[p.gift]=true end
end
for _,set in ipairs({data.moods,data.talents,data.gifts}) do
  for _,key in ipairs(set) do assert(seen[key],key) end
end

local cat="base.barn_cat"
local function battle(mood,gift,day,talent)
  local a={id=cat,def=pets.get(cat).def,tame=true,profile={mood=mood,gift=gift,talent=talent}}
  local s={partner=a,wild={},day=day or 1}
  skills.begin(s)
  return s
end
local plain=battle()
assert(battle("brave").pace>plain.pace and battle(nil,"fleet").pace>plain.pace)
assert(battle("cautious").notice>plain.notice and battle("gentle").evadeBonus>0)
local loyal=battle("loyal")
skills.request(loyal,false)
skills.request(plain,false)
assert(loyal.delay<plain.delay and loyal.commandRest<plain.commandRest)
assert(battle(nil,"coat",3*require("data.calendar").daysPerSeason+1).recovery<plain.recovery and battle(nil,"coat",1).recovery==plain.recovery)
local playful=battle("playful").partner
bond.pet(playful,1)
assert(bond.points(playful)==46 and not bond.pet(playful,1))
local curious=battle("curious").partner
local branches=0
for x=0,1000,10 do
  if bond.walk(curious,x,0,"place",1) then branches=branches+1 end
end
assert(branches==1)
for _,key in ipairs(data.talents) do
  local a=battle(nil,nil,1,key).partner
  a.fightXP=1
  if key=="stamina" then assert(skills.capacity(a)==plain.moves.stamina+2)
  else assert(profile.stat(a,plain.moves,key)==plain.moves[key]+1) end
end

local area="north_woods"
local player={}
player.x,player.y=map.entryOf(area)
wild.update(0,area,player,2)
local rabbit=wild.list[1]
local tree=map.isTree
map.isTree=function() return false end
player.x,player.y=rabbit.x+5*map.TILE,rabbit.y
wild.update(0,area,player,2)
assert(not wild.discovery)
wild.update(0,area,player,2,{profile={gift="nose"}})
assert(wild.discovery=="Rose cottontail")
map.isTree=tree

pets.reset(1)
local pet=pets.get(cat)
pet.profile.gift="wind"
pet.fightStamina=4
pet.state,pet.x,pet.y="follow",player.x,player.y
local s=battle()
s.partner=pet
s.wild={x=pet.x,y=pet.y}
s.phase,s.wait,s.region,s.day="crouch",0,area,2
s.enemy,s.clock,s.cooldown,s.evade="rest",5,0,0
s.hp,s.resolve,s.blocked=3,3,0
skills.begin(s)
fight.active=s
fight.update(.05,player)
assert(pet.fightStamina==4 and not s.secondWind)
s.phase,s.wait="crouch",0
fight.update(.05,player)
assert(pet.fightStamina==2)
fight.stop(false)

local id="base.rescue_raccoon"
player.x,player.y=map.entryOf(area)
wild.update(0,area,player,44)
local a=wild.list[2]
local before=profile.summary(a.profile)
player.x,player.y=a.x,a.y
a.tired=8
local target={}
input.gamepadpressed("a")
fight.controls(player,target,input)
input.endFrame()
assert(target.note:find(profile.name(a.profile),1,true))
for i=1,10 do fight.update(.05,player) end
assert(profile.summary(pets.get(id).profile)==before)
assert(save.write{day=44,animals=pets.saveData()})
local saved=assert(save.load())
assert(saved.version==save.VERSION and saved.animals[id].profile, "current save keeps profiles")
pets.loadData(saved.animals,44)
assert(pets.get(id).shiny and profile.summary(pets.get(id).profile)==before)
assert(pets.get(cat).profile.gift=="wind")
pets.loadData({[cat]={tame=true,nickname="Pip",bond=60}},1)
assert(pets.get(cat).nickname=="Pip" and pets.get(cat).bond==60 and pets.get(cat).profile.mood=="curious")
print("PASS individual profiles, care, commands, gifts, lasso, save and legacy companion")
