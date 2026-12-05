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
local insects = require("src.insects")
local pickups = require("src.pickups")
local bag = require("src.bag")
local menus = require("src.menus")
local save = require("src.save")
local tools = require("data.tools")
local farming = require("data.farming")
local palette = require("data.palette")
local sprites = require("src.sprites")

-- The game world is drawn on a 400x400 canvas, then shown at 720x720 (1.8x).
-- 1.8 isn't a whole number, so to keep pixels sharp and even we first blow
-- the canvas up 2x with hard edges (800x800), then shrink that to 720 with
-- smoothing. The smoothing only touches the edges between big pixels.
local BASE = 400
local canvas              -- the 400x400 picture we draw the world on
local bigCanvas           -- the same, 800x800

-- Everything the HUD (src/hud.lua) needs to know, in one table
local state = {
  message = "", messageTimer = 0,   -- a short line shown above the tool bar
  target = {},                      -- what A would do right now (worked out every frame)
  toolIndex = 1,                    -- which tool in data/tools.lua Thea is holding
  water = farming.canCapacity,      -- how much is in the watering can
  canCapacity = farming.canCapacity,
  speedIndex = farming.startSpeed,  -- how fast time passes (see farming.speeds)
  menu = nil,                       -- "craft" or "calendar" while one is open
  menuIndex = 1,
  showFps = false,
  beeHotel = nil,                   -- where the bee hotel stands: { col, row }, once placed
  placing = false,                  -- true while carrying the bee hotel to a spot
}

-- Old saves (from before the bee hotel could be moved) had it here
local OLD_BEE_HOTEL = { col = 10, row = 7 }
local BEE_YARD = { x = 7 * 24, y = 8 * 24 }   -- where bees buzz about otherwise

local doorway = nil       -- while walking through a door: { t = 0 to 1, ... }
local snapshot            -- a copy of the last picture before going through a door
local DOORWAY_TIME = 0.7  -- seconds for the zoom through a door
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

-- Things that change once something is built (after crafting, or loading a save)
local function applyUpgrades()
  if bag.built["base.big_can"] then
    state.canCapacity = farming.bigCanCapacity
    tools[5].icon = 12                    -- show the bigger can in the tool bar
  end
  if bag.built["base.bee_hotel"] then
    if state.beeHotel then farm.plotAt(state.beeHotel.col, state.beeHotel.row).blocked = true end
    insects.extraBees = 3
  end
end

