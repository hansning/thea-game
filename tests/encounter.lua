-- Play the day-one trail on the actual map with ordinary button events.
love={math={random=math.random},graphics={}}
love.keyboard={isDown=function() return false end}
love.joystick={getJoysticks=function() return {} end}
local pets=require("src.critters")
local wild=require("src.wildlife")
local fight=require("src.encounter")
local player=require("src.player")
local input=require("src.input")
local map=require("src.map")
local catching=require("src.catching")
local save=require("src.save")
local files={}
love.filesystem={
  write=function(k,v) files[k]=v; return true end,
  read=function(k) return files[k] end,
  getInfo=function(k) return files[k]~=nil end,
}
-- Continue starts back at the farmhouse. Only completed outcomes persist.
local function reload(day)
  assert(save.write({day=day, animals=pets.saveData(), catching=catching.saveData()}))
  local data=assert(save.load())
  fight.stop(false)
  pets.loadData(data.animals,data.day)
  catching.loadData(data.catching)
  assert(not fight.active and #wild.list==0)
end

local region="north_woods"
local cat, raccoon, result
local function frame(key,dx,dy)
  if key == "b" or key == "a" then input.gamepadpressed(key) elseif key then input.keypressed(key) end
  dx,dy=dx or 0,dy or 0
  if not fight.dodge(0.05,player,dx,dy,input) then player.update(0.05,dx,dy) end
  local target={}
  fight.controls(player,target,input)
  wild.update(0.05,region,player,1)
  pets.update(0.05,12,player,true)
  result=fight.update(0.05,player) or result
  input.endFrame()
  return target
end
local function start(button)
  result=nil
  wild.restore() -- independent test farm
  pets.reset()
  pets.newDay(1)
  pets.place="outside"
  cat=pets.get("base.barn_cat")
  player.x,player.y=map.entryOf(region)
  frame()
  raccoon=wild.list[2]
  for i=1,100 do
    local target=frame(nil,1,0)
    assert(not fight.active)
    if target.bHint=="Engage" then break end
  end
  frame(button or "x")
  assert(fight.active and fight.active.wild==raccoon)
end
start()
local s=fight.active
local seen={}
for i=1,220 do
  frame()
  seen[s.phase]=true
  if not fight.active then break end
end
print("Outcome",result,s.hp,s.resolve)
assert(seen.crouch and seen.dash and seen.recover)
assert(raccoon.tired and s.hp==0 and not cat.combat)
frame("x")
assert(not fight.active)
for i=1,165 do frame() end
assert(not raccoon.tired and raccoon.escaping)
local function weaken()
  start()
  for i=1,220 do
    frame()
    if not fight.active then break end
  end
  assert(raccoon.tired)
  assert(frame().label == "Lasso")
end

-- A late dodge still counts while stepping back into lasso range.
weaken()
do
  local x,y = player.x,player.y
  player.x,player.y = raccoon.x-100,raccoon.y
  for i=1,24 do frame(i%6==0 and "b" or nil) end
  player.x,player.y = x,y
  frame("b")
  frame("b")
  assert(raccoon.tired and not raccoon.confirm, "late dodges outside reach bypassed the quiet second")
end

weaken()
-- Dodging on after the win must not knock the raccoon out.
for i=1,60 do
  frame(i%8==0 and "b" or nil)
  assert(not raccoon.confirm and not raccoon.sleeping)
end
weaken()
for i=1,21 do assert(not frame().bHint or not raccoon.settle or raccoon.settle==0) end
assert(frame().bHint=="Knock out?")
frame("b")
assert(raccoon.confirm and raccoon.tired)
frame("b")
assert(raccoon.sleeping and not raccoon.tired)
frame("x")
assert(not fight.active)

reload(1)
wild.update(0,region,player,1)
for _,a in ipairs(wild.list) do assert(a.patch~=raccoon.patch) end
assert(#wild.list==3)

-- X in a scuffle: a swing with the tool in hand stops a rush and tires the raccoon;
-- a clap only stops it. Then she needs a moment.
for _,tool in ipairs({ false, "base.shovel", "base.axe", "base.garden_fork", "base.broadfork" }) do
  local swings=0
  fight.swing=function() swings=swings+1 end
  fight.tool={ id="base.hands", name="Empty hands" }
  for _,t in ipairs(require("data.tools")) do if t.id==tool then fight.tool=t; assert(t.defence) end end
  start()
  for i=1,200 do
    s=assert(fight.active, "the fight ended before a rush")
    if s.enemy=="warn" then break end
    frame()
  end
  assert(s.enemy=="warn")
  player.x,player.y=s.wild.x+30,s.wild.y
  local hp,want=s.hp,tool and fight.tool.defence.tire or 0
  assert(frame().note, "X is offered")
  hp=s.hp
  frame("c")
  assert(swings==1 and s.enemy=="rest" and s.swingWait>4)
  assert(hp-s.hp==want or hp-s.hp==want+1, "tires it by "..want)      -- (+1: the cat may land one too)
  s.enemy,s.clock,s.mark="warn",5,{x=player.x,y=player.y}
  frame("c")
  assert(swings==1, "not again straight away")
  fight.stop(false)
end
fight.swing,fight.tool=nil,nil

-- A save during a pounce keeps the energy spent but releases both animals.
start()
for i=1,100 do
  frame()
  if fight.active.phase=="dash" then break end
end
assert(fight.active.phase=="dash")
local spent=cat.fightStamina
reload(1)
assert(not cat.combat and not raccoon.combat)
assert(math.abs(pets.get(cat.id).fightStamina-spent)<0.0001)
weaken()
frame("a")
assert(raccoon.throw)
reload(1)
assert(not pets.get("base.rescue_raccoon"))
wild.update(0,region,player,1)
assert(#wild.list==4 and not wild.list[2].throw)

weaken()
local x,y=player.x,player.y
player.x,player.y=raccoon.x-100,raccoon.y
frame("z")
assert(not raccoon.throw)
player.x,player.y=x,y
frame("z")
assert(raccoon.throw)
player.x,player.y=raccoon.x-100,raccoon.y
for i=1,9 do frame() end
assert(raccoon.tired and not raccoon.throw and not pets.get("base.rescue_raccoon"))
player.x,player.y=x,y
frame("a")
for i=1,9 do frame() end
local resident=assert(pets.get("base.rescue_raccoon"))
assert(resident.resident and not resident.tame and not pets.ring(resident))
assert(not pets.adoptRaccoon())
local history=catching.saveData()
assert(not history.crate and not require("src.raccoon").inCrate)
reload(1)
wild.update(0,region,player,1)
for _,a in ipairs(wild.list) do assert(a.patch ~= raccoon.patch) end
wild.update(0,region,player,2)
assert(#wild.list==4)
resident=pets.get("base.rescue_raccoon")
assert(pets.feed(resident)=="closer" and pets.feed(resident)=="fed")
reload(1)
resident=pets.get("base.rescue_raccoon")
assert(pets.feed(resident)=="fed" and resident.trust==1)
pets.newDay(2)
assert(pets.feed(resident)=="closer")
pets.newDay(3)
assert(pets.feed(resident)=="tamed" and pets.ring(resident))
reload(3)
resident=pets.get("base.rescue_raccoon")
assert(#pets.list==4 and resident.tame and pets.petMode(resident)=="follow")
assert(pets.ring(resident))
reload(3)
assert(pets.bell==false and pets.petMode(pets.get(resident.id))=="wander")
print("Passed escape, confirmed nap, missed throw, capture, save, care and bell")
start()
frame("z")
assert(not fight.active and not raccoon.combat and not cat.combat)
start()
local x=player.x
frame("x",-1,0)
assert(player.x<x-6 and fight.active.cooldown>0)
frame("z")
start()
pets.ring(cat)
frame()
assert(not fight.active)
start()
-- A miss spends the last pounce and ends the fight. Ringing the bell
-- cannot refill the cat's stamina.
local low = fight.active
cat.fightStamina=2
for i=1,60 do
  frame()
  if low.phase=="dash" then break end
end
assert(low.phase=="dash")
raccoon.x=raccoon.x+90
for i=1,6 do frame() end
assert(low.hp==3 and not fight.active and cat.fightStamina<2)
pets.ring(cat)
pets.ring(cat)
assert(cat.fightStamina<2)
start()
-- An active dodge avoids a telegraphed rush even at point-blank range.
local rush=fight.active
player.x,player.y=raccoon.x,raccoon.y
rush.enemy,rush.steps,rush.mark="rush",0,{x=player.x,y=player.y}
raccoon.goal=nil
frame("x",1,0)
assert(rush.resolve==3 and rush.hit)
frame("z")
start("b")
frame("a")
assert(not fight.active)
start()
region="marsh"
frame()
assert(not fight.active and not cat.combat)
print("Passed engage, automatic attacks, tired stop, recall, dodge, bell and travel")

-- Walk in each place, interrupt a warning or pursuit, then return after loading.
for _,name in ipairs({"north_woods","marsh","cedar_hollow","sandbar"}) do
  player.x,player.y=map.entryOf(name)
  wild.update(0,name,player,1)
  local first=assert(wild.list[1])
  local count=#wild.list
  for i=1,12 do
    input.press("right")
    player.update(0.05,input.getMove())
    input.endFrame()
    wild.update(0.05,name,player,1)
  end
  player.x,player.y=first.home.x,first.home.y
  local expected=first.spec.territorial and "chase" or "alert"
  for i=1,50 do
    wild.update(0.05,name,player,1)
    if first.state==expected then break end
  end
  assert(first.state==expected,name)
  reload(1)
  player.x,player.y=map.entryOf(name)
  wild.update(0,name,player,1)
  assert(#wild.list==count and wild.list[1].patch==first.patch)
  assert(wild.list[1].state=="idle" and not wild.list[1].lastSeen)
end
print("Passed four wild places and reload during alerts and goose pursuit")
