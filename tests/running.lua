local held = false
local stick = {leftx=0,lefty=0}
local pad = {getGamepadAxis=function(_,axis) return stick[axis] end,
  isGamepad=function() return true end,
  isGamepadDown=function(_,key) return key=="y" and held end}
love = {graphics={},math={random=math.random},keyboard={isDown=function() return false end},
  joystick={getJoysticks=function() return {pad} end}}
local input, player = require("src.input"), require("src.player")
local journal, hud = require("src.journal"), require("src.hud")
local stats, testing = require("src.stats"), require("data.testing")
testing.on = false
require("data.farming").runEnergyPerSecond = 1     -- (free in the game since 2026-12-25; the rule still works)
stats.newGame()
local map = require("src.map")
map.isSolid = function() return false end
map.heightAt = function() return 0 end
map.stepAt = function() return 0 end
local function stride(phone, energy)
  player.x,player.y,player.energy = 300,300,energy
  for i=1,30 do player.update(1/30,1,0,phone and 1 or input.getRun()) end
  return player.x-300
end
assert(math.abs(stride(true,10)-144)<0.001 and math.abs(player.energy-9)<0.001)
held=true
assert(math.abs(stride(false,10)-144)<0.001 and math.abs(player.energy-9)<0.001)
assert(stride(false,0)==90 and player.tooTired)
testing.on,testing.freeEnergy=true,true
assert(math.abs(stride(false,0)-144)<0.001 and player.energy==0)
testing.on=false
held=false

-- The stick alone goes from a stroll to a walk to a run, never slowing as it's pushed.
local function push(x,y)
  stick.leftx,stick.lefty=x,y or 0
  player.x,player.y,player.energy=300,300,10
  for i=1,30 do local dx,dy=input.getMove(); player.update(1/30,dx,dy,input.getRun()) end
  return math.sqrt((player.x-300)^2+(player.y-300)^2)
end
assert(push(0.2)==0)
assert(push(0.4)>40 and push(0.4)<70 and player.energy==10)
assert(math.abs(push(0.65)-90)<0.001 and player.energy==10 and not player.running)
local jog=push(0.75)
assert(jog>90 and jog<144 and player.energy>9 and player.energy<10 and not player.running)
assert(math.abs(push(0.95)-144)<0.001 and math.abs(player.energy-9)<0.001 and player.running)
assert(math.abs(push(0.7,0.7)-144)<0.001)     -- a slant runs just as fast
local last=0
for i=0,20 do local d=push(i/20); assert(d>=last-0.001); last=d end
-- Out of energy: she walks, and the note goes away again
stick.leftx,player.energy=1,0
for i=1,90 do local dx,dy=input.getMove(); player.update(1/30,dx,dy,input.getRun()) end
assert(not player.tooTired and not player.running)
stick.leftx=0

-- A held finger: further and longer both mean faster; right beside her is a walk.
local touch=require("src.touch")
assert(touch.runFor(60,10)==0 and touch.runFor(300,0.3)==1)
assert(touch.runFor(150,0.3)<touch.runFor(220,0.3) and touch.runFor(150,0.3)<touch.runFor(150,1))
assert(touch.runFor(150,2)==1)
input.gamepadaxis("triggerright",1)
assert(input.wasPressed("speed") and not input.wasPressed("zoom"))
input.endFrame()
input.gamepadaxis("triggerright",1)
assert(not input.wasPressed("speed"))
input.keypressed("v")
assert(input.wasPressed("speed"))
input.endFrame()

-- A run press consumed outside the journal cannot confirm a reset.
hud.font={getHeight=function() return 20 end}
local resets=0
local state,ctx={journalPage=5},{onNewFarm=function() resets=resets+1 end}
input.gamepadpressed("y")
input.endFrame()
for i=1,40 do journal.update(state,input,ctx); input.endFrame() end
assert(resets==0)
for i=1,2 do
  input.gamepadpressed("y")
  journal.update(state,input,ctx)
  input.endFrame()
  assert(resets==i-1)
end
