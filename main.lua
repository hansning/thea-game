-- main.lua: where the game starts. LÖVE calls these love.* functions for us:
--   love.load once at start, then love.update and love.draw every frame.
--
-- The game world is drawn on a small 360x360 "canvas" (an off-screen picture),
-- then that picture is scaled up 2 times to fill the 720x720 screen.
-- Scaling with "nearest" keeps every pixel a sharp 2x2 square, never blurry.

local input = require("src.input")
local map = require("src.map")
local farm = require("src.farm")
local player = require("src.player")
local raccoon = require("src.raccoon")
local effects = require("src.effects")
local palette = require("data.palette")
local sprites = require("src.sprites")

local BASE = 360          -- the game world is 360x360 pixels
local SCALE = 2           -- 360 x 2 = 720, the handheld's screen
local showFps = false
local hudFont, smallFont
local canvas              -- the 360x360 picture we draw the world on
local message = ""        -- a short line shown at the bottom of the screen
local messageTimer = 0
local target = {}         -- what A would do right now (worked out every frame)

local function say(text)
  message = text
  messageTimer = 3
end

function love.load()
  love.graphics.setDefaultFilter("nearest", "nearest")   -- crisp pixels, no blur
  sprites.load()
  canvas = love.graphics.newCanvas(BASE, BASE)
  hudFont = love.graphics.newFont(24)
  smallFont = love.graphics.newFont(20)
  local px, py = map.findPlot()
  farm.addPlot(px, py)
  say("Walk up to the dark plot. The box shows where you'll plant.")
end

-- The plot's tile, as column and row
local function plotTile(plot)
  return math.floor(plot.x / map.TILE) + 1, math.floor(plot.y / map.TILE) + 1
end

-- Work out what the A button would do right now, so we can show it
-- on screen before the player presses anything.
-- Order matters: a raccoon nearby comes first, then the plot.
local function findTarget()
  if raccoon.inReach(player) then
    return { kind = "raccoon", label = "Shoo", canSweep = true }
  end
  local plot = farm.plots[1]
  local pc, pr = plotTile(plot)
  local fc, fr = player.facingTile()
  local uc, ur = player.feetTile()
  -- Generous: the plot counts if she is facing it OR standing on it
  if (fc == pc and fr == pr) or (uc == pc and ur == pr) then
    local t = { kind = "plot", col = pc, row = pr }
    if farm.isReady(plot) then t.label = "Pick"
    elseif not plot.crop then t.label = "Plant"
    else t.label = nil; t.note = "Growing..." end
    return t
  end
  return { kind = "none", col = fc, row = fr }
end

-- A button: shoo, pick or plant
local function pressA()
  if player.isBusy() then return end
  if target.kind == "raccoon" then
    player.faceToward(raccoon.x, raccoon.y)
    player.startAction("reach")
    local fx, fy = player.facingVector()
    effects.whoosh(player.x + fx * 10, player.y - 14 + fy * 6, fx, fy)
    raccoon.startle("shoo", player.x)
    say("Shoo! The raccoon ran off. It will be back...")
  elseif target.kind == "plot" and target.label == "Pick" then
    player.startAction("crouch")
    local plot = farm.plots[1]
    farm.apply({ type = "harvest", plot = 1, by = "p1" })
    effects.pickUp(plot.x, plot.y)
    effects.sparkle(plot.x, plot.y - 10)
    say("You picked a carrot!")
  elseif target.kind == "plot" and target.label == "Plant" then
    player.startAction("crouch")
    local plot = farm.plots[1]
    farm.apply({ type = "plant", plot = 1, crop = "base.carrot", by = "p1" })
    effects.dust(plot.x, plot.y + 4)
    effects.sparkle(plot.x, plot.y - 4)
    say("Planted! Keep an eye out for hungry raccoons.")
  end
end

