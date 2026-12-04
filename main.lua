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
local day = require("src.day")
local hud = require("src.hud")
local weather = require("src.weather")
local tools = require("data.tools")
local farming = require("data.farming")
local palette = require("data.palette")
local sprites = require("src.sprites")

local BASE = 360          -- the game world is 360x360 pixels
local SCALE = 2           -- 360 x 2 = 720, the handheld's screen
local canvas              -- the 360x360 picture we draw the world on

-- Everything the HUD (src/hud.lua) needs to know, in one table
local state = {
  message = "", messageTimer = 0,   -- a short line shown above the tool bar
  target = {},                      -- what A would do right now (worked out every frame)
  toolIndex = 1,                    -- which tool in data/tools.lua Thea is holding
  water = farming.canCapacity,      -- how much is in the watering can
  showFps = false,
}

local insideAmount = 0    -- 0 = outdoors, 1 = fully inside the house (eases between)
local sleepTimer = nil    -- counts up while the screen fades out and back in for sleep
local SLEEP_FADE = 1.6
local later = {}          -- little effects waiting to happen (see wait below)

local function currentTool() return tools[state.toolIndex] end

local function say(text)
  state.message = text
  state.messageTimer = 3
end

-- Run fn after a short delay: used so clods fly when the fork hits the ground,
-- not the moment the button is pressed
local function wait(delay, fn)
  table.insert(later, { time = delay, fn = fn })
end

function love.load()
  love.graphics.setDefaultFilter("nearest", "nearest")   -- crisp pixels, no blur
  sprites.load()
  hud.load()
  canvas = love.graphics.newCanvas(BASE, BASE)
  player.energy = farming.energyMax
  farm.setup()
  say("Mow the tall grass with the scythe. L / R switch tools.")
end

