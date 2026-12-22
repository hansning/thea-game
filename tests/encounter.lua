-- Play the day-one trail on the actual map with ordinary button events.
love={math={random=math.random},graphics={}}
local pets=require("src.critters")
local wild=require("src.wildlife")
local fight=require("src.encounter")
local player=require("src.player")
local input=require("src.input")
local map=require("src.map")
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
local catching=require("src.catching")
local saved,history=pets.saveData(),catching.saveData()
assert(not history.crate and not require("src.raccoon").inCrate)
pets.loadData(saved,1)
catching.loadData(history)
wild.update(0,region,player,1)
for _,a in ipairs(wild.list) do assert(a.patch ~= raccoon.patch) end
wild.update(0,region,player,2)
assert(#wild.list==4)
resident=pets.get("base.rescue_raccoon")
assert(pets.feed(resident)=="closer" and pets.feed(resident)=="fed")
pets.loadData(pets.saveData(),1)
resident=pets.get("base.rescue_raccoon")
assert(pets.feed(resident)=="fed" and resident.trust==1)
pets.newDay(2)
assert(pets.feed(resident)=="closer")
pets.newDay(3)
assert(pets.feed(resident)=="tamed" and pets.ring(resident))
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
