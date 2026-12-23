-- Run each bell choice down the real North Woods trail.
love={math={random=math.random},graphics={}}
local pets=require("src.critters")
local wild=require("src.wildlife")
local fight=require("src.encounter")
local skills=require("src.companion_skills")
local player=require("src.player")
local input=require("src.input")
local map=require("src.map")
local function frame(key,dx)
  if key then input.gamepadpressed(key) end
  if not fight.dodge(0.05,player,dx or 0,0,input) then player.update(0.05,dx or 0,0) end
  local target={}
  fight.controls(player,target,input)
  wild.update(0.05,"north_woods",player,1)
  pets.update(0.05,12,player,true)
  fight.update(0.05,player)
  input.endFrame()
  return target
end

local function start(id,points,xp)
  fight.stop(false)
  wild.restore()
  pets.loadData({[id]={tame=true,bond=points,fightXP=xp,bell=id}},1)
  pets.place="outside"
  player.x,player.y=map.entryOf("north_woods")
  frame()
  for i=1,100 do
    if frame(nil,1).bHint=="Engage" then break end
  end
  frame("b")
  local s=assert(fight.active,id)
  assert(s.partner.id==id)
  return s
end

for id,d in pairs(require("data.companion_skills").companions) do
  local s=start(id,40)
  assert(s.level==1 and s.partner.fightMax==d.stamina)
  frame("leftshoulder")
  assert(not s.pending and not s.guard)
  for i=1,180 do
    frame()
    if not fight.active then break end
  end
  assert(s.wild.tired and not fight.active,id.." failed basic trail")
  assert(s.partner.fightXP==0)
  wild.resolve(s.wild,"escape")
  wild.resolve(s.wild,"escape")
  assert(s.partner.fightXP==1 and skills.level(s.partner)==2)
  pets.loadData(pets.saveData(),1)
  assert(pets.get(id).fightXP==1 and pets.get(id).fightMax==d.stamina+1)
  print("PASS trail, basic attacks, fair reward and reload",id)
end

local s=start("base.barn_cat",60)
frame("leftshoulder")
assert(s.pending=="guard" and not s.guard)
frame("a")
assert(not fight.active and not s.partner.combat and s.partner.fightXP==0)
s=start("base.barn_cat",80)
frame("leftshoulder")
assert(s.guard and s.commandWait>0)
frame("rightshoulder")
assert(not s.decoy and not s.pending)
skills.rush(s)
assert(not s.guard and s.resolve==3)
skills.rush(s)
assert(s.resolve==2)
s=start("base.barn_cat",100,2)
for _=1,60 do if s.enemy=="warn" then break end frame() end   -- (it may still be finishing a step)
assert(s.enemy=="warn")
local mark=s.mark
frame("rightshoulder")
assert(s.mark~=mark and s.free and s.clock>0.85)
s=start("base.cottontail",100,6)
s.resolve,s.cooldown,s.partner.fightStamina=1,0.7,2
frame("rightshoulder")
assert(s.resolve==2 and s.guard and s.cooldown==0 and s.partner.fightStamina>=4)
s.evade,s.phase,s.wait=0.1,"recover",1
skills.rush(s)
assert(s.wait==0 and s.guard)
s=start("base.red_fox",80,2)
for _=1,60 do if s.enemy=="warn" then break end frame() end   -- (it may still be finishing a step)
frame("rightshoulder")
assert(s.ambush and s.enemy=="warn")
skills.hit(s)
assert(s.hp==1 and not s.ambush)
s=start("base.red_fox",80,0)
frame("rightshoulder")
skills.hit(s)
assert(s.hp==2)
s=start("base.rescue_raccoon",100,6)
assert(s.guard)
s.resolve=2
for _=1,60 do if s.enemy=="warn" then break end frame() end
s.resolve=2
frame("rightshoulder")
assert(s.enemy=="rest" and not s.mark and s.resolve==3 and s.clock>2)
print("PASS commands, cooldown, instant recall, hearts, timing and upgraded skills")

-- Walk up to the two other home patches and check the warning and rush.
for region,pattern in pairs({north_woods="bold",marsh="quick"}) do
  fight.stop(false)
  wild.restore()
  pets.loadData({["base.barn_cat"]={tame=true,bell="base.barn_cat"}},1)
  player.x,player.y=map.entryOf(region)
  wild.update(0,region,player,1)
  local rival
  for _,a in ipairs(wild.list) do if a.pattern==pattern then rival=a end end
  assert(rival,region)
  player.x,player.y=rival.x,rival.y
  pets.update(0,12,player,true)
  local target={}
  input.gamepadpressed("b")
  assert(fight.controls(player,target,input))
  input.endFrame()
  local battle=fight.active
  local spec=require("data.encounter").patterns[pattern]
  assert(battle.rival==spec and target.note==spec.hint and battle.hp==spec.stamina)
  fight.update(0.05,player)
  assert(battle.enemy=="warn" and battle.clock==spec.warning)
  for i=1,30 do
    fight.update(0.05,player)
    if battle.enemy=="rush" then break end
  end
  assert(battle.enemy=="rush" and battle.steps==spec.steps)
end
print("PASS quick and bold raccoon patterns")

-- An ending grants the finishing partner practice even after switching bells.
for _,outcome in ipairs({"nap","caught","escape"}) do
  local battle=start("base.barn_cat",100,1)
  for i=1,180 do
    frame()
    if not fight.active then break end
  end
  assert(battle.wild.tired)
  assert(pets.ring(battle.partner))
  wild.resolve(battle.wild,outcome)
  assert(battle.partner.fightXP==2 and wild.reward:find("Sidestep"))
  local history=require("src.catching").saveData()
  pets.loadData(pets.saveData(),1)
  require("src.catching").loadData(history)
  wild.update(0,"north_woods",player,1)
  assert(#wild.list==3 and pets.get("base.barn_cat").fightXP==2)
end
print("PASS equal rewards, recall before resolution and saved patch history")