-- How much energy an action takes (0 if it's free)
local function energyCost(action)
  return farming.energyCost[action] or 0
end

-- Work out what the A button would do right now, so we can show it
-- on screen before the player presses anything.
-- Order matters: a raccoon nearby comes first, then the bed and the well,
-- then the field.
local function findTarget()
  if raccoon.inReach(player) then
    return { kind = "raccoon", label = "Shoo" }
  end
  local tool = currentTool()
  local fc, fr = player.facingTile()
  local letter = map.letter(fc, fr)

  if letter == "B" then
    return { kind = "bed", col = fc, row = fr, label = "Sleep" }
  end

  if letter == "w" then
    local t = { kind = "well", col = fc, row = fr }
    if tool.id ~= "base.watering_can" then t.note = "The well: switch to the can to fill it"
    elseif state.water >= farming.canCapacity then t.note = "The can is full"
    else t.label = "Fill" end
    return t
  end

  -- Generous: the plot she faces, or else the one she's standing on
  local plot = farm.plotAt(fc, fr) or farm.plotAt(player.feetTile())
  if not plot then return { kind = "none", col = fc, row = fr } end

  local t = { kind = "plot", plot = plot, col = plot.col, row = plot.row }
  local soil = plot.soil
  if farm.isReady(plot) then
    t.label, t.action = "Pick x" .. farm.yield(plot), "harvest"   -- any tool can pick
    return t
  end
  if tool.action == "mow" then
    if soil == "fallow" and not plot.crop then t.action = "mow"
    elseif plot.crop then t.note = "Don't mow your crop!"
    else t.note = "Already short" end
  elseif tool.action == "loosen" then
    if (soil == "hard" or soil == "grass") and not plot.crop then t.action = "loosen"
    elseif soil == "fallow" then t.note = "Too tall: mow it first"
    elseif soil == "loose" then t.note = "Loosened! Now the rake"
    elseif plot.crop then t.note = "Something is growing here"
    else t.note = "Already a bed" end
  elseif tool.action == "rake" then
    if soil == "loose" and not plot.crop then t.action = "rake"
    elseif soil == "bed" then t.note = "Already raked"
    elseif plot.crop then t.note = "Something is growing here"
    else t.note = "Loosen it with the broadfork first" end
  elseif tool.action == "plant" then
    if not plot.crop then
      t.action = "plant"
      t.label = "Plant (" .. farm.yield(plot) .. " carrot" .. (farm.yield(plot) > 1 and "s" or "") .. ")"
    else t.note = plot.wet > 0 and "Growing..." or "Thirsty! Use the can" end
  elseif tool.action == "water" then
    if not (plot.crop or soil == "bed") then t.note = "Water a crop or a raked bed"
    elseif state.water <= 0 then t.note = "The can is empty: fill it at the well"
    else t.action = "water" end
  end
  if t.action then
    if player.energy < energyCost(t.action) then
      t.action, t.label = nil, nil
      t.note = "Too tired: rest in your bed"
    else
      t.label = t.label or tool.verb
    end
  end
  return t
end

-- What each farm action looks like: Thea's animation and a burst of pixels,
-- timed to when the tool touches the ground
local function playActionEffect(action, plot, tool)
  local x, y = plot.x, plot.y
  local fx = player.facingVector()
  player.startAction(action == "harvest" and "pick" or action, tool and tool.icon)
  if action == "mow" then
    wait(0.15, function() effects.clippings(x, y + 2, fx) end)
  elseif action == "loosen" then
    wait(0.4, function() effects.clods(x, y + 4) end)
    wait(0.6, function() effects.dust(x, y + 6) end)
  elseif action == "rake" then
    wait(0.1, function() effects.dust(x - 4, y + 6) end)
    wait(0.4, function() effects.dust(x + 4, y + 6) end)
  elseif action == "plant" then
    wait(0.2, function() effects.dust(x, y + 4); effects.sparkle(x, y - 4) end)
  elseif action == "water" then
    for i = 0, 5 do wait(0.15 + i * 0.08, function() effects.drip(x, y - 10) end) end
  elseif action == "harvest" then
    for i = 1, farm.lastPicked or 1 do
      wait((i - 1) * 0.12, function() effects.pickUp(x + (i - 2) * 6, y) end)
    end
    effects.sparkle(x, y - 10)
  end
end

local MESSAGES = {
  mow = "Swish! Mowed grass grows better than tall grass.",
  loosen = "The broadfork opens the soil without turning it over.",
  rake = "Smooth and level: the best bed for seeds.",
  water = "Ahh. Crops grow while the soil is wet.",
}

local function plantMessage(plot)
  local soilName = farming.soils[plot.soil].name
  return "Planted in " .. soilName .. ". Water it so it can grow."
end

-- Sleep: fade out, start a new morning, fade back in
local function goToSleep(why)
  if sleepTimer then return end
  sleepTimer = 0
  say(why)
end

-- How fast wet ground dries right now: the weather, and slower at night
local function dryRate()
  local night = day.hour >= farming.sunsetHour or day.hour < farming.dayStartHour
  return weather.today.dry * (night and farming.nightDrying or 1)
end

local function wakeUp()
  -- The night passes: crops in wet ground keep growing until it dries
  local hoursAsleep = 24 - day.hour + farming.dayStartHour
  farm.passTime(hoursAsleep * farming.secondsPerHour, weather.today.dry * farming.nightDrying)
  -- If the raccoon hadn't come yet, it helped itself while Thea slept
  local raided = raccoon.raidWhileAsleep()

  day.nextMorning()
  weather.setDay(day.number)
  raccoon.newDay(day.number)
  if weather.today.rain then farm.apply({ type = "rain", by = "weather" }) end
  player.energy = farming.energyMax
  player.x, player.y, player.facing = map.bedsideX, map.bedsideY, "down"
  player.action = nil
  if raided then
    say("Raccoon tracks! It ate a carrot in the night.")
    state.morningTip = weather.today.tip
  else
    say("Good morning! " .. (weather.today.tip or "A mild day for farming."))
  end
end

-- A button: shoo, sleep, fill, or use the current tool on the field
local function pressA()
  if player.isBusy() then return end
  local target = state.target
  if target.kind == "raccoon" then
    player.faceToward(raccoon.x, raccoon.y)
    player.startAction("shoo")
    local fx, fy = player.facingVector()
    effects.whoosh(player.x + fx * 10, player.y - 14 + fy * 6, fx, fy)
    raccoon.startle("shoo", player.x)
    say("Shoo! The raccoon ran home. It won't be back tonight.")
  elseif target.kind == "bed" then
    goToSleep("Time for a rest. Zzz...")
  elseif target.kind == "well" and target.label then
    state.water = farming.canCapacity
    player.startAction("fill", currentTool().icon)
    wait(0.2, function() effects.splash((target.col - 0.5) * map.TILE, (target.row - 0.8) * map.TILE) end)
    say("The can is full of cool well water.")
  elseif target.kind == "plot" and target.action then
    local tool = currentTool()
    local plot = target.plot
    local action = { type = target.action, plot = plot.id, crop = tool.crop, by = "p1" }
    local soilBefore = plot.soil
    if farm.apply(action) then
      player.energy = player.energy - energyCost(action.type)
      if action.type == "water" then state.water = state.water - 1 end
      playActionEffect(action.type, plot, action.type ~= "harvest" and tool or nil)
      if action.type == "plant" then say(plantMessage({ soil = soilBefore }))
      elseif action.type == "harvest" then
        local n = farm.lastPicked or 1
        say(n == 1 and "You picked a carrot!" or ("You picked " .. n .. " carrots!"))
      else say(MESSAGES[action.type]) end
    end
  end
end

-- L and R: switch tools
local function switchTool(step)
  state.toolIndex = (state.toolIndex - 1 + step) % #tools + 1
  say(currentTool().name)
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
    say("Swish! The raccoon is seeing stars. Off home it goes.")
  end
end

-- Is Thea standing inside the house?
local function isInside()
  return map.isInside(player.feetTile())
end

function love.update(dt)
  dt = math.min(dt, 1 / 20)   -- avoid big jumps if the game stutters

  -- While falling asleep, nothing else happens
  if sleepTimer then
    local before = sleepTimer
    sleepTimer = sleepTimer + dt
    if before < SLEEP_FADE / 2 and sleepTimer >= SLEEP_FADE / 2 then wakeUp() end
    if sleepTimer >= SLEEP_FADE then sleepTimer = nil end
    state.messageTimer = state.messageTimer - dt
    input.endFrame()
    return
  end

  local dx, dy = input.getMove()
  if player.isBusy() then dx, dy = 0, 0 end   -- stand still while doing something
  player.update(dt, dx, dy)
  player.animate(dt, dx, dy)

  -- Ease the zoom in when she steps indoors, and out again when she leaves
  local goal = isInside() and 1 or 0
  local step = dt * 3
  if insideAmount < goal then insideAmount = math.min(goal, insideAmount + step)
  elseif insideAmount > goal then insideAmount = math.max(goal, insideAmount - step) end

  state.target = findTarget()
  if input.wasPressed("a") then pressA() end
  if input.wasPressed("b") then pressB() end
  if input.wasPressed("l") then switchTool(-1) end
  if input.wasPressed("r") then switchTool(1) end
  if input.wasPressed("select") then state.showFps = not state.showFps end

  if day.update(dt) then goToSleep("It's late. Thea yawns and heads to bed.") end
  farm.update(dt, dryRate())
  raccoon.update(dt, day.hour)
  effects.update(dt)
  for i = #later, 1, -1 do
    later[i].time = later[i].time - dt
    if later[i].time <= 0 then later[i].fn(); table.remove(later, i) end
  end
  -- after the raccoon-tracks message, show the weather tip
  if state.morningTip and state.messageTimer <= 0 then
    say(state.morningTip)
    state.morningTip = nil
  end
  if raccoon.justAte then
    raccoon.justAte = false
    say("Oh no, the raccoon ate your carrot. Plant another!")
  end

  state.messageTimer = state.messageTimer - dt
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
  local target = state.target
  local pulse = 1 + math.floor((love.timer.getTime() * 4) % 2)   -- 1 or 2 pixels out
  if target.kind == "raccoon" then
    local x, y = math.floor(raccoon.x), math.floor(raccoon.y)
    drawBrackets(x - 14 - pulse, y - 16 - pulse, 28 + pulse * 2, 26 + pulse * 2, "apple", 1)
  elseif target.kind == "plot" or target.kind == "well" or target.kind == "bed" then
    local x, y = (target.col - 1) * map.TILE, (target.row - 1) * map.TILE
    local active = target.label ~= nil
    local p = active and pulse or 0
    drawBrackets(x - p, y - p, map.TILE + p * 2, map.TILE + p * 2, active and "cream" or "sand_light", active and 1 or 0.6)
  elseif target.col and insideAmount == 0 then
    local x, y = (target.col - 1) * map.TILE, (target.row - 1) * map.TILE
    drawBrackets(x, y, map.TILE, map.TILE, "cream", 0.35)
  end
end

-- Pictures that stand on a tile but are taller than it
local wellTile = map.find("w")[1]
local bedTile = map.find("B")[1]
local tableTile = map.find("T")[1]
local function drawWell()
  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(sprites.wellImage, (wellTile.col - 1) * map.TILE, wellTile.row * map.TILE - 40)
end

local function drawFurniture()
  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(sprites.bedImage, (bedTile.col - 1) * map.TILE, (bedTile.row - 1) * map.TILE)
  love.graphics.draw(sprites.tableImage, (tableTile.col - 1) * map.TILE, (tableTile.row - 1) * map.TILE)
end

-- The outside of the house. It fades away as Thea steps in, like lifting
-- the roof off a doll's house.
local houseBottom = map.house.y + map.house.h
local function drawHouseOutside(alpha)
  love.graphics.setColor(1, 1, 1, alpha)
  love.graphics.draw(sprites.houseImage, map.house.x, houseBottom - sprites.houseImage:getHeight())
end

-- Smooth start and stop for the zoom
local function ease(x) return x * x * (3 - 2 * x) end

function love.draw()
  -- 1. Work out the zoom. Outdoors we see 360x360 game pixels; indoors we
  -- zoom in 2x, so we see 180x180 around the house, drawn twice as big.
  local k = ease(insideAmount)
  local zoom = 1 + k
  local view = BASE / zoom
  local hx = map.house.x + map.house.w / 2
  local hy = map.house.y + map.house.h / 2 + 20
  -- outdoors the camera follows Thea; indoors it frames the whole house
  camera.follow(player.x + (hx - player.x) * k, player.y + (hy - player.y) * k,
    view, view, map.width, map.height)

  -- 2. Draw the world onto the small canvas, shifted so the camera's view shows
  love.graphics.setCanvas(canvas)
  love.graphics.clear(palette.get("ink"))
  love.graphics.push()
  love.graphics.scale(zoom)
  love.graphics.translate(-camera.x, -camera.y)
  map.draw(camera.x, camera.y, view, view, farm.tileName, k > 0)
  farm.drawWet(palette)
  farm.draw()
  if k > 0 then drawFurniture() end
  -- Whoever is lower on the screen is "closer", so draw them last (on top)
  local things = {
    { y = player.y, draw = player.draw },
    { y = raccoon.y, draw = raccoon.draw },
    { y = wellTile.row * map.TILE - 3, draw = drawWell },
  }
  if k < 1 then
    table.insert(things, { y = houseBottom, draw = function() drawHouseOutside(1 - k) end })
  end
  table.sort(things, function(a, b) return a.y < b.y end)
  for _, thing in ipairs(things) do thing.draw() end
  effects.draw()

  -- Indoors, dim everything outside the house walls
  if k > 0 then
    local h = map.house
    love.graphics.setColor(palette.get("ink", 0.7 * k))
    love.graphics.rectangle("fill", camera.x, camera.y, view, h.y - camera.y)                 -- above
    love.graphics.rectangle("fill", camera.x, h.y + h.h, view, camera.y + view - h.y - h.h)   -- below
    love.graphics.rectangle("fill", camera.x, h.y, h.x - camera.x, h.h)                       -- left
    love.graphics.rectangle("fill", h.x + h.w, h.y, camera.x + view - h.x - h.w, h.h)          -- right
  end

  -- The weather: rain streaks, or a warm or grey wash (none indoors)
  if k < 1 then weather.draw(camera.x, camera.y, view, view) end

  -- Evening and night: a blue wash over the world (softer indoors, where the lamp is on)
  local dark = day.darkness() * (1 - 0.6 * k)
  if dark > 0 then
    love.graphics.setColor(palette.get("lake_dark", dark))
    love.graphics.rectangle("fill", camera.x, camera.y, view, view)
  end

  drawCursor()   -- on top of everything, so it's never hidden behind Thea
  love.graphics.pop()
  love.graphics.setCanvas()

  -- 3. Draw the canvas onto the screen, twice as big
  love.graphics.setColor(1, 1, 1)   -- white = draw the canvas with its own colours
  love.graphics.draw(canvas, 0, 0, 0, SCALE, SCALE)

  -- 4. On-screen text and icons, drawn at full size so they stay sharp
  hud.draw(state, farm.carrots, player.energy)

  -- Falling asleep: fade to dark and back
  if sleepTimer then
    local a = 1 - math.abs(sleepTimer / (SLEEP_FADE / 2) - 1)
    love.graphics.setColor(palette.get("ink", a))
    love.graphics.rectangle("fill", 0, 0, 720, 720)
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
