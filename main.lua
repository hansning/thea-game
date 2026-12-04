-- main.lua: where the game starts. LÖVE calls these love.* functions for us:
--   love.load once at start, then love.update and love.draw every frame.
--
-- The game world is drawn at 240x240 and scaled up 3 times to fill the
-- 720x720 screen. That keeps pixel art crisp and the handheld's work small.

local input = require("src.input")
local map = require("src.map")
local farm = require("src.farm")
local player = require("src.player")
local raccoon = require("src.raccoon")

local SCALE = 3
local REACH = 20          -- how close Thea must be to the plot to plant or harvest
local showFps = false
local hudFont
local message = ""        -- a short hint shown at the bottom of the screen
local messageTimer = 0

local function say(text)
  message = text
  messageTimer = 3
end

function love.load()
  love.graphics.setDefaultFilter("nearest", "nearest")   -- crisp pixels, no blur
  hudFont = love.graphics.newFont(24)
  local px, py = map.findPlot()
  farm.addPlot(px, py)
  say("Walk to the dark plot and press A to plant a carrot")
end

-- What happens when the player presses A. The order matters:
-- shooing a raccoon comes first, then harvesting, then planting.
local function pressA()
  if raccoon.canBeShooed(player) then
    raccoon.startle()
    say("Shoo! The raccoon ran off. It will be back...")
    return
  end
  local plot = farm.plots[1]
  if player.distanceTo(plot.x, plot.y) > REACH then return end

  if farm.isReady(plot) then
    farm.apply({ type = "harvest", plot = 1, by = "p1" })
    say("You harvested a carrot!")
  elseif not plot.crop then
    farm.apply({ type = "plant", plot = 1, crop = "base.carrot", by = "p1" })
    say("Planted! Watch out for hungry raccoons.")
  end
end

function love.update(dt)
  dt = math.min(dt, 1 / 20)   -- avoid big jumps if the game stutters

  local dx, dy = input.getMove()
  player.update(dt, dx, dy)

  if input.wasPressed("a") then pressA() end
  if input.wasPressed("select") then showFps = not showFps end

  farm.update(dt)
  raccoon.update(dt)
  if raccoon.justAte then
    raccoon.justAte = false
    say("Oh no, the raccoon ate your carrot. Plant another!")
  end

  messageTimer = messageTimer - dt
  input.endFrame()
end

function love.draw()
  -- World, drawn small then scaled up
  love.graphics.push()
  love.graphics.scale(SCALE, SCALE)
  map.draw()
  farm.draw()
  raccoon.draw()
  player.draw()
  love.graphics.pop()

  -- On-screen text, drawn at full size so it stays sharp
  love.graphics.setFont(hudFont)
  love.graphics.setColor(0, 0, 0, 0.5)
  love.graphics.rectangle("fill", 8, 8, 170, 36)
  love.graphics.setColor(1, 1, 1)
  love.graphics.print("Carrots: " .. farm.carrots, 16, 12)

  if messageTimer > 0 then
    love.graphics.setColor(0, 0, 0, 0.6)
    love.graphics.rectangle("fill", 0, 672, 720, 48)
    love.graphics.setColor(1, 1, 1)
    love.graphics.printf(message, 0, 682, 720, "center")
  end

  if showFps then
    love.graphics.setColor(1, 1, 0)
    love.graphics.print("FPS " .. love.timer.getFPS(), 600, 12)
  end
end

-- Pass button presses to the input module
function love.keypressed(key)
  if key == "escape" then love.event.quit() end   -- PC only: Esc to quit
  input.keypressed(key)
end

function love.gamepadpressed(_, button)
  input.gamepadpressed(button)
end