-- B button: a gentle sweep with the broom. It works anywhere (it's fun),
-- and if the raccoon is close it gets a fright and stays away longer.
local function pressB()
  if player.isBusy() then return end
  if raccoon.inReach(player) then player.faceToward(raccoon.x, raccoon.y) end
  player.startAction("sweep")
  local fx, fy = player.facingVector()
  effects.whoosh(player.x + fx * 12, player.y - 10 + fy * 8, fx, fy)
  if raccoon.inReach(player) then
    raccoon.startle("broom", player.x)
    say("Swish! The raccoon is seeing stars. It'll stay away longer.")
  end
end

function love.update(dt)
  dt = math.min(dt, 1 / 20)   -- avoid big jumps if the game stutters

  local dx, dy = input.getMove()
  if player.isBusy() then dx, dy = 0, 0 end   -- stand still while doing something
  player.update(dt, dx, dy)
  player.animate(dt, dx, dy)

  target = findTarget()
  if input.wasPressed("a") then pressA() end
  if input.wasPressed("b") then pressB() end
  if input.wasPressed("select") then showFps = not showFps end

  farm.update(dt)
  raccoon.update(dt)
  effects.update(dt)
  if raccoon.justAte then
    raccoon.justAte = false
    say("Oh no, the raccoon ate your carrot. Plant another!")
  end

  messageTimer = messageTimer - dt
  input.endFrame()
end

-- The cursor: four corner brackets around a tile (or around the raccoon).
-- Bright and gently pulsing when A will do something there, faint otherwise.
local function drawBrackets(x, y, w, h, colour, alpha)
  local L = 7   -- length of each bracket arm
  local function corners(ox, oy)
    love.graphics.rectangle("fill", x + ox, y + oy, L, 2)                  -- top left
    love.graphics.rectangle("fill", x + ox, y + oy, 2, L)
    love.graphics.rectangle("fill", x + w - L + ox, y + oy, L, 2)          -- top right
    love.graphics.rectangle("fill", x + w - 2 + ox, y + oy, 2, L)
    love.graphics.rectangle("fill", x + ox, y + h - 2 + oy, L, 2)          -- bottom left
    love.graphics.rectangle("fill", x + ox, y + h - L + oy, 2, L)
    love.graphics.rectangle("fill", x + w - L + ox, y + h - 2 + oy, L, 2)  -- bottom right
    love.graphics.rectangle("fill", x + w - 2 + ox, y + h - L + oy, 2, L)
  end
  love.graphics.setColor(palette.get("ink", alpha * 0.6))   -- a dark edge so it shows on any ground
  corners(1, 1)
  love.graphics.setColor(palette.get(colour, alpha))
  corners(0, 0)
end

local function drawCursor()
  local pulse = 1 + math.floor((love.timer.getTime() * 4) % 2)   -- 1 or 2 pixels out
  if target.kind == "raccoon" then
    local x, y = math.floor(raccoon.x), math.floor(raccoon.y)
    drawBrackets(x - 14 - pulse, y - 16 - pulse, 28 + pulse * 2, 26 + pulse * 2, "apple", 1)
  elseif target.kind == "plot" then
    local x, y = (target.col - 1) * map.TILE, (target.row - 1) * map.TILE
    local active = target.label ~= nil
    local p = active and pulse or 0
    drawBrackets(x - p, y - p, map.TILE + p * 2, map.TILE + p * 2, active and "cream" or "sand_light", active and 1 or 0.6)
  elseif target.col then
    local x, y = (target.col - 1) * map.TILE, (target.row - 1) * map.TILE
    drawBrackets(x, y, map.TILE, map.TILE, "cream", 0.35)
  end
end

-- A button hint like (A) Plant, drawn at full size near the bottom
local function drawButtonHint(x, y, letter, text, colour)
  love.graphics.setColor(palette.get("ink"))
  love.graphics.circle("fill", x + 16, y + 16, 17)
  love.graphics.setColor(palette.get(colour))
  love.graphics.circle("fill", x + 16, y + 16, 14)
  love.graphics.setColor(palette.get("ink"))
  love.graphics.setFont(smallFont)
  love.graphics.printf(letter, x, y + 5, 32, "center")
  love.graphics.setFont(hudFont)
  love.graphics.setColor(palette.get("ink", 0.75))
  local w = hudFont:getWidth(text) + 16
  love.graphics.rectangle("fill", x + 36, y + 1, w, 30, 6)
  love.graphics.setColor(palette.get("cream"))
  love.graphics.print(text, x + 44, y + 3)
  return x + 36 + w + 16   -- where the next hint can start
end

local function drawHints()
  local y = messageTimer > 0 and 628 or 672
  local x = 16
  if target.label then x = drawButtonHint(x, y, "A", target.label, "wheat_light") end
  if target.kind == "raccoon" then x = drawButtonHint(x, y, "B", "Sweep", "lake_light")
  elseif target.note then
    love.graphics.setColor(palette.get("ink", 0.75))
    love.graphics.rectangle("fill", x, y + 1, hudFont:getWidth(target.note) + 16, 30, 6)
    love.graphics.setColor(palette.get("cream"))
    love.graphics.print(target.note, x + 8, y + 3)
  end
end

function love.draw()
  -- 1. Draw the world onto the small canvas
  love.graphics.setCanvas(canvas)
  love.graphics.clear(palette.get("ink"))
  map.draw()
  farm.draw()
  -- Whoever is lower on the screen is "closer", so draw them last (on top)
  if raccoon.y > player.y then
    player.draw()
    raccoon.draw()
  else
    raccoon.draw()
    player.draw()
  end
  effects.draw()
  drawCursor()   -- on top of everything, so it's never hidden behind Thea
  love.graphics.setCanvas()

  -- 2. Draw the canvas onto the screen, twice as big
  love.graphics.setColor(1, 1, 1)   -- white = draw the canvas with its own colours
  love.graphics.draw(canvas, 0, 0, 0, SCALE, SCALE)

  -- On-screen text, drawn at full size so it stays sharp
  love.graphics.setFont(hudFont)
  love.graphics.setColor(palette.get("ink", 0.6))
  love.graphics.rectangle("fill", 8, 8, 170, 36)
  love.graphics.setColor(palette.get("cream"))
  love.graphics.print("Carrots: " .. farm.carrots, 16, 12)

  drawHints()

  if messageTimer > 0 then
    love.graphics.setFont(hudFont)
    love.graphics.setColor(palette.get("ink", 0.7))
    love.graphics.rectangle("fill", 0, 672, 720, 48)
    love.graphics.setColor(palette.get("cream"))
    love.graphics.printf(message, 0, 682, 720, "center")
  end

  if showFps then
    love.graphics.setFont(hudFont)
    love.graphics.setColor(palette.get("wheat_light"))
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