-- Everything that makes up a saved game, as one plain table.
-- (Weather, seasons and where branches lie come from the day number,
-- so they don't need saving.)
local function gatherSave()
  return {
    day = day.number,
    farm = farm.saveData(),
    bag = { items = bag.items, built = bag.built },
    pickups = pickups.list,
    water = state.water,
    toolIndex = state.toolIndex,
    speedIndex = state.speedIndex,
    beeHotel = state.beeHotel or false,   -- false = built but not set down yet
  }
end

local function applySave(data)
  day.number = data.day
  weather.setDay(day.number)
  -- version 1 saves made before the trees (they have no beeHotel entry)
  -- remember plots by list position, back when tree tiles were plots too
  farm.loadData(data.farm, data.version == 1 and data.beeHotel == nil)
  bag.items = data.bag.items or {}
  bag.built = data.bag.built or {}
  state.beeHotel = data.beeHotel or nil
  if data.beeHotel == nil and bag.built["base.bee_hotel"] then state.beeHotel = OLD_BEE_HOTEL end
  state.placing = false
  applyUpgrades()
  pickups.list = data.pickups or {}
  state.water = math.min(data.water or state.canCapacity, state.canCapacity)
  state.toolIndex = math.min(data.toolIndex or 1, #tools)
  state.speedIndex = math.min(data.speedIndex or farming.startSpeed, #farming.speeds)
end

-- Save, and say so (or say plainly if it didn't work)
local function saveGame()
  local ok, err = save.write(gatherSave())
  if not ok then
    print("Save failed: " .. tostring(err))   -- shows in ports/thea/log.txt on the handheld
    return "(The game couldn't be saved this time.)"
  end
  return "Game saved."
end

function love.load()
  love.graphics.setDefaultFilter("nearest", "nearest")   -- crisp pixels, no blur
  sprites.load()
  hud.load()
  canvas = love.graphics.newCanvas(BASE, BASE)
  bigCanvas = love.graphics.newCanvas(BASE * 2, BASE * 2)
  bigCanvas:setFilter("linear", "linear")
  snapshot = love.graphics.newCanvas(BASE, BASE)
  player.energy = farming.energyMax
  farm.setup()
  local saved = save.load()
  if saved then
    applySave(saved)
    -- a saved game always starts in the morning, beside the bed
    player.x, player.y = map.bedsideX, map.bedsideY
    say("Welcome back! " .. day.dateText() .. ". " .. (weather.today.tip or "A mild day for farming."))
  else
    pickups.newDay(day.number, day.season().frozen, weather.today.wind)
    say("Mow the tall grass with the scythe. L / R switch tools.")
  end
  raccoon.newDay(day.number, day.sunset(), weather.today.id)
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

  -- a branch or stone on the ground: any tool can pick it up
  local pickup = pickups.at(fc, fr) or pickups.at(player.feetTile())
  if pickup then
    return { kind = "pickup", pickup = pickup, col = pickup.col, row = pickup.row,
             label = pickups.KINDS[pickup.kind].label }
  end

  -- the bee hotel: set it down on a free spot, or pick it up to move it
  local hotel = state.beeHotel
  if hotel and hotel.col == fc and hotel.row == fr then
    return { kind = "hotel", col = fc, row = fr, label = "Move bee hotel" }
  end
  if letter == "B" then
    return { kind = "bed", col = fc, row = fr, label = "Sleep" }
  end
  if letter == "K" then
    return { kind = "stove", col = fc, row = fr, label = "Cook" }
  end

  if letter == "w" then
    local t = { kind = "well", col = fc, row = fr }
    if tool.id ~= "base.watering_can" then t.note = "The well: switch to the can to fill it"
    elseif state.water >= state.canCapacity then t.note = "The can is full"
    else t.label = "Fill" end
    return t
  end

  if state.placing and not map.isInside(fc, fr) then
    local spot = farm.plotAt(fc, fr)
    local t = { kind = "place", col = fc, row = fr, bHint = "Later" }
    if spot and not spot.crop and not spot.blocked then t.label = "Set bee hotel here"
    else t.note = "Find an empty patch of ground" end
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
  elseif tool.action == "mulch" then
    if bag.count(tool.item) <= 0 then t.note = "No mulch: craft some with X"
    elseif soil == "fallow" then t.note = "Mow it first"
    elseif plot.mulched then t.note = "Already mulched"
    else t.action = "mulch"; t.label = "Mulch (" .. bag.count(tool.item) .. " left)" end
  end
  if plot.blocked then t.action, t.label, t.note = nil, nil, "The bee hotel stands here" end
  -- winter: the ground is frozen solid
  if day.season().frozen and (t.action == "loosen" or t.action == "rake" or t.action == "plant") then
    t.action, t.label, t.note = nil, nil, "The ground is frozen until spring"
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
  elseif action == "mulch" then
    wait(0.2, function() effects.clippings(x, y, 0) end)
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
  mow = "Swish! +1 fibre. Mowed grass grows better than tall grass.",
  mulch = "Straw mulch keeps the soil moist and cool.",
  loosen = "The broadfork opens the soil without turning it over.",
  rake = "Smooth and level: the best bed for seeds.",
  water = "Ahh. Crops grow while the soil is wet.",
}

local function plantMessage(plot)
  local soilName = farming.soils[plot.soil].name
  return "Planted in " .. soilName .. ". Water it so it can grow."
end

-- What Thea notices on the first morning of each season
local SEASON_NEWS = {
  spring = "Spring! The ground has thawed.",
  summer = "Summer is here: long, warm days.",
  autumn = "Autumn: the days are getting shorter.",
  winter = "Winter: the ground is frozen until spring.",
}

-- Sleep: fade out, start a new morning, fade back in
local function goToSleep(why)
  if sleepTimer then return end
  sleepTimer = 0
  say(why)
end

-- How fast wet ground dries right now: the weather, and slower at night
local function dryRate()
  return weather.today.dry * (day.isNight() and farming.nightDrying or 1)
end

-- How fast crops grow right now: the season (0 in frozen winter) and the weather
local function growRate()
  return day.season().grow * (weather.today.grow or 1)
end

local function wakeUp()
  -- The night passes: crops in wet ground keep growing until it dries
  local hoursAsleep = 24 - day.hour + farming.dayStartHour
  farm.passTime(hoursAsleep * farming.secondsPerHour, weather.today.dry * farming.nightDrying, growRate())
  -- If the raccoon hadn't come yet, it helped itself while Thea slept
  local raided = raccoon.raidWhileAsleep()

  local seasonBefore = day.season()
  day.nextMorning()
  weather.setDay(day.number)
  raccoon.newDay(day.number, day.sunset(), weather.today.id)
  pickups.newDay(day.number, day.season().frozen, weather.today.wind)
  if weather.today.rain then farm.apply({ type = "rain", by = "weather" }) end
  player.energy = farming.energyMax
  player.x, player.y, player.facing = map.bedsideX, map.bedsideY, "down"
  player.action = nil
  -- Every morning the game saves (a small note shows at the top)
  state.saveNote, state.saveNoteTimer = saveGame(), 4
  local tip = weather.today.tip or "A mild day for farming."
  if day.season() ~= seasonBefore then
    tip = SEASON_NEWS[day.season().key] .. " " .. (weather.today.tip or "")
  end
  if raided then
    say("Raccoon tracks! It ate a carrot in the night.")
    state.morningTip = tip
  else
    say("Good morning! " .. tip)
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
  elseif target.kind == "stove" then
    state.menu, state.menuIndex = "cook", 1
  elseif target.kind == "place" and target.label then
    state.beeHotel, state.placing = { col = target.col, row = target.row }, false
    applyUpgrades()
    player.startAction("pick")
    effects.sparkle((target.col - 0.5) * map.TILE, (target.row - 1) * map.TILE)
    say("The bee hotel is up! Wild bees will move in. Face it and press A to move it.")
  elseif target.kind == "hotel" then
    farm.plotAt(target.col, target.row).blocked = false
    state.beeHotel, state.placing = nil, true
    player.startAction("pick")
    say("Carrying the bee hotel. Face an empty spot and press A.")
  elseif target.kind == "pickup" then
    local item = pickups.take(target.pickup)
    bag.add(item)
    player.startAction("pick")
    effects.sparkle(target.pickup.x, target.pickup.y - 6)
    say("+1 " .. require("data.items")[item].name:lower() .. ". Press X to craft.")
  elseif target.kind == "well" and target.label then
    state.water = state.canCapacity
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
      if action.type == "mulch" then bag.take(tool.item) end
      playActionEffect(action.type, plot, action.type ~= "harvest" and tool or nil)
      if action.type == "plant" then say(plantMessage({ soil = soilBefore }))
      elseif action.type == "harvest" then
        local n = farm.lastPicked or 1
        say(n == 1 and "You picked a carrot!" or ("You picked " .. n .. " carrots!"))
      else say(MESSAGES[action.type]) end
      -- materials: mowing gives fibre, and the broadfork turns up a stone now and then
      if action.type == "mow" then bag.add("base.fibre") end
      if action.type == "loosen" and plot.id % 3 == 0 and not plot.gaveStone then
        plot.gaveStone = true
        bag.add("base.stone")
        say("The broadfork turned up a stone! +1 stone")
      end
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
  if state.placing then
    state.placing = false
    say("The bee hotel is in your bag. Set it down any time from the bag (X).")
    return
  end
  if raccoon.inReach(player) then player.faceToward(raccoon.x, raccoon.y) end
  player.startAction("sweep")
  local fx, fy = player.facingVector()
  effects.whoosh(player.x + fx * 12, player.y - 10 + fy * 8, fx, fy)
  if raccoon.inReach(player) then
    raccoon.startle("broom", player.x)
    say("Swish! The raccoon is seeing stars. Off home it goes.")
  end
end

-- Where the bee hotel stands, in pixels
local function beeHotelSpot()
  return { x = (state.beeHotel.col - 0.5) * map.TILE, y = (state.beeHotel.row - 0.5) * map.TILE }
end

-- Called by the crafting menu when something is made
local function onCraft(recipe)
  applyUpgrades()
  if recipe.id == "base.big_can" then
    state.water = state.canCapacity
    say("The bigger can holds " .. state.canCapacity .. " waterings. Filled it up!")
  elseif recipe.id == "base.bee_hotel" then
    state.placing = true
    say("A bee hotel! Face an empty spot and press A to set it down.")
  else
    say("Made " .. recipe.name:lower() .. "! You have " .. bag.count(recipe.makes[1]) .. ".")
  end
end

-- Start a brand-new farm: wipe the save and put everything back to day 1.
-- (Done in place rather than restarting the program, which the browser
-- version can't do.)
local function newFarm()
  save.clear()
  day.number, day.hour = 1, farming.dayStartHour
  weather.setDay(1)
  farm.setup()
  bag.items, bag.built = {}, {}
  insects.list, insects.extraBees = {}, 0
  state.beeHotel, state.placing = nil, false
  tools[5].icon = 4                         -- the small can again
  state.canCapacity = farming.canCapacity
  state.water = state.canCapacity
  state.toolIndex, state.speedIndex, state.menu = 1, farming.startSpeed, nil
  player.x, player.y, player.facing = map.startX, map.startY, "down"
  player.energy, player.action = farming.energyMax, nil
  pickups.newDay(1, false, weather.today.wind)
  raccoon.newDay(1, day.sunset(), weather.today.id)
  later = {}
  say("A brand-new farm! Mow the tall grass with the scythe.")
end

-- Eat something from the bag (or a raw carrot) for energy
local function onEat(meal)
  if meal.raw then farm.carrots = farm.carrots - 1 else bag.take(meal.id) end
  local before = player.energy
  player.energy = math.min(farming.energyMax, player.energy + meal.energy)
  state.menu = nil
  say("Yum! " .. meal.name .. ": +" .. math.floor(player.energy - before) .. " energy.")
end

-- Cook a meal at the stove: it goes in the bag to eat later
local function onCook(meal)
  farm.carrots = farm.carrots - meal.carrots
  state.water = state.water - (meal.water or 0)
  bag.add(meal.id)
  state.menu = nil
  say("You cooked " .. meal.name:lower() .. "! Eat it from your bag (X) for +" .. meal.energy .. " energy.")
end

-- What the menus need to know and do
local function menuContext()
  return { carrots = farm.carrots, water = state.water,
           onCraft = onCraft, onEat = onEat, onCook = onCook, onNewFarm = newFarm,
           canPlaceHotel = bag.built["base.bee_hotel"] and not state.beeHotel and not state.placing,
           onPlaceHotel = function()
             state.placing = true
             say("Face an empty spot and press A to set the bee hotel down.")
           end }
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
    state.saveNoteTimer = (state.saveNoteTimer or 0) - dt
    input.endFrame()
    return
  end

  -- A menu is open (crafting or the calendar): the game waits
  if state.menu then
    menus.update(state, input, menuContext())
    state.messageTimer = state.messageTimer - dt
    input.endFrame()
    return
  end
  if input.wasPressed("x") then state.menu, state.menuIndex = "craft", 1 end
  if input.wasPressed("start") then state.menu = "calendar" end
  if input.wasPressed("y") then
    state.speedIndex = state.speedIndex % #farming.speeds + 1
    say("Time speed: " .. farming.speeds[state.speedIndex] .. "x")
  end
  -- Game time runs faster or slower than real time (Y button)
  local gameDt = dt * farming.speeds[state.speedIndex]

  local dx, dy = input.getMove()
  if player.isBusy() or doorway then dx, dy = 0, 0 end   -- stand still while busy
  player.update(dt, dx, dy)
  player.animate(dt, dx, dy)

  -- Walking through a door: zoom through it to the other side
  -- Walking through a door. The steps: (1) love.draw keeps a snapshot of
  -- the picture as it is, (2) Thea moves to the other side, (3) the snapshot
  -- zooms in toward the door and dissolves away, showing the new side
  -- settling into place underneath. No dark screen in between.
  if doorway then
    if doorway.captured and not doorway.moved then
      doorway.moved = true
      if doorway.goingIn then
        player.x, player.y, player.facing = map.entryX, map.entryY, "up"
      else
        player.x, player.y, player.facing = map.startX, map.startY, "down"
      end
    elseif doorway.moved then
      doorway.t = doorway.t + dt / DOORWAY_TIME
      if doorway.t >= 1 then doorway = nil end
    end
  else
    local letter = map.letter(player.feetTile())
    if letter == "D" then doorway = { t = 0, goingIn = true }
    elseif letter == "E" then doorway = { t = 0, goingIn = false } end
  end

  state.target = findTarget()
  if input.wasPressed("a") then pressA() end
  if input.wasPressed("b") then pressB() end
  if input.wasPressed("l") then switchTool(-1) end
  if input.wasPressed("r") then switchTool(1) end
  if input.wasPressed("select") then state.showFps = not state.showFps end

  if day.update(gameDt) then goToSleep("It's late. Thea yawns and heads to bed.") end
  farm.update(gameDt, dryRate(), growRate())
  raccoon.update(dt, day.hour)
  -- bees gather round the bee hotel if there is one, or else the flowery yard
  insects.update(dt, state.beeHotel and beeHotelSpot() or BEE_YARD, player)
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
  state.saveNoteTimer = (state.saveNoteTimer or 0) - dt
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
  elseif target.kind == "plot" or target.kind == "well" or target.kind == "bed" or target.kind == "pickup"
      or target.kind == "stove" or target.kind == "place" or target.kind == "hotel" then
    local x, y = (target.col - 1) * map.TILE, (target.row - 1) * map.TILE
    local active = target.label ~= nil
    local p = active and pulse or 0
    drawBrackets(x - p, y - p, map.TILE + p * 2, map.TILE + p * 2, active and "cream" or "sand_light", active and 1 or 0.6)
  elseif target.col and not isInside() then
    local x, y = (target.col - 1) * map.TILE, (target.row - 1) * map.TILE
    drawBrackets(x, y, map.TILE, map.TILE, "cream", 0.35)
  end
end

-- Pictures that stand on a tile but are taller than it
local wellTile = map.find("w")[1]
local bedTile = map.find("B")[1]
local tableTile = map.find("T")[1]
local stoveTile = map.find("K")[1]
local function drawWell()
  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(sprites.wellImage, (wellTile.col - 1) * map.TILE, wellTile.row * map.TILE - 40)
end

-- The outside of the house: a picture standing on the X tiles
local houseBottom = map.house.y + map.house.h
local function drawHouseOutside()
  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(sprites.houseImage, map.house.x, houseBottom - sprites.houseImage:getHeight())
end

-- Firelight: a soft, flickering warm glow around the stove. "add" blending
-- brightens whatever is underneath, so it shows best when it's dark.
local function drawFirelight(strength)
  local cx = (stoveTile.col - 0.5) * map.TILE
  local cy = stoveTile.row * map.TILE - 8
  local flicker = 1 + 0.08 * math.sin(love.timer.getTime() * 9) + 0.05 * math.sin(love.timer.getTime() * 23)
  love.graphics.setBlendMode("add")
  for i, r in ipairs({ 90, 60, 34 }) do
    love.graphics.setColor(palette.get(i == 3 and "wheat" or "pumpkin", strength * 0.09 * i))
    love.graphics.circle("fill", cx, cy, r * flicker)
  end
  love.graphics.setBlendMode("alpha")
end

-- Smooth start and stop for the zoom
local function ease(x) return x * x * (3 - 2 * x) end

-- Where the camera looks when nothing is moving between inside and outside:
-- returns the zoom and the centre of the view.
local INSIDE_ZOOM = 1.35   -- inside, everything is drawn a little bigger
local function steadyView(inside)
  if inside then
    return INSIDE_ZOOM, map.room.x + map.room.w / 2, map.room.y + map.room.h / 2 - 10
  end
  camera.follow(player.x, player.y, BASE, BASE, map.width, map.farmHeight)
  return 1, camera.x + BASE / 2, camera.y + BASE / 2
end

-- During a doorway zoom the new side starts a little zoomed in, centred
-- near the door Thea just came through, and eases out to the normal view.
local function doorwayView()
  local e = ease(math.min(1, doorway.t))          -- 0 -> 1
  local zoom, cx, cy = steadyView(isInside())
  local door = isInside() and map.find("E")[1] or map.find("D")[1]
  local dx, dy = (door.col - 0.5) * map.TILE, (door.row - 0.5) * map.TILE
  return zoom * (1 + 0.7 * (1 - e)), dx + (cx - dx) * e, dy + (cy - dy) * e
end

function love.draw()
  -- 1. Work out the zoom and where the camera looks
  local zoom, cx, cy
  if doorway and doorway.moved then zoom, cx, cy = doorwayView()
  else zoom, cx, cy = steadyView(isInside()) end
  local view = BASE / zoom
  camera.x, camera.y = math.floor(cx - view / 2 + 0.5), math.floor(cy - view / 2 + 0.5)
  local inside = isInside()

  -- 2. Draw the world onto the small canvas, shifted so the camera's view shows
  love.graphics.setCanvas(canvas)
  love.graphics.clear(palette.get("ink"))
  love.graphics.push()
  love.graphics.scale(zoom)
  love.graphics.translate(-camera.x, -camera.y)
  map.draw(camera.x, camera.y, view, view, farm.tileName)
  farm.drawWet(palette)
  farm.draw()
  pickups.draw()
  -- Whoever is lower on the screen is "closer", so draw them last (on top)
  local things = {
    { y = player.y, draw = player.draw },
    { y = raccoon.y, draw = raccoon.draw },
    { y = wellTile.row * map.TILE - 3, draw = drawWell },
    { y = houseBottom, draw = drawHouseOutside },
    { y = (bedTile.row + 1) * map.TILE - 3, draw = function()
      love.graphics.setColor(1, 1, 1)
      love.graphics.draw(sprites.bedImage, (bedTile.col - 1) * map.TILE, (bedTile.row - 1) * map.TILE)
    end },
    { y = tableTile.row * map.TILE - 3, draw = function()
      love.graphics.setColor(1, 1, 1)
      love.graphics.draw(sprites.tableImage, (tableTile.col - 1) * map.TILE, (tableTile.row - 1) * map.TILE)
    end },
    { y = stoveTile.row * map.TILE - 3, draw = function()
      love.graphics.setColor(1, 1, 1)
      love.graphics.draw(sprites.stoveImage, (stoveTile.col - 1) * map.TILE, stoveTile.row * map.TILE - 40)
    end },
  }
  -- trees: the maple changes with the seasons, the pine stays green.
  -- On windy days they sway, leaning a little from the base of the trunk.
  local frame = ({ spring = 1, summer = 2, autumn = 3, winter = 4 })[day.season().key]
  local windy = weather.today.wind
  for i, tree in ipairs(map.trees) do
    table.insert(things, { y = tree.row * map.TILE - 3, draw = function()
      local lean = 0
      if windy then lean = 0.06 * math.sin(love.timer.getTime() * 2.2 + i) end
      love.graphics.setColor(1, 1, 1)
      love.graphics.draw(sprites.treesImage, sprites.trees[tree.kind == "maple" and frame or 5],
        (tree.col - 0.5) * map.TILE, tree.row * map.TILE + 1, 0, 1, 1, 24, 72, lean, 0)
    end })
  end
  if state.beeHotel then
    local h = state.beeHotel
    table.insert(things, { y = h.row * map.TILE - 3, draw = function()
      love.graphics.setColor(1, 1, 1)
      love.graphics.draw(sprites.beeHotelImage, (h.col - 1) * map.TILE, h.row * map.TILE - 40)
    end })
  end
  -- while carrying the bee hotel: a see-through preview where it would go
  local t = state.target
  if t.kind == "place" and not doorway then
    table.insert(things, { y = t.row * map.TILE - 3, draw = function()
      love.graphics.setColor(1, 1, 1, t.label and 0.6 or 0.25)
      love.graphics.draw(sprites.beeHotelImage, (t.col - 1) * map.TILE, t.row * map.TILE - 40)
    end })
  end
  table.sort(things, function(a, b) return a.y < b.y end)
  for _, thing in ipairs(things) do thing.draw() end
  effects.draw()

  if not inside then
    insects.draw()
    weather.draw(camera.x, camera.y, view, view)   -- rain, snow, or a warm or grey wash
  end

  -- Evening and night: a blue wash over the world (softer indoors, by the fire)
  local dark = day.darkness() * (inside and 0.5 or 1)
  if dark > 0 then
    love.graphics.setColor(palette.get("lake_dark", dark))
    love.graphics.rectangle("fill", camera.x, camera.y, view, view)
  end
  if inside then
    -- keep the glow inside the room's walls (the scissor only lets drawing
    -- through inside a rectangle, measured in canvas pixels)
    local r = map.room
    love.graphics.setScissor((r.x - camera.x) * zoom, (r.y - camera.y) * zoom, r.w * zoom, r.h * zoom)
    drawFirelight(0.15 + dark * 1.2)
    love.graphics.setScissor()
  end

  if not doorway then drawCursor() end   -- on top of everything, never hidden behind Thea
  love.graphics.pop()

  if doorway and not doorway.captured then
    -- Keep a copy of this picture, and remember where the door is on it
    love.graphics.setCanvas(snapshot)
    love.graphics.clear(0, 0, 0, 0)
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(canvas)
    local door = isInside() and map.find("E")[1] or map.find("D")[1]
    doorway.sx = ((door.col - 0.5) * map.TILE - camera.x) * zoom
    doorway.sy = ((door.row - 0.5) * map.TILE - camera.y) * zoom
    doorway.captured = true
  elseif doorway and doorway.moved then
    -- The old picture rushes toward the door and fades out
    love.graphics.setCanvas(canvas)
    local e = ease(math.min(1, doorway.t))
    local grow = 1 + 2.5 * e
    love.graphics.setColor(1, 1, 1, 1 - e)
    -- it grows around the door, and the door drifts to the middle of the view
    local px = doorway.sx + (BASE / 2 - doorway.sx) * e
    local py = doorway.sy + (BASE / 2 - doorway.sy) * e
    love.graphics.draw(snapshot, px, py, 0, grow, grow, doorway.sx, doorway.sy)
  end
  love.graphics.setCanvas()

  -- 3. Blow the canvas up 2x with hard edges, then shrink it smoothly to 720
  love.graphics.setColor(1, 1, 1)   -- white = draw the canvas with its own colours
  love.graphics.setCanvas(bigCanvas)
  love.graphics.draw(canvas, 0, 0, 0, 2, 2)
  love.graphics.setCanvas()
  love.graphics.draw(bigCanvas, 0, 0, 0, 720 / (BASE * 2), 720 / (BASE * 2))


  -- 4. On-screen text and icons, drawn at full size so they stay sharp
  hud.draw(state, farm.carrots, player.energy)
  if state.menu then menus.draw(state, menuContext()) end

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
