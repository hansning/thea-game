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
local camera = require("src.camera")
local tools = require("data.tools")
local farming = require("data.farming")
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
local toolIndex = 1       -- which tool in data/tools.lua Thea is holding
local water = farming.canCapacity   -- how much is in the watering can

local function currentTool() return tools[toolIndex] end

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
  farm.setup()
  say("Face the field and press A to loosen it. L / R switch tools.")
end

-- Work out what the A button would do right now, so we can show it
-- on screen before the player presses anything.
-- Order matters: a raccoon nearby comes first, then the well, then the field.
local function findTarget()
  if raccoon.inReach(player) then
    return { kind = "raccoon", label = "Shoo" }
  end
  local tool = currentTool()
  local fc, fr = player.facingTile()

  if map.letter(fc, fr) == "w" then
    local t = { kind = "well", col = fc, row = fr }
    if tool.id ~= "base.watering_can" then t.note = "The well: switch to the can to fill it"
    elseif water >= farming.canCapacity then t.note = "The can is full"
    else t.label = "Fill" end
    return t
  end

  -- Generous: the plot she faces, or else the one she's standing on
  local plot = farm.plotAt(fc, fr) or farm.plotAt(player.feetTile())
  if not plot then return { kind = "none", col = fc, row = fr } end

  local t = { kind = "plot", plot = plot, col = plot.col, row = plot.row }
  if farm.isReady(plot) then
    t.label, t.action = "Pick", "harvest"            -- any tool can pick
  elseif tool.id == "base.broadfork" then
    if plot.soil == "hard" then t.label, t.action = tool.verb, "loosen"
    elseif plot.soil == "loose" then t.note = "Loosened! Now the rake"
    else t.note = "Already a bed" end
  elseif tool.id == "base.rake" then
    if plot.soil == "loose" then t.label, t.action = tool.verb, "rake"
    elseif plot.soil == "hard" then t.note = "Too hard: broadfork first"
    else t.note = "Already raked" end
  elseif tool.id == "base.carrot_seeds" then
    if plot.soil == "bed" and not plot.crop then t.label, t.action = tool.verb, "plant"
    elseif plot.crop then t.note = plot.wet > 0 and "Growing..." or "Thirsty! Use the can"
    else t.note = "Loosen and rake it first" end
  elseif tool.id == "base.watering_can" then
    if plot.soil ~= "bed" then t.note = "Water a raked bed"
    elseif water <= 0 then t.note = "The can is empty: fill it at the well"
    else t.label, t.action = tool.verb, "water" end
  end
  return t
end

-- What each farm action looks like: Thea's pose and the little burst of pixels
local function playActionEffect(action, plot, tool)
  if action == "loosen" then
    player.startAction("reach", tool.icon); effects.clods(plot.x, plot.y + 4)
  elseif action == "rake" then
    player.startAction("reach", tool.icon); effects.dust(plot.x, plot.y + 6)
  elseif action == "plant" then
    player.startAction("crouch", tool.icon); effects.dust(plot.x, plot.y + 4); effects.sparkle(plot.x, plot.y - 4)
  elseif action == "water" then
    player.startAction("reach", tool.icon); effects.water(plot.x, plot.y)
  elseif action == "harvest" then
    player.startAction("crouch"); effects.pickUp(plot.x, plot.y); effects.sparkle(plot.x, plot.y - 10)
  end
end

local MESSAGES = {
  loosen = "The broadfork opens the soil without turning it over.",
  rake = "Smooth and level: ready for seeds.",
  plant = "Planted! Water it so it can grow.",
  water = "Ahh. Crops grow while the soil is wet.",
  harvest = "You picked a carrot! The bed is ready for the next one.",
}

