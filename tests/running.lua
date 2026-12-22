local held = false
local pad = {isGamepad=function() return true end,
  isGamepadDown=function(_,key) return key=="y" and held end}
love = {graphics={},math={random=math.random},keyboard={isDown=function() return false end},
  joystick={getJoysticks=function() return {pad} end}}
local input, player = require("src.input"), require("src.player")
local journal, hud = require("src.journal"), require("src.hud")
local stats, testing = require("src.stats"), require("data.testing")
testing.on = false
stats.newGame()
local map = require("src.map")
map.isSolid = function() return false end
map.heightAt = function() return 0 end
map.stepAt = function() return 0 end
local function stride(phone, energy)
  player.x,player.y,player.energy = 300,300,energy
  for i=1,30 do player.update(1/30,1,0,phone or input.isDown("run")) end
  return player.x-300
end
assert(math.abs(stride(true,10)-144)<0.001 and math.abs(player.energy-9)<0.001)
held=true
assert(math.abs(stride(false,10)-144)<0.001 and math.abs(player.energy-9)<0.001)
assert(stride(false,0)==90 and player.tooTired)
testing.on,testing.freeEnergy=true,true
assert(math.abs(stride(false,0)-144)<0.001 and player.energy==0)
testing.on=false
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
