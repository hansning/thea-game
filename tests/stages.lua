-- Real save slots in memory and the same shoulder button as the handheld.
love = {math={random=math.random},graphics={}}
local files = {}
local pets = require("src.critters")
local stages = require("src.stages")
local save = require("src.save")
local fight = require("src.encounter")
local input = require("src.input")
local pause = require("src.pause")
local growth = require("src.growth")
local levels = require("data.companion_skills").levels

love.filesystem = {
  read=function(k) return files[k] end,
  write=function(k,v) files[k]=v; return true end,
  getInfo=function(k) return files[k]~=nil end,
}
local function ringLook(i)
  input.gamepadpressed("leftshoulder")
  pause.update({menu="pause",bellIndex=i},input,{},0.01)
  input.endFrame()
end

local function reload()
  assert(save.write{day=4,animals=pets.saveData()})
  local data = assert(save.load())
  assert(data.version==save.VERSION and data.version>=10)
  pets.loadData(data.animals,4)
end

pets.newDay(4)
pets.adoptRaccoon(true)
for i=1,4 do
  local a = pets.list[i]
  if not a.tame then
    -- Farm visitors already look young, so taming never shrinks them.
    assert(a.look==(not a.def.rescue and "young" or nil) and not a.stage and not stages.pet(a))
    a.trust = a.def.trustNeeded-1
    assert(pets.feed(a)=="tamed")
  end
  a.nickname = "Pip"
  local id = a.id
  if a.def.rescue then
    assert(a.look=="grown" and a.shiny)
  else
    assert(a.look=="young")
    a.fightXP = levels[4]
    assert(not stages.pet(a) and not stages.toggle(a))
    a.fightXP = levels[5]
    fight.active = {}
    assert(not stages.pet(a) and a.look=="young")
    fight.active = nil
    reload()
    a = pets.get(id)
    assert(a.look=="young" and stages.pet(a) and a.glow)
    assert(a.nickname=="Pip" and a.look=="grown")
  end
  a.fightXP,a.bond = levels[19],100
  assert(not stages.pet(a))
  a.fightXP,a.bond = levels[20],99
  assert(not stages.pet(a) and not stages.toggle(a))
  a.bond = 100
  a.combat = {}
  assert(not stages.pet(a))
  a.combat = nil
  assert(stages.pet(a) and a.stage=="grand" and a.look=="grown")
  assert(not stages.pet(a))
  local power = growth.capacity(a)
  fight.active = {}
  ringLook(i)
  assert(a.look=="grown")
  fight.active = nil
  for _,look in ipairs({"grand","grown","grand"}) do
    ringLook(i)
    reload()
    a = pets.get(id)
    assert(a.stage=="grand" and a.look==look and a.nickname=="Pip")
    assert(growth.capacity(a)==power and (not a.def.rescue or a.shiny))
  end
end

files = {["thea-slot1.sav"]=[=[return {version=9,count=1,day=3,animals={
  ["base.barn_cat"]={fightXP=66,bond=100,nickname="Pip"},
  ["base.red_fox"]={tame=true,fightXP=66,bond=80},
  ["base.rescue_raccoon"]={tame=true,shiny=true,fightXP=0}
}}
-- end of save
]=]}
local old = assert(save.load())
assert(files["thea-backup-v9.sav"]==files["thea-slot1.sav"])
pets.loadData(old.animals,old.day)
local cat = pets.get("base.barn_cat")
assert(cat.stage=="grand" and cat.look=="grown" and cat.nickname=="Pip")
assert(pets.get("base.red_fox").stage=="grown")
assert(pets.get("base.rescue_raccoon").look=="grown")
assert(stages.toggle(cat) and cat.look=="grand")
print("PASS four companions, thresholds, combat, bell, appearance, saves and v9 migration")

-- A packed Grand picture replaces the stand-in without changing the feet.
local sprites = require("src.sprites")
local sheets = require("data.painted").sheets
local count = 0
for _,def in pairs(sheets) do
  if def.companionLook then count=count+1 end
end
assert(count==9)
love.timer = {getTime=function() return 0 end}
love.graphics = {setColor=function() end,polygon=function() end}
local drawn
sprites.drawPainted = function(id,pose,time,x,y,flip,scale)
  drawn = {id=id,x=x,y=y,scale=scale}
  return true
end
local rabbit = pets.get("base.cottontail")
rabbit.tame,rabbit.x,rabbit.y = true,100,150
for look,scale in pairs({young=0.7,grown=1,grand=1.35}) do
  rabbit.look = look
  pets.drawOne(rabbit)
  assert(drawn.id=="base.cottontail_painted" and drawn.scale==scale)
  assert(drawn.x==100 and drawn.y==152)
end
local id = "base.cottontail_grand"
sprites.painted[id] = {def=sheets[id]}
rabbit.look = "grand"
pets.drawOne(rabbit)
assert(drawn.id==id and drawn.scale==1 and drawn.x==100 and drawn.y==152)
print("PASS stand-in scales, foot anchors and packed Grand sheet")