-- A button: shoo, fill, or use the current tool on the field
local function pressA()
  if player.isBusy() then return end
  if target.kind == "raccoon" then
    player.faceToward(raccoon.x, raccoon.y)
    player.startAction("reach")
    local fx, fy = player.facingVector()
    effects.whoosh(player.x + fx * 10, player.y - 14 + fy * 6, fx, fy)
    raccoon.startle("shoo", player.x)
    say("Shoo! The raccoon ran off. It will be back...")
  elseif target.kind == "well" and target.label then
    water = farming.canCapacity
    player.startAction("reach", currentTool().icon)
    effects.splash((target.col - 0.5) * map.TILE, (target.row - 0.8) * map.TILE)
    say("The can is full of cool well water.")
  elseif target.kind == "plot" and target.action then
    local tool = currentTool()
    local plot = target.plot
    local action = { type = target.action, plot = plot.id, crop = tool.crop, by = "p1" }
    if farm.apply(action) then
      if action.type == "water" then water = water - 1 end
      playActionEffect(action.type, plot, tool)
      say(MESSAGES[action.type])
    end
  end
end

-- L and R: switch tools
local function switchTool(step)
  toolIndex = (toolIndex - 1 + step) % #tools + 1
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
  if input.wasPressed("l") then switchTool(-1) end
  if input.wasPressed("r") then switchTool(1) end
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
  elseif target.kind == "plot" or target.kind == "well" then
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

-- The well stands on its tile; its picture is taller than the tile
local wellTile = map.find("w")[1]
local function drawWell()
  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(sprites.wellImage, (wellTile.col - 1) * map.TILE, wellTile.row * map.TILE - 40)
end

-- The tool bar in the top right: every tool, the one in hand outlined.
-- The can shows how much water is left.
local function drawToolbar()
  local size, gap = 44, 6
  local x0 = 720 - 12 - #tools * (size + gap) + gap
  for i, tool in ipairs(tools) do
    local x, y = x0 + (i - 1) * (size + gap), 10
    local selected = i == toolIndex
    love.graphics.setColor(palette.get("ink", 0.75))
    love.graphics.rectangle("fill", x, y, size, size, 6)
    if selected then
      love.graphics.setColor(palette.get("wheat_light"))
      love.graphics.setLineWidth(3)
      love.graphics.rectangle("line", x - 1, y - 1, size + 2, size + 2, 7)
    end
    love.graphics.setColor(1, 1, 1, selected and 1 or 0.6)
    love.graphics.draw(sprites.toolsImage, sprites.tools[tool.icon], x + 6, y + 6, 0, 2, 2)
    if tool.id == "base.watering_can" then
      local w = math.floor((size - 8) * water / farming.canCapacity)
      love.graphics.setColor(palette.get("ink"))
      love.graphics.rectangle("fill", x + 4, y + size - 7, size - 8, 4)
      love.graphics.setColor(palette.get("lake_light"))
      love.graphics.rectangle("fill", x + 4, y + size - 7, w, 4)
    end
  end
  -- the name of the tool in hand, under the bar, with L and R reminders
  love.graphics.setFont(smallFont)
  local label = "L  " .. currentTool().name .. "  R"
  local w = smallFont:getWidth(label) + 16
  love.graphics.setColor(palette.get("ink", 0.75))
  love.graphics.rectangle("fill", 720 - 12 - w, 62, w, 28, 6)
  love.graphics.setColor(palette.get("cream"))
  love.graphics.print(label, 720 - 12 - w + 8, 64)
end

function love.draw()
  -- 1. Draw the world onto the small canvas, shifted so the camera's view shows
  camera.follow(player.x, player.y, BASE, BASE, map.width, map.height)
  love.graphics.setCanvas(canvas)
  love.graphics.clear(palette.get("ink"))
  love.graphics.push()
  love.graphics.translate(-camera.x, -camera.y)
  map.draw(camera.x, camera.y, BASE, BASE, farm.tileName)
  farm.draw()
  -- Whoever is lower on the screen is "closer", so draw them last (on top)
  local things = {
    { y = player.y, draw = player.draw },
    { y = raccoon.y, draw = raccoon.draw },
    { y = wellTile.row * map.TILE - 3, draw = drawWell },
  }
  table.sort(things, function(a, b) return a.y < b.y end)
  for _, thing in ipairs(things) do thing.draw() end
  effects.draw()
  drawCursor()   -- on top of everything, so it's never hidden behind Thea
  love.graphics.pop()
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

  drawToolbar()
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
    love.graphics.print("FPS " .. love.timer.getFPS(), 16, 50)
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
