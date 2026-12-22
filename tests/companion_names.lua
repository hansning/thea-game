-- Real menu actions and save serialization, with the two save slots in memory.
local files={}
love={math={random=math.random},graphics={}}
local pets=require("src.critters")
local pause=require("src.pause")
local input=require("src.input")
local save=require("src.save")
local names=require("src.companion_names")
love.filesystem={
  write=function(k,v) files[k]=v;return true end,
  read=function(k) return files[k] end,
  getInfo=function(k) return files[k]~=nil end,
}
files["thea-slot1.sav"]='return {version=4,count=1,day=3,animals={["base.barn_cat"]={bond=80,fightXP=12,bell="base.barn_cat"}}}\n-- end of save\n'
local old=assert(save.load())
assert(files["thea-backup-v4.sav"]==files["thea-slot1.sav"])
pets.loadData(old.animals,old.day)
local cat=pets.get("base.barn_cat")
assert(cat.nickname==nil)
local state={menu="pause",menuIndex=5}
local function press(key,keyboard)
  if keyboard then input.keypressed(key,state.naming) else input.gamepadpressed(key) end
  pause.update(state,input,{},0.05)
  input.endFrame()
end
press("a")
press("dpdown")
press("rightshoulder")
assert(not state.naming,"wild visitors keep their species label")
press("dpup")
press("rightshoulder")
press("dpright")
press("a")
press("dpleft")
press("a")
press("dpdown")
press("a")
press("leftshoulder")
assert(state.naming.text=="Ba")
press("rightshoulder")
assert(cat.nickname=="Ba" and state.bellIndex==1 and pets.bell==cat.id)
press("rightshoulder")
names.type(state.naming,"dger")
press("b")
assert(cat.nickname=="Ba" and not state.naming)
press("e",true)
press("backspace",true)
press("backspace",true)
for ch in ("Zax"):gmatch(".") do
  press(ch:lower(),true)
  names.type(state.naming,ch)
end
names.type(state.naming," É")
press("backspace",true)
assert(state.naming.text=="Zax ")
names.type(state.naming,"Été")
press("return",true)
assert(cat.nickname=="Zax Été" and cat.def.name=="Barn cat")
assert(save.write({day=3,animals=pets.saveData()}))
local loaded=assert(save.load())
pets.loadData(loaded.animals,loaded.day)
cat=pets.get(cat.id)
assert(cat.nickname=="Zax Été" and cat.bond==80 and cat.fightXP==12 and pets.bell==cat.id)
press("rightshoulder")
press("dpup")
press("dpright")
press("a")
press("dpright")
press("a")
assert(not state.naming and not cat.nickname)
assert(names.clean("  Lily  Rose  ")=="Lily Rose" and names.clean(" -- ")==nil)
assert(names.clean("ÉÉÉÉÉÉÉÉÉÉÉÉÉ")=="ÉÉÉÉÉÉÉÉÉÉÉÉ")
assert(names.clean("O'Malley-2")=="O'Malley-2")
assert(pets.adoptRaccoon())
local resident=pets.get("base.rescue_raccoon")
resident.tame=true
state.bellIndex=#pets.list
press("rightshoulder")
names.type(state.naming,"Pip")
press("rightshoulder")
pets.loadData(pets.saveData(),3)
assert(pets.get(resident.id).nickname=="Pip" and not pets.get(cat.id).nickname)
print("PASS name, rename, cancel, reset, accents, controls, legacy saves and individual companions")
