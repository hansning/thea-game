-- main.lua: where the game starts. LÖVE calls these love.* functions for us:
--   love.load once at start, then love.update and love.draw every frame.
--
-- The game world is drawn on a small 400x400 "canvas" (an off-screen picture),
-- then that picture is scaled up to fill the 720x720 screen (see BASE below).
-- The HUD and menus are drawn on top at 720x720. src/screen.lua fits that
-- 720x720 picture into whatever window the game really has.

local input = require("src.input")
local screen = require("src.screen")
local map = require("src.map")
local farm = require("src.farm")
local player = require("src.player")
local raccoon = require("src.raccoon")
local critters = require("src.critters")
local catching = require("src.catching")
local overworld = require("src.overworld")
local minimap = require("src.minimap")
local chunks = require("src.chunks")
local village = require("data.village")
local placesData = require("data.places")
local overworldData = require("data.overworld")
local villagers = require("src.villagers")
local effects = require("src.effects")
local camera = require("src.camera")
local day = require("src.day")
local hud = require("src.hud")
local weather = require("src.weather")
local insects = require("src.insects")
local pickups = require("src.pickups")
local plants = require("src.plants")          -- picking from shrubs and nut trees; sap taps
local hens = require("src.hens")
local bees = require("src.bees")              -- the beehive: honey, wax, pollination
local plantData = require("data.plants")
local guide = require("src.field_guide")      -- the journal's field guide: what Thea has found
local bag = require("src.bag")
local menus = require("src.menus")
local backpack = require("src.backpack")
local journal = require("src.journal")
local quests = require("src.quests")
local stats = require("src.stats")            -- Thea's own stats and skills
local repairs = require("src.repairs")        -- mending the run-down farm
local letter = require("src.letter")
local cutscene = require("src.cutscene")
local paper = require("src.paper")
local title = require("src.title")
local pauseMenu = require("src.pause")
local house = require("src.house")
local houseData = require("data.house")
local crops = require("data.crops")
local beeData = require("data.bees")
-- what the hive (src/bees.lua) looks at to count the flowers round it
local beeContext = {
  plotAt = function(col, row) return farm.plotAt(col, row) end,
  plantAt = function(col, row) return map.plantAt(col, row) end,
  growth = function(plot) return plot.growth / crops[plot.crop].growTime end,
}
local market = require("src.market")
local freshness = require("src.freshness")
local farmersMarket = require("src.farmers_market")
local marketData = require("data.farmers_market")
local deterrents = require("src.deterrents")
local testing = require("data.testing")
local deterrentDefs = require("data.deterrents")
local tins = require("data.paints").tins
local hardware = require("data.hardware")
local items = require("data.items")
local animalDefs = require("data.animals")
local save = require("src.save")
local tools = require("data.tools")
local farming = require("data.farming")
local palette = require("data.palette")
local sprites = require("src.sprites")
local wardrobe = require("src.wardrobe")
local heroes = require("data.heroes")
local iso = require("src.iso")
local worldDraw = require("src.world_draw")
local wideView = require("src.wide_view")     -- L2: step back for a wider view
local liftoff = require("src.liftoff")       -- roofs that lift off indoors
local touch = require("src.touch")
local touchButtons = require("data.touch")

-- The screen shows 320x320 world units (Hans, 2026-12-08: zoomed in twice
-- from 400), drawn on a 640x640 canvas (each unit = 2x2 pixels), then
-- smoothed up to 720x720.
-- Old pixel art is blown up 2x with hard edges, so it looks as before; the
-- painted art (made at 2x, docs/ART_GUIDE.md section 10) shows at full detail.
local BASE = 320
local RES = 2             -- canvas pixels per world unit (the speed tests can set 1)
iso.res = RES
local CANVAS = BASE * RES
local CANVAS_W = CANVAS   -- the canvas's width: wider than tall on a phone held sideways
local canvas              -- the 800x800 picture we draw the world on
local snapshot            -- a copy of the last picture before going through a door or travelling

-- Make the world's canvases, as wide as the screen's shape needs (square on
-- the R36; wider on a phone held sideways). Again whenever that shape changes.
local function makeCanvases()
  iso.res = RES             -- (moving things snap to canvas pixels: src/iso.lua)
  CANVAS = BASE * RES
  CANVAS_W = math.floor(CANVAS * screen.W / screen.H + 0.5)
  canvas = love.graphics.newCanvas(CANVAS_W, CANVAS)
  canvas:setFilter("linear", "linear")      -- smooth when shrunk to 720
  snapshot = love.graphics.newCanvas(CANVAS_W, CANVAS)
end

-- Everything the HUD (src/hud.lua) needs to know, in one table
local state = {
  message = "", messageTimer = 0,   -- a short line shown above the tool bar
  target = {},                      -- what A would do right now (worked out every frame)
  toolIndex = 1,                    -- which tool in her hand list she's holding
  carried = { "base.shovel" },      -- her big tools in hand, two at most (the rest are on the rack)
  learned = {},                     -- tools learned as skills (data/tools.lua from = "skill"), by ID
  manualTile = nil,                 -- the tile she picked a tool for herself (L / R)
  water = farming.canCapacity,      -- how much is in the watering can
  canCapacity = farming.canCapacity,
  speedIndex = farming.startSpeed,  -- how fast time passes (see farming.speeds)
  menu = nil,                       -- "backpack", "journal", "cook"... while one is open
  menuIndex = 1,
  tab = 1,                          -- which pocket of the backpack (X) is showing
  journalPage = 1,                  -- which page of the journal (Start) is open
  seed = "base.carrot",             -- what the seed pouch plants (pick it in the backpack)
  showFps = false,
  perfMode = 0,     -- keyboard speed tests: F1 / Tab cycles 0 (off) .. 5 (see data/perf.lua)
  hero = "thea",
  titlePage = "menu",
  titleIndex = 1,
  options = { music = 7, sound = 7, showHints = true },
  hasSave = false,
  beeHotel = nil,                   -- where the bee hotel stands: { col, row }, once placed
  placing = false,                  -- what Thea is carrying to a spot: "base.bee_hotel", "base.scarecrow",
                                    -- "base.field_stakes" (marking a new field) or false
  ploughOrder = nil,                -- a new field the neighbour will plough at dawn: { col, row, w, h }
  stakeA = nil,                     -- while marking a field: the first corner stake { col, row }
}

-- Old saves (from before the bee hotel could be moved) had it here
local OLD_BEE_HOTEL = { col = 10, row = 7 }   -- (on the farm's old layout)
local BEE_YARD = { x = 25 * 24, y = 22 * 24 }   -- where bees buzz about otherwise

local doorway = nil       -- while walking through a door: { t = 0 to 1, ... }
local DOORWAY_TIME = 0.7  -- seconds for the zoom through a door
-- Travelling between places: out to the area map, or in to a place.
--   { t = 0 to 1, mode = "out" or "in", to = where she's going, ... }
-- It works like the doorway: keep a snapshot, move, then the old picture
-- shrinks away (out) or rushes past (in) while the new view settles.
local farmTime = 0       -- game time since the farm was last updated (see love.update)
local travel = nil
local TRAVEL_TIME = 0.6   -- a plain fade out, then in (Hans 2026-12-14: the zoom was too much for the handheld)
state.scene = "title"    -- "title", "place" (farm, house or village), or "overworld"
local sleepTimer = nil    -- counts up while the screen fades out and back in for sleep
local SLEEP_FADE = 1.6
local paused = false      -- true while the game is in the background (love.focus)
local hasFocus, isVisible = true, true
local later = {}          -- little effects waiting to happen (see wait below)
local touchUpdate, touchDraw
local quickStart          -- testing mode: straight into the game (written further down)
local worldToLogical, touchHold   -- touch helpers, written further down
local lastZoom = 1        -- the zoom of the last drawn frame (touch taps use it to find the spot)

local function installTouchMode()
  love.update, love.draw = touchUpdate, touchDraw
end

-- What Thea has in hand: the two big tools she chose at the rack, the
-- watering can, and the seeds and materials in her bag (data/tools.lua, size)
local function toolById(id)
  for _, t in ipairs(tools) do if t.id == id then return t end end
end
-- Does Thea have this tool yet? (data/tools.lua "from": a new game starts
-- with the shovel and the can; the shed holds the scythe, rake and axe)
local SHED = "base.garden_shed"
local function toolOwned(t)
  if testing.on and testing.allTools then return true end   -- data/testing.lua
  if t.from == "shed" then return farm.rebuilt[SHED] == true end
  if t.from == "skill" then return state.learned[t.id] == true end
  if t.from == "made" then return bag.built[t.id] == true end
  return true
end
local function handTools()
  local list = {}
  for _, t in ipairs(tools) do
    local carried = false
    for _, id in ipairs(state.carried) do if id == t.id then carried = true end end
    if testing.on and testing.allTools then carried = true end   -- data/testing.lua
    if not toolOwned(t) then carried = false end
    if t.size ~= "big" or carried then table.insert(list, t) end
  end
  return list
end
local function currentTool()
  state.hand = handTools()
  state.toolIndex = math.max(1, math.min(state.toolIndex, #state.hand))
  return state.hand[state.toolIndex]
end
local function selectTool(id)
  for i, t in ipairs(handTools()) do
    if t.id == id then state.toolIndex = i; return true end
  end
  return false
end

-- The hero's name: the one the player typed, or Thea / Leo
local function heroName()
  return state.heroName or (heroes[state.hero or "thea"] or heroes.thea).name
end

-- Story lines say {name}, {they}, {them}, {their} for the hero (data/heroes.lua),
-- so Thea and Leo share one story. Thea is the default.
local function heroText(text)
  local hero = heroes[state.hero or "thea"] or heroes.thea
  return (text:gsub("{(%a+)}", function(key)
    local word = key == "name" and heroName() or hero[key]
    return type(word) == "string" and word or nil
  end))
end

local function say(text)
  text = heroText(text)
  state.message = text
  state.messageTimer = hud.messageSeconds(text)   -- longer lines stay up longer (data/ui.lua)
  journal.note(text, "Day " .. day.dayOfSeason() .. ", " .. day.clockText())   -- the journal's Notes page
end

-- Lines waiting their turn: said one after another, once the last has shown
-- for a while (a finished task's line waits behind what a villager says)
local sayQueue = {}
local function sayNext(text) table.insert(sayQueue, text) end
require("src.growth").onCareLevel = sayNext
stats.say = sayNext

-- Run fn after a short delay: used so clods fly when the fork hits the ground,
-- not the moment the button is pressed
local function wait(delay, fn)
  table.insert(later, { time = delay, fn = fn })
end

-- Things that change once something is built (after crafting, or loading a save)
local function applyUpgrades()
  if bag.built["base.big_can"] then
    state.canCapacity = farming.bigCanCapacity
    toolById("base.watering_can").icon = 12   -- show the bigger can in the tool bar
  end
  if bag.built["base.bee_hotel"] then
    if state.beeHotel then farm.plotAt(state.beeHotel.col, state.beeHotel.row).blocked = true end
    insects.extraBees = 3
  end
  -- scarecrows stand on their tiles: nothing can be planted there
  for _, d in ipairs(deterrents.list) do farm.plotAt(d.col, d.row).blocked = true end
  if hens.coop then farm.plotAt(hens.coop.col,hens.coop.row).blocked = true end
  if bees.hive then farm.plotAt(bees.hive.col, bees.hive.row).blocked = true end
end

-- Bees reach a tile: the hive's honeybees or the bee hotel's wild bees.
-- (src/farm.lua asks this when a crop that needs bees is picked)
farm.pollinated = function(col, row)
  return bees.pollinates(col, row, state.beeHotel)
end

-- The plain name of something Thea can carry and set down
local function placingName(id)
  if tins[id] then return tins[id].colour.." paint" end
  if id == "base.bee_hotel" then return "bee hotel" end
  if id == "base.coop" then return "hen coop" end
  if id == "base.beehive" then return "beehive" end
  if id == "base.field_stakes" then return "field stakes" end
  if farm.coverDefs[id] then return farm.coverDefs[id].short end
  if animalDefs[id] then return animalDefs[id].name:lower() end   -- a tame fox on guard
  return deterrentDefs[id].name:lower()
end

local function guardName(id)
  local pet = critters.get(id)
  return pet and pet.nickname or ("My " .. placingName(id))
end

-- Why the raccoon walked past a deterrent, and what to do about it: it's
-- used to that one in its spot (move it), or to that whole kind of thing
-- (try another kind for a while). See src/deterrents.lua.
local function usedToAdvice(d)
  if deterrents.wariness(raccoon.id, deterrentDefs[d.id].kind) < 1 then
    return "It's getting used to that sort of thing. Maybe I should try a different kind of deterrent for a while."
  end
  return "It knows that spot by now. I should move it somewhere new."
end

-- Picked produce: carrots are counted on their own (farm.carrots), the rest in the bag
local function picked(id) return id == "base.carrot" and farm.carrots or bag.count(id) end
local function takePicked(id, n)
  if id == "base.carrot" then farm.carrots = math.max(0, farm.carrots - n) else bag.take(id, n) end
end
local function givePicked(id, n)
  if id == "base.carrot" then farm.carrots = farm.carrots + n else bag.add(id, n) end
end
bag.carrots = { count = function() return farm.carrots end, take = function(n) takePicked("base.carrot", n) end }
-- Bring the freshness notebook in line with the bag (src/freshness.lua):
-- anything new counts as picked today, anything gone was the oldest
local function syncFreshness()
  for _, id in ipairs(freshness.kinds) do freshness.sync(id, picked(id), day.number) end
end
-- What the field guide (src/field_guide.lua) looks at to see what Thea has found
local function guideContext()
  return {
    cropKnown = function(id)
      if picked(id) > 0 or market.seeds(id) > 0 then return true end
      for _, p in ipairs(farm.plots) do if p.crop == id then return true end end
      return false
    end,
    toolOwned = toolOwned,
    hasGear = function(id) return bag.built[id] ~= nil or bag.count(id) > 0 end,
    animals = critters.list,
    bugs = catching.bugs,
  }
end

-- what the Saturday market (src/farmers_market.lua) needs from the rest of the game
farmersMarket.hooks = {
  count = picked, take = takePicked, give = givePicked,
  pay = function(dollars) market.money = market.money + dollars end,
}

-- Everything that makes up a saved game, as one plain table.
-- (Weather, seasons and where branches lie come from the day number,
-- so they don't need saving.)
local function gatherSave()
  syncFreshness()
  return {
    day = day.number,
    farm = farm.saveData(),
    bag = { items = bag.items, built = bag.built },
    pickups = pickups.list,
    water = state.water,
    toolIndex = state.toolIndex,
    carried = state.carried,
    learned = state.learned,               -- tools learned as skills (the broadfork)
    speedIndex = state.speedIndex,
    beeHotel = state.beeHotel or false,   -- false = built but not set down yet
    plough = state.ploughOrder or false,  -- a field the neighbour will plough tomorrow
    boxes = house.saveData(),              -- boxes of junk already sorted in the house
    animals = critters.saveData(),         -- trust and who's tame, by animal ID
    seed = state.seed,                     -- what the seed pouch plants
    market = market.saveData(),            -- money, the stand, seed orders
    deterrents = deterrents.saveData(),    -- scarecrows: where, and since which day
    usedTo = deterrents.saveUsed(),        -- kinds of deterrent each animal is used to
    catching = catching.saveData(),        -- what's in the crate, bugs netted
    villagers = villagers.saveData(),      -- friendships, by villager ID
    explored = chunks.saveData(),          -- where the area map's fog has lifted
    quests = quests.saveData(),            -- tasks: by task ID (data/quests.lua)
    hero = state.hero or "thea",
    heroName = state.heroName,             -- the name they typed; nil = the hero's own
    wardrobe = wardrobe.saveData(),        -- clothes owned and worn, by outfit ID
    freshness = freshness.saveData(),      -- the day each picked crop was picked, by crop ID
    farmersMarket = farmersMarket.saveData(),  -- reputation and the wheelbarrow, by crop ID
    plants = plants.saveData(),            -- picked shrubs and sap taps, by "col,row"
    guide = guide.saveData(),              -- the field guide: IDs of everything found
    stats = stats.saveData(),              -- Thea's old job, stats and experience
    seedlings = require("src.seedlings").saveData(),   -- trays on the potting bench, and who bought what
    hens = hens.saveData(),
    bees = bees.saveData(),                -- the beehive: where, its bees, its honey
  }
end

local function applySave(data)
  if data.beeHotel == nil and data.bag.built and data.bag.built["base.bee_hotel"] then data.beeHotel = OLD_BEE_HOTEL end
  require("src.farm_move").update(data)    -- before version 7 the farm was laid out another way
  day.number = data.day
  state.hero = heroes[data.hero or ""] and data.hero or "thea"
  state.heroName = require("src.hero_page").cleanName(data.heroName)   -- older saves: nil
  player.hero = state.hero
  wardrobe.loadData(data.wardrobe)       -- older saves: the painted sky-blue shirt
  wardrobe.apply(state.hero)
  weather.setDay(day.number)
  stats.loadData(data.stats)             -- older saves: no old job, and the free points to spend
  -- version 1 saves made before the trees (they have no beeHotel entry)
  -- remember plots by list position, back when tree tiles were plots too
  farm.loadData(data.farm, data.version == 1 and data.beeHotel == nil, data.version)
  bag.items = data.bag.items or {}
  bag.built = data.bag.built or {}
  state.beeHotel = data.beeHotel or nil
  state.placing = false
  state.ploughOrder = data.plough or nil      -- older saves: none booked
  house.loadData(data.boxes)                  -- older saves: every box still full
  deterrents.loadData(data.deterrents)   -- older saves have none
  hens.loadData(data.hens)
  bees.loadData(data.bees)               -- older saves: no hive yet
  deterrents.loadUsed(data.usedTo)       -- older saves: the raccoon isn't used to anything yet
  applyUpgrades()
  pickups.list = data.pickups or {}
  state.water = math.min(data.water or state.canCapacity, state.canCapacity)
  state.carried = data.carried or { "base.scythe", "base.broadfork" }
  state.learned = data.learned
  if not state.learned then
    -- older saves (before the shovel-and-can start, 2026-12-09) keep every
    -- tool: the broadfork is known, and the shed counts as cleared
    state.learned = { ["base.broadfork"] = true }
    farm.rebuilt[SHED] = true
    for _, rep in ipairs(map.repairs) do                 -- the fence and the dock are whole
      if rep.kind == "fence_gap" or rep.kind == "dock" then farm.rebuilt[rep.id] = true end
    end
  end
  state.toolIndex = data.toolIndex or 1
  state.speedIndex = math.min(data.speedIndex or farming.startSpeed, #farming.speeds)
  require("src.encounter").stop(false)
  critters.loadData(data.animals, data.day)   -- older saves have none: the barn cat starts tame
  catching.loadData(data.catching)            -- older saves have none: nothing caught yet
  villagers.loadData(data.villagers)          -- older saves: nobody met yet
  -- (before version 5 the area map had another shape, so what was explored
  -- of it starts over: only home and the town are known)
  chunks.loadData(data.version >= 5 and data.explored or nil)
  state.seed = crops[data.seed or ""] and data.seed or "base.carrot"
  market.loadData(data.market)      -- older saves: starting money and carrot seeds
  quests.loadData(data.quests, data.day)   -- older saves: the first tasks start now
  freshness.loadData(data.freshness)       -- older saves: everything picked counts as picked today
  farmersMarket.loadData(data.farmersMarket)   -- older saves: a new market-goer
  require("src.seedlings").loadData(data.seedlings)   -- older saves: an empty bench
  plants.loadData(data.plants)             -- older saves: nothing picked or tapped yet
  guide.loadData(data.guide)               -- older saves: found again as Thea looks around
  syncFreshness()
  villagers.marketDay = farmersMarket.isMarketDay(day.number)
end

-- Save, and say so (or say plainly if it didn't work)
local function saveGame()
  local ok, err = save.write(gatherSave())
  if not ok then
    print("Save failed: " .. tostring(err))   -- shows in ports/thea/log.txt on the handheld
    return "(The game couldn't be saved this time.)"
  end
  state.hasSave = true
  return "Game saved."
end

-- What src/quests.lua needs to know about the rest of the game
local function vegCount()
  local n = farm.carrots
  for id in pairs(crops) do
    if id ~= "base.carrot" then n = n + bag.count(id) end   -- carrots are counted on their own
  end
  return n
end

quests.hooks = {
  -- how much of a step is done already, before the task came along
  already = function(step)
    local what = step.what
    if step.kind == "sort" then return house.sortedCount() end
    if step.kind == "shed" then return farm.rebuilt[SHED] and 1 or 0 end
    if step.kind == "tame" then
      local a = critters.get(what)
      return (a and a.tame) and 1 or 0
    end
    if step.kind == "craft" then
      if bag.built[what] or bag.count(what) > 0 then return 1 end
      for _, d in ipairs(deterrents.list) do if d.id == what then return 1 end end
      return 0
    end
    if step.kind == "place" then
      for _, d in ipairs(deterrents.list) do
        if d.id == what or (type(what) == "table" and (d.id == what[1] or d.id == what[2])) then return 1 end
      end
      return 0
    end
    if step.kind == "cook" then return bag.count(what) end
    if step.kind == "stall" then return farmersMarket.lastMarket > 0 and 1 or 0 end
    if step.kind == "net" then
      local n = 0
      for _ in pairs(catching.bugs) do n = n + 1 end
      return n
    end
    return 0
  end,
  -- testing mode (data/testing.lua) can switch off animals or bugs: skip those steps
  skip = function(step)
    if not step.needs then return false end
    if step.needs == "insects" then return testing.on and testing.insects == false end
    return critters.get(step.needs) == nil
  end,
  reward = function(q)
    local r = q.reward
    if not r then return end
    if r.money then market.money = market.money + r.money end
    for _, it in ipairs(r.items or {}) do bag.add(it[1], it[2]) end
    for id, n in pairs(r.friends or {}) do
      local v = villagers.get(id)
      if v then v.friendship = v.friendship + n end
    end
  end,
  say = sayNext,
  did = stats.event,                     -- jobs that count for tasks also teach Thea something
  have = function(what)
    if what == "veg" then return vegCount() end
    if what == "base.carrot" then return farm.carrots end
    return bag.count(what)
  end,
  -- running totals some tasks wait for (data/quests.lua "needs")
  tally = function(name)
    if name == "standSold" then return market.sold end
    return 0
  end,
  take = function(what, n)
    if what ~= "veg" then
      if what == "base.carrot" then farm.carrots = farm.carrots - n else bag.take(what, n) end
      return
    end
    -- any vegetables: carrots first, then whatever else is in the bag
    local c = math.min(n, farm.carrots)
    farm.carrots, n = farm.carrots - c, n - c
    for id in pairs(crops) do
      if n <= 0 then break end
      if id ~= "base.carrot" then
        local k = math.min(n, bag.count(id))
        if k > 0 then bag.take(id, k); n = n - k end
      end
    end
  end,
}
local function fitScreen(w, h)
  if touch.on and love.window.getSafeArea then
    local x, y, safeW, safeH = love.window.getSafeArea()
    if x and y and safeW and safeH then
      screen.fit(w, h, { x = x, y = y, w = safeW, h = safeH }, true)
      return
    end
  end
  screen.fit(w, h, nil, touch.on)    -- phones: the world fills a wide screen
end

-- How sharp to draw the world (canvas pixels per world unit): 2 normally.
-- The speed tests can ask for 1 (perfRes), and so does a phone whose game
-- picture is under 480 real pixels tall (screenRes): drawing at 2 there only
-- makes a big picture that is shrunk straight away, which slows phones down.
local perfRes, screenRes = 2, 2

-- Fit the picture to the window, and remake the world's canvas if its shape
-- or sharpness changed
local function refit(w, h)
  fitScreen(w, h)
  screenRes = (touch.on and screen.H * screen.scale < 480) and 1 or 2
  local changed = math.min(perfRes, screenRes) ~= RES
  RES = math.min(perfRes, screenRes)
  if canvas and (changed or canvas:getWidth() ~= math.floor(BASE * RES * screen.W / screen.H + 0.5)) then
    makeCanvases()
  end
end

function love.load()
  love.graphics.setDefaultFilter("nearest", "nearest")   -- crisp pixels, no blur
  touch.init()
  refit()                                               -- fit inside the phone's safe area when needed
  if touch.on then installTouchMode() end
  sprites.load()
  hud.load()
  title.load()
  makeCanvases()
  player.energy = stats.energyMax()
  farm.setup()
  state.hasSave = save.load() ~= nil
  local options, optionsErr = save.loadOptions()
  state.options = options
  state.optionsNote = optionsErr and ("Options could not be loaded: " .. tostring(optionsErr)) or nil
  if optionsErr then print(state.optionsNote) end
  if testing.on and testing.quickStart then quickStart() end
end

-- How much energy an action takes (0 if it's free)
-- (action can also be a key of its own, like "digOver" for the shovel on farmland)
local function energyCost(action)
  if testing.on and testing.freeEnergy then return 0 end   -- testing mode (data/testing.lua)
  return stats.energyCost(farming.energyCost[action] or 0)   -- (less with Strength)
end

-- Work out what the A button would do right now, so we can show it
-- on screen before the player presses anything.
-- Order matters: a raccoon nearby comes first, then the bed and the well,
-- then the field.
-- Older saves kept a square field as { col, row, size }
local function fieldSize(f)
  return f.w or f.size, f.h or f.size
end

-- What Thea sees when she looks at something in a wild place. A look can be
-- one line, or a table with a line for "any" time and others that replace
-- it in the morning, the evening, at night or in winter (data/places.lua).
local function lookText(look)
  if type(look) == "string" then return look end
  local h, season = day.hour, day.season().key
  if season == "winter" and look.winter then return look.winter end
  if day.darkness() > 0.3 and look.night then return look.night end
  if h >= 18 and look.evening then return look.evening end
  if h < 10 and look.morning then return look.morning end
  return look.any
end

-- Has Thea been asked to join the Saturday market? (the task
-- base.q_market in data/quests.lua; older saves that already sold there count)
local function marketInvited()
  local st = quests.status["base.q_market"]
  return (st and st.state ~= "waiting") or farmersMarket.lastMarket > 0
end

-- What A (and B) do at a market table
local function stallTarget(col, row)
  local t = { kind = "stall", col = col, row = row }
  local mine = col == marketData.stall[1] and row == map.regions.village.first - 1 + marketData.stall[2]
  if mine and not marketInvited() then
    t.note = villagers.marketDay and "An empty table. It's kept for growers the market asks to join... one day, maybe."
      or "A market table. They fill up on Saturdays."
    return t
  end
  if not mine then
    t.note = villagers.marketDay and "Someone's market table" or "A market table. They fill up on Saturdays."
    return t
  end
  if farmersMarket.stall then
    local front = farmersMarket.front()
    local onTable = math.floor(farmersMarket.fullness() * marketData.crates * marketData.crateHolds + 0.5)
    if front then
      t.label = "Serve: " .. farmersMarket.wantsText(front.wants)
      t.bHint = "Fill crates"
    elseif #farmersMarket.barrow > 0 then
      t.label = "Fill crates"
    end
    t.note = "On the table " .. onTable .. ", in the barrow " .. #farmersMarket.barrow
    return t
  end
  if not farmersMarket.isMarketDay(day.number) then
    t.note = "My market table. Saturdays, 8 AM to 1 PM... I hope people stop by."
  elseif farmersMarket.lastMarket == day.number then
    t.note = "Market's done for today. Next Saturday, then."
  elseif day.hour < marketData.setUp then
    t.note = "Bit early. I can set up from " .. marketData.setUp .. " AM."
  elseif day.hour >= marketData.closes then
    t.note = "Everyone's packed up. Next Saturday!"
  else
    t.label = "Set up your stall"
    if not bag.built["base.wheelbarrow"] then t.note = "No wheelbarrow... I'll just bring what I can carry" end
  end
  return t
end

-- How fast crops grow right now: the season (0 in frozen winter) and the weather
local function growRate()
  local rate = day.season().grow * (weather.today.grow or 1)
  if testing.on then rate = rate * testing.growthSpeed end   -- testing mode (data/testing.lua)
  return rate
end

require("src.town_doors")      -- (sets map.doorLocked: town doors keep hours)
local function findTarget()
  -- carrying a crate (both hands): A lets the animal go, nothing else
  if catching.crate then
    local name = catching.crateName()
    local fc, fr = player.facingTile()
    local t = { kind = "crate", col = fc, row = fr }
    if catching.atGate(player) then
      t.label = "Let the " .. name .. " go"
    elseif map.isInside(player.feetTile()) then
      t.note = "The " .. name .. " is grumbling in the crate. Better take it outside"
    elseif catching.crate == raccoon.id then
      t.note = "I should carry this raccoon to the gate in the fence"
    elseif not map.isSolid((fc - 0.5) * map.TILE, (fr - 0.5) * map.TILE)
        and map.heightAt(fc, fr) >= 0 and fr <= map.farmRows then
      t.label = "Let it live here"
      t.note = "Or I could take it to the gate and let it go"
    end
    return t
  end
  if tins[state.placing] then
    local col,row = player.facingTile()
    local rep = map.repairAt(col,row)
    local id = rep and rep.id
    local why = farm.paintProblem(id,state.placing)
    return {kind="paint", id=id, col=col, row=row, note=why,
      label=not why and "Paint "..tins[state.placing].colour or nil}
  end
  -- the rowboat (src/boat.lua): in it, A steps out onto the land she faces;
  -- beside it, A gets in
  do
    local boat = require("src.boat")
    local fc, fr = player.facingTile()
    if boat.aboard then
      -- the tile she faces, or (facing across a corner) the one beside or
      -- ahead of her that way: the first one that's dry land she can stand on
      local vx, vy = player.facingVector()
      local c, r = player.feetTile()
      local sx, sy = vx > 0.3 and 1 or vx < -0.3 and -1 or 0, vy > 0.3 and 1 or vy < -0.3 and -1 or 0
      -- (and failing that, any side: she faces the bow, but can step out either side)
      for _, t in ipairs({ { fc, fr }, { c + sx, r }, { c, r + sy }, { c - 1, r }, { c + 1, r }, { c, r - 1 }, { c, r + 1 } }) do
        local tc, tr = t[1], t[2]
        if not boat.water(tc, tr) and not map.isSolid((tc - 0.5) * map.TILE, (tr - 0.5) * map.TILE)
            and map.letter(tc, tr) ~= "W" and map.heightAt(tc, tr) >= 0 then
          return { kind = "boat", col = tc, row = tr, label = "Step out" }
        end
      end
      return { kind = "boat_none", col = fc, row = fr }
    elseif boat.near(player.x, player.y) then
      return { kind = "boat", col = fc, row = fr, label = "Get in the boat" }
    end
  end
  if raccoon.inReach(player) then
    return { kind = "raccoon", label = "Shoo" }
  end
  -- an animal close by: pet a friend, or offer a carrot to a wild one
  local animal = critters.inReach(player)
  if animal then
    local t = { kind = "critter", animal = animal }
    if animal.tame then
      if animal.def.job and animal.def.training then
        local training = animal.def.training
        if animal.lastLesson == day.number
            or (animal.skill or 0) >= (training.maxSkill or 0) then
          t.label = "Pet " .. (animal.nickname or "the " .. animal.def.name:lower())
        elseif farm.carrots > 0 then
          t.label = "Practise (carrot)"
        else
          t.label = "Need a carrot"
          t.note = "It'd practise better with a carrot as a treat"
        end
      else
        t.label = "Pet " .. (animal.nickname or "the " .. animal.def.name:lower())
      end
    elseif animal.def.rescue then
      if animal.fedDay == day.number then t.note = "Another carrot tomorrow."
      elseif farm.carrots > 0 then t.label = "Offer a carrot"
      else t.note = "Bring a carrot for the raccoon." end
    elseif farm.carrots < 1 and animal.trust > 0 and stats.has("base.gentle_hands") then
      -- the Gentle Hands skill: a wild one that knows her lets her pet it, once a day
      t.bHint = "Tire out"
      if animal.gentleDay == day.number then t.note = "It let me pet it today. That's a lot for a wild one"
      else t.label, t.gentle = "Pet gently", true end
    elseif farm.carrots > 0 then
      t.label = "Offer a carrot"
      t.bHint = "Tire out"
      if animal.state == "resting" then t.note = "It looks worn out. Food would mean a lot right now" end
    else
      t.bHint = "Tire out"
      t.note = "Maybe a carrot would win it over?"
    end
    return t
  end
  local tool = currentTool()
  local fc, fr = player.facingTile()
  local letter = map.letter(fc, fr)

  -- the village: someone to talk to, a building's door, or the notice board
  local person = villagers.inReach(player)
  if person then
    -- someone who bought a seedling has news of it (not before they've met)
    local pot = (person.def.townsfolk or person.chats > 0) and require("src.seedlings").askAbout(person.id)
    return { kind = "villager", villager = person, askSeedling = pot ~= nil and pot ~= false,
             label = pot and ("Ask about the " .. pot) or "Talk to " .. person.def.name,
             note = not person.def.townsfolk and villagers.levelName(person) or nil }
  end
  -- a fallen fence span, the old dock, pump or cold frames (data/repairs.lua),
  -- or junk lying in the grass (data/clutter.lua)
  local job = repairs.target(fc, fr, player.energy, energyCost)
  if job then return job end
  -- the market tables on the green: Thea's stall on Saturdays (src/farmers_market.lua)
  if letter == "!" then return stallTarget(fc, fr) end
  -- a locked town door (src/town_doors.lua: opening hours, friends' homes)
  if letter == "D" and map.doorLocked(fc, fr) then
    local why = require("src.town_doors").lockedWhy(map.doorAt(fc, fr).region)
    return { kind = "locked", col = fc, row = fr, label = "Knock", text = why }
  end
  local building = map.buildingAt(fc, fr)
  -- a town shop's counter (data/interiors.lua): it does what knocking at
  -- the front used to (the shop, while it's open)
  local counter = letter == "(" and map.regions[map.regionOfRow(fr) or ""]
  if counter and counter.building then building = counter.building end
  if building and building.def and map.isRuined(building.def) then
    if building.def.ruin == "broken" then
      -- the garden shed: shift the fallen boards from its door
      local t = { kind = "ruin", building = building.def, col = fc, row = fr, note = building.def.name }
      if player.energy < energyCost("clearShed") then t.note = "I'm too tired. I need a rest in bed"
      else t.label = "Clear the door" end
      return t
    end
    -- a burnt-out farm building: only its foundation is left (data/places.lua "ruin")
    return { kind = "ruin", building = building.def, col = fc, row = fr, label = "Look", note = building.def.name }
  end
  if building and building.def and building.def.toolShed then
    return { kind = "rack", col = fc, row = fr, label = "Swap tools", note = building.def.name }
  end
  if building then
    local def = building.def
    local keeper = building.region == "village" and villagers.keeperOf(building.number) or nil
    local open = keeper and villagers.atWork(keeper)
    -- the hardware store keeps set hours instead (data/hardware.lua)
    if def.shop == "hardware" then open = day.hour >= hardware.open and day.hour < hardware.close end
    return { kind = "building", building = def, number = building.number, keeper = keeper, open = open,
             label = counter and (open and def.shop and "Shop" or "Ring the bell")
                     or ((open and def.shop) and "Go in" or "Knock"), note = def.name }
  end
  if letter == "N" then return { kind = "notice", col = fc, row = fr, label = "Read the notice board" } end
  -- something to look at in the neighbouring farms and wild areas
  if placesData.looks[letter] then
    return { kind = "look", col = fc, row = fr, label = "Look", letter = letter, text = lookText(placesData.looks[letter]) }
  end

  -- a branch or stone on the ground: any tool can pick it up
  local pickup = pickups.at(fc, fr) or pickups.at(player.feetTile())
  if pickup then
    return { kind = "pickup", pickup = pickup, col = pickup.col, row = pickup.row,
             label = pickups.label(pickup) }
  end

  -- the bee hotel: set it down on a free spot, or pick it up to move it
  local hotel = state.beeHotel
  if hotel and hotel.col == fc and hotel.row == fr then
    return { kind = "hotel", col = fc, row = fr, label = "Move bee hotel" }
  end
  if hens.coop and hens.coop.col==fc and hens.coop.row==fr then
    local n = hens.ready()
    return {kind="coop",col=fc,row=fr,label=n>0 and "Gather eggs ("..n..")" or "Move coop"}
  end
  -- the beehive: take the spare honey, or pick it up to move it. The label
  -- says how the bees are doing.
  local hive = bees.hive
  if hive and hive.col == fc and hive.row == fr then
    local jars = bees.ready()
    if jars >= 1 then return { kind = "hive", col = fc, row = fr, label = "Take honey (" .. jars .. ")" } end
    local how
    if not bees.colony then how = bees.ordered and "bees coming tomorrow" or "no bees yet"
    elseif day.season().frozen then how = "bees wintering"
    else how = "honey " .. math.floor(bees.honey) .. ", bees keep " .. beeData.share end
    return { kind = "hive", col = fc, row = fr, label = "Move hive (" .. how .. ")" }
  end
  -- a scarecrow or wind chime: pick it up to move it. Its label says when
  -- the raccoon is getting used to it (see data/deterrents.lua)
  local scarecrow = deterrents.at(fc, fr)
  if scarecrow then
    local name = deterrentDefs[scarecrow.id].name:lower()
    local strength = deterrents.strength(scarecrow, day.number, raccoon.id)
    local label = "Move " .. name
    if deterrents.wariness(raccoon.id, deterrentDefs[scarecrow.id].kind) <= 0 then
      label = label .. " (raccoon's used to these)"
    elseif strength <= 0 then label = label .. " (worn off)"
    elseif strength < 1 then label = label .. " (wearing off)" end
    return { kind = "deterrent", deterrent = scarecrow, col = fc, row = fr, label = label }
  end
  -- the mailbox: seed orders come here; the farm stand: sell produce
  if letter == "Q" then
    return { kind = "mailbox", col = fc, row = fr,
             label = market.hasMail() and "Collect mail" or "Seed catalogue" }
  end
  if letter == "S" then
    return { kind = "stand", col = fc, row = fr, label = "Farm stand" }
  end
  -- the tool rack by the house: swap big tools
  if letter == "R" then
    return { kind = "rack", col = fc, row = fr, label = "Swap tools" }
  end

  -- a shrub (data/plants.lua): pick what's in season, or have a look.
  -- Facing one writes it into the field guide.
  local plant = map.plantAt(fc, fr)
  if plant and plant.def.form == "shrub" then
    guide.see(plant.id)
    local t = { kind = "plant", plant = plant, col = fc, row = fr }
    local g, name = plant.def.gives, plant.def.name
    local ok, why = plants.canPick(plant, day.number)
    if ok then t.label = "Pick " .. items[g.item].name:lower()
    elseif why == "picked" then t.note = "I picked this " .. name .. " not long ago. Give it a few days"
    elseif g then t.note = "A " .. name .. ". " .. items[g.item].name .. ": " .. plants.whenText(g)
    else t.note = "A " .. name .. ". I'll jot it in my field guide (Start)" end
    return t
  end

  -- a tree: tap it for sap, gather its nuts or fruit, or chop it with the
  -- axe; a stump grows back by itself
  if map.isTree(fc, fr) then
    local t = { kind = "tree", col = fc, row = fr }
    local def = map.treeDef(fc, fr)
    local name = def.name
    guide.see(def.id)
    local stump = farm.isStump(fc, fr)
    local tap = not stump and plants.tapAt(fc, fr)
    local running = not stump and plants.sapRunning(def.id, day.number)
    local pickOk = plant and not stump and plants.canPick(plant, day.number)
    if tap then
      -- a tap and pail on it: empty the pail, or take the tap down when the sap's stopped
      if tap.sap > 0 then t.label, t.tapAction = "Collect sap (" .. tap.sap .. " pails)", "collect"
      elseif plants.sapRunning(tap.tree, day.number) then t.note = "Drip... drip. The pail will fill by tomorrow"
      else t.label, t.tapAction = "Take the tap down", "remove" end
      return t
    end
    if running and bag.count("base.sap_tap") > 0 then
      t.label, t.tapAction = "Tap the " .. name, "set"
      return t
    end
    if pickOk then
      t.label, t.pick = "Gather " .. items[plant.def.gives.item].name:lower(), plant
      return t
    end
    if stump then t.note = "A " .. name .. " stump. It'll sprout again, given time"
    elseif running and tool.action ~= "chop" then
      t.note = "The " .. name .. "'s sap is running! Dad always tapped them... I could make a tap and pail (X)"
    elseif plant and plant.def.gives and tool.action ~= "chop" then
      t.note = "A " .. name .. ". " .. items[plant.def.gives.item].name .. ": " .. plants.whenText(plant.def.gives)
    elseif tool.action ~= "chop" then t.note = "A " .. name .. ". I'd need the axe to bring it down (L / R)"
    elseif player.energy < energyCost("chop") then t.note = "I'm too tired. I need a rest in bed"
    else
      local done = (farm.treeState(fc, fr) or { chops = 0 }).chops or 0
      t.label = "Chop (" .. (farming.tree.chops - done) .. ")"
    end
    return t
  end

  if letter == "B" then
    return { kind = "bed", col = fc, row = fr, label = "Sleep" }
  end
  if letter == "K" then
    return { kind = "stove", col = fc, row = fr, label = "Cook" }
  end
  -- a box of junk in the house: sort through it
  if house.boxAt(fc, fr) then
    local t = { kind = "box", col = fc, row = fr, label = "Sort the box" }
    if player.energy < houseData.energy then t.label, t.note = nil, "I'm too tired. I need a rest in bed" end
    return t
  end
  -- the potting bench in the greenhouse: seedlings (src/seedlings.lua)
  if letter == ";" then
    local n = require("src.seedlings").ready()
    return { kind = "bench", col = fc, row = fr, label = n > 0 and "Pot up seedlings (" .. n .. ")" or "Potting bench" }
  end
  -- the rest of the furniture: have a look
  local houseLook = houseData.looks[letter] or require("data.farmhouse").looks[letter]   -- (the bathroom, stairs, rotten boards)
  if map.isInside(fc, fr) and houseLook then
    return { kind = "look", col = fc, row = fr, label = "Look", text = houseLook }
  end

  -- a pond works like the well, as long as Thea isn't holding the shovel or earth
  local facingPlot = farm.plotAt(fc, fr)
  local pond = farm.isWater(facingPlot) and tool.action ~= "dig" and tool.action ~= "pile"
  local pump = facingPlot and farm.standingOn(facingPlot) == "pump"     -- (mended: a broken one is a repair)
  if letter == "w" or letter == "u" or pond or pump then
    local t = { kind = "well", col = fc, row = fr }
    if tool.id ~= "base.watering_can" then
      t.note = pond and "The pond. I could fill the can here, or reshape it with the shovel"
        or (pump and "Dad's old pump. I could fill the can here")
        or (letter == "u" and "The kitchen sink. I could fill the can here")
        or "The well. I could fill the can here"
    elseif state.water >= state.canCapacity then t.note = "The can's already full"
    else t.label = "Fill" end
    return t
  end

  if state.placing == "base.field_stakes" and not map.isInside(fc, fr) then
    -- marking a new field: first one corner stake, then the opposite corner
    local first = state.stakeA
    if not first then
      local p = farm.plotAt(fc, fr)
      local t = { kind = "stakes", col = fc, row = fr, bHint = "Cancel",
                  field = { col = fc, row = fr, w = 1, h = 1 } }
      if p and farm.canApply({ type = "plough", plot = p.id }) then t.label = "Set the first corner stake"
      else t.note = "The field needs open ground" end
      return t
    end
    local f = farm.fieldBetween(first, fc, fr, farming.plough.maxSide)
    local t = { kind = "stakes", col = fc, row = fr, field = f, bHint = "Move first stake" }
    local n = 0
    for c = f.col, f.col + f.w - 1 do
      for r = f.row, f.row + f.h - 1 do
        local p = farm.plotAt(c, r)
        if p and farm.canApply({ type = "plough", plot = p.id }) then n = n + 1 end
      end
    end
    t.tiles, t.cost = n, farming.ploughCost(n)
    if n < 1 then t.note = "Nothing here to plough"
    elseif market.money < t.cost then t.note = f.w .. " x " .. f.h .. " would cost $" .. t.cost .. ". More than I have"
    else t.label = "Set the far corner: " .. f.w .. " x " .. f.h .. ", $" .. t.cost end
    return t
  end
  if state.placing and not map.isInside(fc, fr) then
    local spot = farm.plotAt(fc, fr)
    local t = { kind = "place", col = fc, row = fr, bHint = "Later" }
    if state.placing=="base.coop" and (not spot or farm.standingOn(spot) or map.isSolid((fc-0.5)*map.TILE,(fr-0.5)*map.TILE)) then
      t.note = "The hens need an open patch."
      return t
    end
    if (farm.coverDefs[state.placing] or {}).w then      -- a poly tunnel: it stretches away from her
      local pc, pr = player.feetTile()
      local c, r = farm.polyTunnelSpot(state.placing, pc, pr, fc, fr)
      t.note = farm.polyTunnelProblem(state.placing, c, r)
      if not t.note then
        t.corner, t.label = farm.plotAt(c, r), "Set " .. placingName(state.placing) .. " here"
      end
    elseif farm.coverDefs[state.placing] then      -- a cold frame or tunnel section (data/covers.lua)
      if spot and farm.canApply({ type = "cover", plot = spot.id, cover = state.placing }) then
        t.label = "Set " .. placingName(state.placing) .. " here (" .. bag.count(state.placing) .. ")"
      elseif spot and farm.underCover(spot) then t.note = "This bit is covered already"
      elseif spot and farm.isTall(spot) then t.note = "Too tall to cover. I should mow it first"
      else t.note = "It won't fit here" end
    elseif spot and not spot.crop and not spot.blocked and not spot.vineOf and not farm.isWater(spot)
        and not farm.underCover(spot) then t.label = "Set " .. placingName(state.placing) .. " here"
    else t.note = "I need an empty patch of ground for this" end
    return t
  end

  -- Generous: the plot she faces, or else the one she's standing on
  local plot = facingPlot or farm.plotAt(player.feetTile())
  if not plot then return { kind = "none", col = fc, row = fr } end

  local t = { kind = "plot", plot = plot, col = plot.col, row = plot.row }
  local soil = plot.soil
  if farm.isReady(plot) then
    t.label, t.action = "Pick x" .. farm.yield(plot), "harvest"   -- any tool can pick
    if tool.action == "fork" and crops[plot.crop].root then       -- the fork lifts roots whole
      t.label = "Lift x" .. farm.yield(plot) + farming.forkBonus
    end
    local pair = farm.helped(plot)
    if pair then t.note = pair.reason end
    if plot.ribbon == 0 then
      t.label, t.action = "Gather seed", "gatherSeed"
      t.note = "I'll put these in one of Mum's envelopes."
    elseif plot.ribbon then
      t.note = "I can still pick it. Seed in "..plot.ribbon..(plot.ribbon == 1 and " morning." or " mornings.")
    elseif plot.weeds then
      t.bHint = "Weed"
    elseif plot == facingPlot and farm.canApply{type="saveSeed", plot=plot.id} then
      t.bHint, t.saveSeed = "Save seed", true
      t.note = "I remember Mum's little seed envelopes."
    end
    return t
  end
  local underFoot = plot ~= facingPlot
  -- the shovel lifts a cold frame or tunnel section off again
  local poly = farm.polyTunnelAt(plot.col, plot.row)
  if poly and farm.polyTunnelAt(player.feetTile()) == poly then
    -- inside a poly tunnel the shovel only digs the soil over
    if tool.action == "pile" or (tool.action == "dig" and (plot.crop or (soil ~= "hard" and soil ~= "grass"))) then
      t.note = tool.action == "pile" and "No piling earth in here" or "This is dug over already"
      if plot.crop then t.note = "Something is growing here" end
      return t
    end
  elseif farm.underCover(plot) and (tool.action == "dig" or tool.action == "pile") then
    if not plot.cover then t.note = "Mum's cold frame stays right here"
    elseif tool.action == "pile" then t.note = "No piling earth in here"
    elseif farm.canApply({ type = "uncover", plot = plot.id }) then
      t.kind, t.label = "cover", (poly and "Take down" or "Lift") .. " the " .. farm.coverDefs[plot.cover].short
    elseif poly then t.note = "I'll take it down once everything in there is picked"
    else t.note = "I'll move the frame once this is picked" end
    return t
  end
  if (tool.action == "dig" or tool.action == "pile") and underFoot then
    t.note = "Which bit of ground should I reshape?"
  elseif tool.action == "dig" and plot.field and (soil == "hard" or soil == "grass") and not plot.crop then
    -- on farmland the shovel digs the soil over, like a slower broadfork
    t.action, t.label, t.energyKey = "loosen", "Dig over", "digOver"
  elseif tool.action == "dig" then
    if plot.crop then t.note = "Something is growing here"
    elseif plot.height <= -1 then t.note = "This pond can't get any deeper"
    else
      t.action = "dig"
      t.label = plot.height == 0 and "Dig a pond" or "Dig down"
    end
  elseif tool.action == "pile" then
    if bag.count(tool.item) <= 0 then t.note = "I'm out of earth. I'll have to dig some up with the shovel"
    elseif plot.crop then t.note = "Something is growing here"
    elseif plot.height >= 2 then t.note = "That's as high as I can pile it"
    else
      t.action = "pile"
      t.label = (plot.height < 0 and "Fill in" or "Pile up") .. " (" .. bag.count(tool.item) .. " earth)"
    end
  elseif farm.isWater(plot) then
    t.note = "That's the pond"
  elseif tool.action == "fork" then
    t.note = "Dad's fork is for lifting carrots and onions, once they're ready"
  elseif tool.action == "mow" then
    if farm.isTall(plot) and tool.row and soil == "meadow" and not plot.crop then
      t.note = "Too thick for the mower. That's a job for the scythe"
    elseif farm.isTall(plot) and not plot.crop then t.action = "mow"
    elseif plot.crop then t.note = "Whoa, not my crop!"
    else t.note = "Already nice and short" end
  elseif tool.action == "loosen" then
    if not plot.field and not plot.crop then t.note = "Never been ploughed. I wonder if " .. farming.plough.who .. " still keeps horses... I could write to her (mailbox)"
    elseif (soil == "hard" or soil == "grass") and not plot.crop then t.action = "loosen"
    elseif farm.isTall(plot) then t.note = "Too tall to work. I should mow it first"
    elseif soil == "loose" then t.note = "Nicely loosened. Now the rake"
    elseif plot.crop then t.note = "Something is growing here"
    else t.note = "That's a bed already" end
  elseif tool.action == "rake" then
    if not plot.field and not plot.crop then t.note = "Never been ploughed. I wonder if " .. farming.plough.who .. " still keeps horses... I could write to her (mailbox)"
    elseif soil == "loose" and not plot.crop then t.action = "rake"
    elseif soil == "bed" then t.note = "Already raked smooth"
    elseif plot.crop then t.note = "Something is growing here"
    else t.note = "Dad always loosened the soil first. I could dig it over with the shovel" end
  elseif tool.action == "plant" then
    local young = tool.row and 0 or bag.count(state.seed .. "_seedling")     -- seedlings go in before seeds (the push seeder only takes seeds)
    if not plot.crop and market.seeds(state.seed) <= 0 and young <= 0 then
      t.note = "I'm out of " .. crops[state.seed].name:lower() .. " seeds. I could order more at the mailbox"
    elseif plot.vineOf then
      t.note = "Squash vines are growing here"
    elseif tool.row and not plot.crop and not farm.rowTile("plant", plot) then
      t.note = "The seeder needs loose soil to roll through. I should dig this over first"
    elseif not plot.crop then
      t.action, t.seedling = "plant", young > 0
      t.label = (tool.row and "Sow a row of " or "Plant ") .. crops[state.seed].name:lower()
        .. (young > 0 and " seedling (" .. young or " (" .. market.seeds(state.seed)) .. ")"
    else t.note = plot.wet > 0 and "Growing nicely..." or "Looks thirsty. Time for the can" end
  elseif tool.action == "water" then
    if not (plot.crop or soil == "bed") then t.note = "Only crops and raked beds need water"
    elseif state.water <= 0 then t.note = "The can's empty. Off to the well"
    else t.action = "water" end
  elseif tool.action == "mulch" then
    if bag.count(tool.item) <= 0 then t.note = "I'm out of mulch. I could make some (X)"
    elseif farm.isTall(plot) then t.note = "I should mow it first"
    elseif plot.mulched then t.note = "Already mulched"
    else t.action = "mulch"; t.label = "Mulch (" .. bag.count(tool.item) .. " left)" end
  end
  if plot.blocked then t.action, t.label, t.note = nil, nil, "Something's in the way" end
  if plot.vineOf and t.action ~= "water" and t.action ~= "mulch" then
    t.action, t.label, t.note = nil, nil, "Squash vines are growing here"
  end
  -- the Keen Eye skill: how the crop in front of her is doing
  if plot.crop and stats.has("base.keen_eye") then
    local hours = farm.hoursLeft(plot, growRate())
    t.note = crops[plot.crop].name .. ": " .. (plot.wet <= 0 and "thirsty. " or "")
      .. (hours and "Ready after about " .. math.max(1, math.floor(hours + 0.5)) .. " more hours of damp soil"
        or "Resting until spring")
  end
  -- winter: the ground is frozen solid
  if day.season().frozen and farm.freezes(plot) and (t.action == "loosen" or t.action == "rake" or t.action == "plant"
      or t.action == "dig" or t.action == "pile") then
    t.action, t.label, t.note = nil, nil, "Frozen solid. It'll have to wait for spring"
  end
  if t.action then
    if player.energy < energyCost(t.energyKey or t.action) then
      t.action, t.label = nil, nil
      t.note = "I'm too tired. I need a rest in bed"
    else
      t.label = t.label or tool.verb
    end
  end
  if plot == facingPlot and t.action == "plant" then t.note = farm.plantHint(plot, state.seed) end
  if plot.weeds then
    t.bHint = "Weed"
    if t.action or not t.note then t.note = "Weeds slow growth in poor soil. Mulch keeps new ones down." end
  elseif plot.helped and math.floor(love.timer.getTime()) % 12 < 4 then
    local pair = farm.helped(plot)
    if pair and (t.action or not t.note) then t.note = pair.reason end
  end
  return t
end

-- What each farm action looks like: Thea's animation and a burst of pixels,
-- timed to when the tool touches the ground
local function playActionEffect(action, plot, tool)
  local x, y = plot.x, plot.y
  local fx = player.facingVector()
  player.startAction(action == "harvest" and (tool and "fork" or "pick") or action, tool and tool.icon, tool and tool.held)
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
  elseif action == "dig" or action == "pile" then
    wait(0.35, function() effects.clods(x, y + 4) end)
    wait(0.5, function() effects.dust(x, y + 6) end)
  elseif action == "harvest" then
    for i = 1, farm.lastPicked or 1 do
      local crop = farm.lastPickedCrop
      wait((i - 1) * 0.12, function() effects.pickUp(x + (i - 2) * 6, y, crop) end)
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
  dig = "Dug a level down. +1 earth.",
  pile = "Piled the earth up a level.",
}

local function plantMessage(plot)
  local soilName = farming.soils[plot.soil].name
  return "In it goes, into " .. soilName .. ". Now a good drink of water, or it won't grow."
end

-- What Thea notices on the first morning of each season
local SEASON_NEWS = {
  spring = "Spring! I can smell the ground thawing.",
  summer = "Summer already. Long, warm days ahead.",
  autumn = "Autumn. The days are getting shorter... better make the most of them.",
  winter = "Winter. The ground's frozen solid until spring.",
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

local function wakeUp()
  state.scene, travel = "place", nil    -- she always wakes up at home
  villagers.newDay()
  -- The night passes: crops in wet ground keep growing until it dries
  local hoursAsleep = 24 - day.hour + stats.wakeHour()
  farm.season = day.season().key
  farm.passTime(hoursAsleep * farming.secondsPerHour, weather.today.dry * farming.nightDrying, growRate())
  -- If the raccoon hadn't come yet, it helped itself while Thea slept
  local raided = raccoon.raidWhileAsleep()
  -- remember why, before the new day clears it: a scarecrow it ignored, or one that scared it
  local passedBy = raided and raccoon.passedBy
  local scaredBy = raccoon.lastNight == "scared" and raccoon.scaredBy

  local seasonBefore = day.season()
  syncFreshness()                        -- what was picked yesterday counts as picked yesterday
  if farmersMarket.stall then farmersMarket.packUp(day.number) end   -- (never left up overnight)
  day.nextMorning()
  day.hour = stats.wakeHour()            -- (earlier with the Early Riser skill)
  stats.newDay()
  weather.setDay(day.number)
  raccoon.newDay(day.number, day.sunset(), weather.today.id, true)
  farm.regrowTrees(day.number)
  plants.newDay(day.number, weather.today)      -- sap drips into the pails on tapped trees
  local arrivals = hens.newDay(day.season().key)
  local beeNews = bees.newDay(beeContext, day.season().key, weather.today.rain)   -- honey from the flowers
  farm.growWild(day.season().frozen)
  critters.newDay(day.number)
  local jobNews = critters.morningJobs(day.season().frozen, day.number)   -- tame animals help out
  pickups.newDay(day.number, day.season().frozen, weather.today.wind)
  if weather.today.rain then farm.apply({ type = "rain", by = "weather" }) end
  -- a frosty or snowy night, or the first day of winter: tender crops die
  farm.season = day.season().key
  local frostNews
  if weather.today.id == "base.frost" or weather.today.snow or day.season().frozen then
    farm.apply({ type = "frost", by = "weather" })
    local lost = {}
    for id, n in pairs(farm.lastFrosted) do table.insert(lost, n .. " " .. crops[id].name:lower()) end
    if #lost > 0 then
      table.sort(lost)
      frostNews = "Frost in the night... I lost " .. table.concat(lost, ", ") .. ". Warm crops just can't take it."
    end
  end
  farm.apply({ type = "gardenMorning", day = day.number })
  -- the neighbour's horses plough the new field at dawn (one action per tile)
  local ploughNews
  if state.ploughOrder then
    local o, n = state.ploughOrder, 0
    local w, h = fieldSize(o)
    for c = o.col, o.col + w - 1 do
      for r = o.row, o.row + h - 1 do
        local p = farm.plotAt(c, r)
        if p and farm.apply({ type = "plough", plot = p.id, by = "neighbour" }) then n = n + 1 end
      end
    end
    state.ploughOrder = nil
    ploughNews = farming.plough.who .. "'s horses ploughed my new field at dawn (" .. n .. " tiles)! Time to rake it into beds."
  end
  -- produce past its keeping time goes on the compost (src/freshness.lua)
  local spoiled, spoiledN = {}, 0
  for id, n in pairs(freshness.spoil(day.number)) do
    takePicked(id, n)
    spoiled[id], spoiledN = n, spoiledN + n
  end
  local barrowSpoiled = farmersMarket.spoil(day.number)
  spoiledN = spoiledN + barrowSpoiled
  if spoiledN > 0 then bag.add("base.compost", spoiledN) end
  villagers.marketDay = farmersMarket.isMarketDay(day.number)
  local earned, buyers = market.overnight()      -- the stand's takings; seed orders arrive
  if earned > 0 then quests.event("earn", nil, earned) end
  if scaredBy then quests.event("turned") end   -- the raccoon turned back in the night
  quests.morning(day.number)             -- letters under the door
  guide.scan(guideContext())
  player.energy = stats.energyMax()
  player.x, player.y, player.facing = map.bedsideX, map.bedsideY, "down"
  player.action = nil
  -- Every morning the game saves (a small note shows at the top)
  state.saveNote, state.saveNoteTimer = saveGame(), 4
  local tip = weather.today.tip or "A mild day. Good for farming."
  if day.season() ~= seasonBefore then
    tip = SEASON_NEWS[day.season().key] .. " " .. (weather.today.tip or "")
  end
  if earned > 0 then tip = "The honour box at the stand has " .. market.dollars(earned) .. " in it! " .. tip end
  -- a note in the honour box from whoever took a seedling home
  local notes = {}
  for _, b in ipairs(buyers) do
    table.insert(notes, villagers.get(b.id).def.name .. " took a " .. crops[b.crop].name:lower() .. " seedling")
  end
  if #notes > 0 then
    tip = tip .. " There's a note in the box: " .. table.concat(notes, ", ") .. ". I'll have to ask how "
      .. (#notes > 1 and "they do." or "it does.")
  end
  local potted, pottedNames = require("src.seedlings").ready()
  if potted > 0 then tip = tip .. " The " .. pottedNames .. " seedlings on Mum's bench are ready." end
  if market.hasMail() then tip = tip .. " And the mail's come... seeds!" end
  if farmersMarket.isMarketDay(day.number) then
    tip = "Saturday! Market day on Bramblewick's green, 8 AM to 1 PM. " .. tip
  elseif farmersMarket.isMarketDay(day.number + 1) then
    tip = tip .. " Market's tomorrow. I should pick today and load the wheelbarrow at the stand."
  end
  if spoiledN > 0 then
    local names = {}
    for id, n in pairs(spoiled) do table.insert(names, n .. " " .. items[id].name:lower()) end
    if barrowSpoiled > 0 then table.insert(names, barrowSpoiled .. " in the wheelbarrow") end
    table.sort(names)
    tip = tip .. " Ugh, some produce went off (" .. table.concat(names, ", ") .. "). Into the compost scraps it goes."
  end
  if frostNews then tip = frostNews .. " " .. tip end
  if ploughNews then tip = ploughNews .. " " .. tip end
  if #jobNews > 0 then tip = tip .. " " .. table.concat(jobNews, " ") end
  if arrivals>0 then tip = tip..(arrivals==1 and " A new hen is here!" or " The new hens are here!") end
  if beeNews then tip = tip .. " " .. beeNews end
  if passedBy then
    say("Raccoon tracks, right past my " .. placingName(passedBy.id) .. "! " .. usedToAdvice(passedBy))
    state.morningTip = tip
  elseif raided then
    say("Raccoon tracks! It ate one of my crops in the night.")
    state.morningTip = tip
  elseif scaredBy and scaredBy.animal then
    say(guardName(scaredBy.id) .. " chased the raccoon off in the night. Good job!")
    state.morningTip = tip
  elseif scaredBy then
    say("Raccoon tracks by the " .. placingName(scaredBy.id) .. ", but it turned back. Phew, the crops are safe.")
    state.morningTip = tip
  else
    say("Morning! " .. tip)
  end
end

-- A note said aloud: add a full stop unless it already ends in . ! or ?
local function sentence(text)
  if text:match("[%.!%?]$") then return text end
  return text .. "."
end

-- A button: shoo, sleep, fill, or use the current tool on the field
local function pressA()
  if player.isBusy() then return end
  local target = state.target
  if target.kind == "paint" then
    local tin = state.placing
    if farm.apply{type="paint", id=target.id, tin=tin, col=target.col, row=target.row} then
      state.placing = false
      player.startAction("pick")
      say("There. Dad's old pump looks lovely in "..tins[tin].colour..".")
    else
      say(farm.paintProblem(target.id,tin))
    end
    return
  end
  if target.kind == "crate" then
    if not target.label then say(sentence(target.note or "")) return end
    local name = catching.crateName()
    player.startAction("pick")
    if catching.atGate(player) then
      catching.release(day.number)
      say("Off you go! The " .. name .. " dashes into the woods. That should keep it away a few nights.")
    else
      local x, y = (target.col - 0.5) * map.TILE, (target.row - 0.5) * map.TILE
      catching.letOut(x, y)
      effects.hearts(x, y - 14)
      say("The " .. name .. " sniffs about and settles in. I guess it lives here now. Maybe food will win it over.")
    end
    return
  end
  if target.kind == "stall" then
    if not target.label then if target.note then say(sentence(target.note)) end return end
    if not farmersMarket.stall then
      syncFreshness()
      local ok = farmersMarket.setUp(day.number, bag.built["base.wheelbarrow"])
      if ok then
        quests.event("stall")
        say("Crates out. People should come by from " .. marketData.opens .. " AM. (A serves, B fills the crates)")
      else
        say("Hmm, nothing to sell. I need to pick produce and load the wheelbarrow at the farm stand.")
      end
    elseif farmersMarket.front() then
      local words, paid = farmersMarket.serve(day.number)
      if paid and paid > 0 then quests.event("serve") end
      say(words)
    else
      local n = farmersMarket.refill()
      say(n > 0 and ("You fill the crates: " .. n .. " more on the table.") or "The crates are as full as they'll get.")
    end
    return
  end
  if target.kind == "villager" then
    local v = target.villager
    player.faceToward(v.x, v.y)
    if not v.def.townsfolk and v.talkedDay ~= day.number then stats.event("chat") end   -- once a day each
    -- how's the seedling she sold them? (src/seedlings.lua)
    local news = target.askSeedling and require("src.seedlings").ask(v.id) or nil
    local line, closer = villagers.talk(v, day.number, news)
    if news then
      effects.hearts(v.x, v.y - 14)
      if v.def.townsfolk then farmersMarket.addRep(require("data.seedlings").reputation) end
    end
    -- a task: they ask a favour, or Thea brings what they asked for
    -- (townsfolk too: the market farmer asks Thea to join the market)
    local taskLine = quests.talk(v.id)
    if taskLine then
      if news then sayNext(v.def.name .. ": \"" .. news .. "\"") end
      line = taskLine
    end
    say(v.def.name .. ": \"" .. line .. "\"")
    if closer then state.morningTip = "I think " .. v.def.name .. " and I are " .. villagers.levelName(v) .. " now." end
    return
  elseif target.kind == "building" then
    if target.open and target.building.shop == "seeds" then
      state.menu, state.menuIndex = "shop", 1          -- the general store: seeds to take home now
    elseif target.open and target.building.shop == "hardware" then
      state.menu, state.menuIndex = "hardware", 1      -- the hardware store: buy instead of crafting
    elseif target.open then
      say(target.keeper.def.name .. " is right outside. I should say hello!")
    else
      local hours = ""
      if target.keeper then
        for _, part in ipairs(target.keeper.def.day) do
          if part[3] == "work" then hours = " Open " .. part[1] .. ":00 to " .. part[2] .. ":00." end
        end
      end
      say(target.building.closed .. hours)
    end
    return
  elseif target.kind == "repair" then
    if not target.ready then say(target.look) return end
    farm.apply({ type = "rebuild", id = target.repair.id })
    repairs.pay(target.repair)
    player.energy = player.energy - energyCost("repair")
    -- (she may have been standing in the gap: step her out, onto the farm side)
    if target.repair.kind == "fence_gap" then
      player.unstick(27 * map.TILE, (map.regions.farm.first + 24) * map.TILE)
    end
    player.startAction("pick")
    effects.sparkle((target.col - 0.5) * map.TILE, (target.row - 1) * map.TILE)
    say(target.done)
    stats.event("repair")
    return
  elseif target.kind == "clutter" then
    if not target.label then return end
    local def = target.clutter.def
    farm.apply({ type = "clear", id = target.clutter.id })
    player.energy = player.energy - energyCost("clear")
    if def.gives then bag.add(def.gives[1], def.gives[2]) end
    if def.money then market.money = market.money + def.money end
    player.startAction("pick")
    effects.sparkle((target.col - 0.5) * map.TILE, (target.row - 1) * map.TILE)
    say(def.said)
    stats.event("clear")
    return
  elseif target.kind == "ruin" and target.building.ruin == "broken" then
    if not target.label then return end
    farm.apply({ type = "rebuild", id = target.building.id })
    player.energy = player.energy - energyCost("clearShed")
    bag.add("base.wood", 2)
    player.startAction("pick")
    effects.sparkle((target.col - 0.5) * map.TILE, (target.row - 1) * map.TILE)
    quests.event("shed")
    say("I heave the fallen boards aside (+2 wood). And there, on their hooks: Dad's scythe, rake and axe. "
      .. "Just where he left them. It's my tool shed now (face it, A to swap tools).")
    return
  elseif target.kind == "ruin" then
    if testing.on then
      -- testing mode only: rebuild it at once, to see the rebuilt one (the
      -- real way to rebuild comes with the skills)
      farm.apply({ type = "rebuild", id = target.building.id })
      player.unstick(player.x, player.y + 2 * map.TILE)
      say("Testing mode: " .. target.building.name:lower() .. " is rebuilt.")
    else
      say(target.building.ruinText)
    end
    return
  elseif target.kind == "locked" then
    say(target.text .. ".")
    return
  elseif target.kind == "boat_none" then
    return                               -- (rowing: hands are on the oars)
  elseif target.kind == "boat" then
    local boat = require("src.boat")
    if boat.aboard then
      boat.leave(player, target.col, target.row)
    else
      boat.board(player)
      if not state.rowedOnce then
        state.rowedOnce = true
        say("Dad's old canoe. I sat up front while he paddled from the back, round the bay on Sunday mornings (walk to paddle; by the shore, A to step out).")
      end
    end
    return
  elseif target.kind == "notice" then
    say(village.notice)
    return
  elseif target.kind == "look" then
    say(target.text)
    local region = map.regions[map.regionAt(player.feetTile())]
    quests.event("look", target.letter, 1, region and region.place)
    return
  elseif target.kind == "box" then
    -- sort through a box of junk: it's gone for good, and Thea keeps what's useful
    local found = house.sort(target.col, target.row)
    if not found then return end
    player.energy = player.energy - (testing.on and testing.freeEnergy and 0 or houseData.energy)
    player.startAction("pick")
    effects.dust((target.col - 0.5) * map.TILE, (target.row - 0.5) * map.TILE)
    for _, g in ipairs(found.gives or {}) do bag.add(g[1], g[2]) end
    if found.money then market.money = market.money + found.money end
    local left = house.boxesLeft()
    say(found.text .. (left > 0 and ("  (" .. left .. " boxes to go)") or "  That was the last box!"))
    if house.sortedCount() == 1 then
      sayNext("There's a list tucked in the lid, in Dad's handwriting: everything on the farm that needs fixing. (Start, Fix-it list)")
    end
    quests.event("sort")
    return
  end
  if target.kind == "raccoon" then
    player.faceToward(raccoon.x, raccoon.y)
    player.startAction("shoo")
    local fx, fy = player.facingVector()
    effects.whoosh(player.x + fx * 10, player.y - 14 + fy * 6, fx, fy)
    raccoon.startle("shoo", player.x)
    say("Shoo! Off home with you. It won't be back tonight.")
    quests.event("turned")
  elseif target.kind == "critter" and target.label then
    local a = target.animal
    player.faceToward(a.x, a.y)
    player.startAction("pick")
    if a.tame then
      local name = a.def.name:lower()
      if a.def.job and a.def.training then
        if a.lastLesson ~= day.number
            and (a.skill or 0) < (a.def.training.maxSkill or 0)
            and farm.carrots < 1 then
          say("It'd practise better with a carrot as a treat.")
          return
        elseif a.lastLesson ~= day.number
            and (a.skill or 0) < (a.def.training.maxSkill or 0) then
          farm.carrots = farm.carrots - 1
          local result = critters.practise(a, day.number)
          stats.event("train")
          effects.hearts(a.x, a.y - 14)
          if result == "level" then
            say((a.nickname or "Your " .. name) .. " has got the hang of it!")
          else
            say("We practise together, me and " .. (a.nickname or "the " .. name) .. ". "
              .. (a.lessons or 0) .. " / " .. a.def.training.lessonsPerLevel .. " to the next skill level.")
          end
          return
        end
        -- Practised today or fully trained: fall through to petting below.
      end
      local message
      if require("src.bond").pet(a,day.number) then
        player.energy = math.min(stats.energyMax(), player.energy + (a.def.petEnergy or 0))
        message = "I scratch " .. (a.nickname or "the " .. name) .. "'s ears. +" .. (a.def.petEnergy or 0) .. " energy."
        quests.event("pet", a.id)      -- counts once a day
      else
        message = (a.nickname or "The " .. name) .. " blinks at you slowly."
      end
      say(require("src.stages").pet(a) or message)
      effects.hearts(a.x, a.y - 14)
    else
      if a.def.rescue and (a.fedDay == day.number or farm.carrots < 1) then
        say(target.note)
        return
      end
      if target.gentle then a.gentleDay = day.number else farm.carrots = farm.carrots - 1 end
      local result = critters.feed(a)
      effects.hearts(a.x, a.y - 14)
      stats.event("feed")
      if result == "tamed" then
        quests.event("tame", a.id)
        say("The " .. a.def.name:lower() .. " trusts me now! I think it'll stay on the farm."
          .. (a.def.tameNote and (" " .. a.def.tameNote) or ""))
      elseif target.gentle then
        say("Easy now... The " .. a.def.name:lower() .. " lets me stroke its back.")
      elseif a.state == "resting" then
        say("The tired " .. a.def.name:lower() .. " eats right from my hand. That means a lot to it.")
      else
        say("The " .. a.def.name:lower() .. " grabs the carrot, watching me.")
      end
    end
  elseif target.kind == "bed" then
    goToSleep("Time for a rest. Zzz...")
  elseif target.kind == "stove" then
    state.menu, state.menuIndex = "cook", 1
  elseif target.kind == "bench" then
    local n, names = require("src.seedlings").collect()
    if n > 0 then
      player.startAction("pick")
      effects.sparkle((target.col - 0.5) * map.TILE, (target.row - 1) * map.TILE)
      say(n .. " " .. names .. " seedlings, potted up! To plant (seed pouch), or for the farm stand.")
    else
      state.menu, state.menuIndex = "bench", 1
    end
  elseif target.kind == "rack" then
    state.menu, state.menuIndex = "rack", 1
  elseif target.kind == "mailbox" then
    if market.hasMail() then
      local n = market.collectMail()
      player.startAction("pick")
      effects.sparkle((target.col - 0.5) * map.TILE, (target.row - 1) * map.TILE)
      say(n .. " seed packet" .. (n > 1 and "s" or "") .. " in the mail! Into my backpack they go (X).")
    else
      state.menu, state.menuIndex = "mail", 1
    end
  elseif target.kind == "stand" then
    state.menu, state.menuIndex = "stand", 1
  elseif target.kind == "plant" and target.label then
    -- pick from a shrub (data/plants.lua)
    local item, n = plants.pick(target.plant, day.number)
    bag.add(item, n)
    stats.event("forage")
    player.startAction("pick")
    effects.sparkle((target.col - 0.5) * map.TILE, (target.row - 1) * map.TILE)
    say("+" .. n .. " " .. items[item].name:lower() .. ". " .. items[item].about)
  elseif target.kind == "tree" and target.pick then
    -- gather nuts or fruit from a tree (data/plants.lua)
    local item, n = plants.pick(target.pick, day.number)
    bag.add(item, n)
    stats.event("forage")
    player.startAction("pick")
    worldDraw.shakeTree(target.col, target.row, false)
    effects.sparkle((target.col - 0.5) * map.TILE, (target.row - 1) * map.TILE)
    say("+" .. n .. " " .. items[item].name:lower() .. ". " .. items[item].about)
  elseif target.kind == "tree" and target.tapAction == "set" then
    -- a spout into the trunk and a pail on it: sap drips in each morning
    if bag.take("base.sap_tap") then
      local def = map.treeDef(target.col, target.row)
      plants.setTap(target.col, target.row, def.id)
      player.startAction("pick")
      local tap = plantData.taps[def.id]
      say("Tapped! Just like Dad showed me. The pail should catch about " .. tap.perDay
        .. " pails a day while it runs (" .. plants.whenText(tap) .. "). Then boil it down to syrup on the stove.")
    end
  elseif target.kind == "tree" and target.tapAction == "collect" then
    local item, n = plants.collect(target.col, target.row)
    bag.add(item, n)
    player.startAction("pick")
    effects.splash((target.col - 0.5) * map.TILE, (target.row - 0.8) * map.TILE)
    say("+" .. n .. " pails of " .. items[item].name:lower() .. ". You have " .. bag.count(item)
      .. ". I should boil it into syrup at the stove before it turns (it keeps a few days).")
  elseif target.kind == "tree" and target.tapAction == "remove" then
    plants.removeTap(target.col, target.row)
    bag.add("base.sap_tap")
    player.startAction("pick")
    say("The sap's done for this year. Tap and pail back in the bag.")
  elseif target.kind == "tree" and target.label then
    local col, row = target.col, target.row
    if farm.apply({ type = "chop", col = col, row = row, day = day.number, by = "p1" }) then
      player.energy = player.energy - energyCost("chop")
      stats.event("chop")
      player.startAction("chop", currentTool().icon)
      local felled = farm.lastFelled
      -- the hit lands partway through the swing (see chop in src/player.lua)
      wait(0.33, function()
        local x, y = (col - 0.5) * map.TILE, (row - 0.5) * map.TILE
        effects.clods(x, y - 6)
        worldDraw.shakeTree(col, row, felled)
        if felled then
          bag.add("base.wood", farming.tree.wood)
          effects.sparkle(x, y - 20)
          say("Timber! +" .. farming.tree.wood .. " wood. The stump should sprout again in "
            .. farming.tree.regrowDays .. " days.")
        else
          say("Thunk! A few more chops...")
        end
      end)
    end
  elseif target.kind == "stakes" and target.label and not state.stakeA then
    -- the first corner: the field now stretches from here to wherever Thea faces
    state.stakeA = { col = target.col, row = target.row }
    player.startAction("pick")
    say("First stake in. Now the opposite corner. (A sets it, B moves this one)")
  elseif target.kind == "stakes" and target.label then
    market.money = market.money - target.cost
    state.ploughOrder, state.placing, state.stakeA = target.field, false, nil
    player.startAction("pick")
    effects.sparkle((target.col - 0.5) * map.TILE, (target.row - 1) * map.TILE)
    say("Stakes in, $" .. target.cost .. " paid for " .. target.tiles
      .. " tiles. " .. farming.plough.who .. " says her horses will come at dawn to plough it.")
  elseif target.kind == "place" and target.label and state.placing == "base.bee_hotel" then
    state.beeHotel, state.placing = { col = target.col, row = target.row }, false
    applyUpgrades()
    player.startAction("pick")
    effects.sparkle((target.col - 0.5) * map.TILE, (target.row - 1) * map.TILE)
    say("The bee hotel is up! Mum always said a garden needs its wild bees. (Face it and press A to move it)")
  elseif target.kind=="place" and target.label and state.placing=="base.coop" then
    hens.place(target.col,target.row)
    state.placing = false
    applyUpgrades()
    player.startAction("pick")
    say(#hens.flock>0 and "There's the coop, all settled again." or "Now I can choose hens at the mailbox.")
  elseif target.kind=="coop" then
    player.startAction("pick")
    if hens.ready()>0 then
      hens.collect(bag)
      syncFreshness()
      say("Eggs for the farm stand. Thanks, girls!")
    else
      farm.plotAt(target.col,target.row).blocked = false
      hens.place(nil)
      state.placing = "base.coop"
      say("Where shall we put the coop? The hens can come along.")
    end
  elseif target.kind == "place" and target.label and state.placing == "base.beehive" then
    bees.hive, state.placing = { col = target.col, row = target.row }, false
    applyUpgrades()
    player.startAction("pick")
    effects.sparkle((target.col - 0.5) * map.TILE, (target.row - 1) * map.TILE)
    if bees.colony then
      say("The hive's in its new spot. The bees are buzzing, but they'll soon find their way home.")
    else
      say("The beehive is up! Now it needs bees. I can order a colony by mail in spring or early summer (mailbox).")
    end
  elseif target.kind == "place" and target.label and farm.coverDefs[state.placing] then
    -- a cold frame or tunnel section; with more in the bag she carries on to the next
    local id = state.placing
    if bag.take(id) and farm.apply({ type = "cover", plot = (target.corner or farm.plotAt(target.col, target.row)).id, cover = id, by = "p1" }) then
      player.startAction("pick")
      effects.sparkle((target.col - 0.5) * map.TILE, (target.row - 1) * map.TILE)
      say(farm.coverDefs[id].placed)
    end
    if bag.count(id) <= 0 then state.placing = false end
  elseif target.kind == "cover" and target.label then
    local id = target.plot.cover
    if farm.apply({ type = "uncover", plot = target.plot.id, by = "p1" }) then
      bag.add(id)
      player.startAction("pick")
      say("Up it comes, and into my bag. (X to set it down again)")
    end
  elseif target.kind == "place" and target.label then
    -- a scarecrow or wind chime: it comes out of the bag and starts fresh in its new spot
    local id = state.placing
    if bag.take(id) then
      deterrents.place(id, target.col, target.row, day.number)
      applyUpgrades()
      quests.event("place", id)
      player.startAction("pick")
      effects.sparkle((target.col - 0.5) * map.TILE, (target.row - 1) * map.TILE)
      say("The " .. placingName(id) .. " is up! It guards crops " .. deterrentDefs[id].radius
        .. " steps around it. I should move it every few days, and swap kinds now and then.")
    end
    state.placing = false
  elseif target.kind == "hive" and bees.ready() >= 1 then
    local jars, wax = bees.take()
    bag.add("base.honey", jars)
    if wax > 0 then bag.add("base.beeswax", wax) end
    player.startAction("pick")
    effects.sparkle((target.col - 0.5) * map.TILE, (target.row - 1) * map.TILE)
    say("Slowly, gently... " .. jars .. " jar" .. (jars == 1 and "" or "s") .. " of honey"
      .. (wax > 0 and (" and " .. wax .. " block" .. (wax == 1 and "" or "s") .. " of beeswax") or "")
      .. ". I left the bees their winter share, like Mum always did. (X: my bag)")
  elseif target.kind == "hive" then
    farm.plotAt(target.col, target.row).blocked = false
    bees.hive, state.placing = nil, "base.beehive"
    player.startAction("pick")
    say("Where should the hive go? Somewhere with flowers close by. (face an empty spot, A)")
  elseif target.kind == "hotel" then
    farm.plotAt(target.col, target.row).blocked = false
    state.beeHotel, state.placing = nil, "base.bee_hotel"
    player.startAction("pick")
    say("Where should the bee hotel go? (face an empty spot, A)")
  elseif target.kind == "deterrent" then
    local d = target.deterrent
    farm.plotAt(d.col, d.row).blocked = false
    deterrents.remove(d)
    bag.add(d.id)
    state.placing = d.id
    player.startAction("pick")
    say("Carrying the " .. placingName(d.id) .. ". A new spot should surprise the raccoon again. (face an empty spot, A)")
  elseif target.kind == "pickup" then
    local item = pickups.take(target.pickup)
    bag.add(item)
    player.startAction("pick")
    effects.sparkle(target.pickup.x, target.pickup.y - 6)
    if target.pickup.item then say("+1 " .. items[item].name:lower() .. ". " .. items[item].about)
    else say("+1 " .. items[item].name:lower() .. ". I could make something with this (X).") end
  elseif target.kind == "well" and target.label then
    state.water = state.canCapacity
    player.startAction("fill", currentTool().icon)
    wait(0.2, function() effects.splash((target.col - 0.5) * map.TILE, (target.row - 0.8) * map.TILE) end)
    say("The can's full of cool well water.")
  elseif target.kind == "plot" and target.action then
    local tool = currentTool()
    local plot = target.plot
    if target.action == "gatherSeed" then
      if farm.apply{type="gatherSeed", plot=plot.id, by="p1"} then
        player.startAction("pick")
        say("I've saved "..farming.seedYield.." seeds for next time.")
      end
      return
    end
    local action = { type = target.action, plot = plot.id, crop = tool.action == "plant" and state.seed or nil,
                     seedling = target.seedling or nil, by = "p1" }
    -- lifting carrots or onions with the garden fork
    action.fork = action.type == "harvest" and tool.action == "fork" and crops[plot.crop].root or nil
    local soilBefore = plot.soil
    if farm.apply(action) then
      player.energy = player.energy - energyCost(target.energyKey or action.type)
      if action.type == "water" then state.water = state.water - 1 end
      if action.type == "mulch" or action.type == "pile" then bag.take(tool.item) end
      if action.type == "plant" then bag.take(action.seedling and state.seed .. "_seedling" or market.seedItem(state.seed)) end
      if action.type == "dig" then bag.add("base.earth") end
      playActionEffect(action.type, plot, (action.type ~= "harvest" or action.fork) and tool or nil)
      if action.type == "harvest" then quests.event("harvest", farm.lastPickedCrop, farm.lastPicked or 1)
      else quests.event(action.type, action.crop) end
      if action.seedling then say("In you go. A nice head start on the season, little " .. crops[action.crop].name:lower() .. ".")
      elseif action.type == "plant" then say(plantMessage({ soil = soilBefore }))
      elseif action.type == "harvest" then
        local n = farm.lastPicked or 1
        local picked = farm.lastPickedCrop or "base.carrot"
        if picked ~= "base.carrot" then bag.add(picked, n) end   -- carrots are counted on their own
        freshness.sync(picked, (picked == "base.carrot" and farm.carrots or bag.count(picked)), day.number)
        local more = (farm.picksLeft or 0) > 0
          and (" It will give " .. farm.picksLeft .. " more picking" .. (farm.picksLeft > 1 and "s" or "") .. ".") or ""
        say("I picked " .. n .. " " .. crops[picked].name:lower() .. "!" .. more .. " (X: my bag)")
      else say(MESSAGES[action.type]) end
      -- materials: mowing gives fibre, and the broadfork turns up a stone now and then
      if action.type == "mow" then
        if farm.lastMowedMeadow then
          for _ = 1, farming.wild.meadowFibre do bag.add("base.fibre") end
          say("Swish! +" .. farming.wild.meadowFibre .. " fibre from the meadow.")
        else bag.add("base.fibre") end
      end
      -- a push tool carries on to the next tiles in the row
      if tool.row and tool.action == action.type then
        local n = 1
        for _, nextPlot in ipairs(farm.rowFrom(plot, action.type, player.facing, tool.row)) do
          if action.type == "plant" and market.seeds(state.seed) <= 0 then break end
          if not farm.apply({ type = action.type, plot = nextPlot.id, crop = action.crop, by = "p1" }) then break end
          n = n + 1
          player.energy = math.max(0, player.energy - energyCost(action.type) * farming.rowEffort)
          if action.type == "plant" then bag.take(market.seedItem(state.seed)) end
          if action.type == "mow" then bag.add("base.fibre") end
          quests.event(action.type, action.crop)
          wait(n * 0.1, function()
            if action.type == "mow" then effects.clippings(nextPlot.x, nextPlot.y + 2, 0)
            else effects.dust(nextPlot.x, nextPlot.y + 4) end
          end)
        end
        if n > 1 then
          say(action.type == "mow" and "Whirr! " .. n .. " patches at a push. +" .. n .. " fibre."
            or action.type == "rake" and n .. " beds, smooth and level, at a push."
            or n .. " patches sown in a row. Now a good drink of water, or they won't grow.")
        end
      end
      if action.type == "loosen" and plot.id % 3 == 0 and not plot.gaveStone then
        plot.gaveStone = true
        bag.add("base.stone")
        say("The broadfork turned up a stone! That'll come in handy. +1 stone")
      end
    end
  end
end

-- L and R: switch tools
local function switchTool(step)
  local n = #handTools()
  state.toolIndex = (state.toolIndex - 1 + step) % n + 1
  -- she chose this herself: don't swap it automatically while she faces this tile
  local fc, fr = player.facingTile()
  state.manualTile = fc .. "," .. fr
  say(currentTool().name)
end

-- The tool that fits what Thea is facing (the next step for that ground).
-- Returns a tool id, or nil if any tool will do.
local function bestToolFor(col, row)
  local letter = map.letter(col, row)
  if map.isTree(col, row) then
    if farm.isStump(col, row) then return nil end
    -- (no axe when there's sap to tap or collect, or nuts or fruit to gather)
    local def, plant = map.treeDef(col, row), map.plantAt(col, row)
    if plants.tapAt(col, row) then return nil end
    if plants.sapRunning(def.id, day.number) and bag.count("base.sap_tap") > 0 then return nil end
    if plant and plants.canPick(plant, day.number) then return nil end
    return "base.axe"
  end
  local rep = map.repairAt(col,row)
  if rep and rep.kind=="pump" and map.isMended(rep.id) then return "base.watering_can" end
  if letter == "w" then return "base.watering_can" end
  local plot = farm.plotAt(col, row)
  if not plot or plot.blocked then return nil end
  if farm.isWater(plot) then return "base.watering_can" end
  if farm.isReady(plot) then                                   -- any tool can pick
    return crops[plot.crop].root and "base.garden_fork" or nil   -- (the fork lifts roots best)
  end
  if plot.crop then return plot.wet <= 0 and "base.watering_can" or nil end
  if farm.isTall(plot) then return "base.scythe" end
  if plot.soil == "grass" or plot.soil == "hard" then
    -- the broadfork once she knows it; until then the shovel digs farmland over
    local knows = state.learned["base.broadfork"] or (testing.on and testing.allTools)
    if not plot.field then return knows and "base.broadfork" or nil end   -- (it says "not farmland")
    return knows and "base.broadfork" or "base.shovel"
  end
  if plot.soil == "loose" then return "base.rake" end
  if plot.soil == "bed" then return "base.carrot_seeds" end
end

-- Every frame: pick the right tool for what she faces, if she has it.
-- If she doesn't, remember which one she'd need, to say so.
local function autoPickTool()
  state.missingTool = nil
  local fc, fr = player.facingTile()
  local key = fc .. "," .. fr
  if state.manualTile == key then return end      -- she chose for herself
  state.manualTile = nil
  local id = bestToolFor(fc, fr)
  -- a push tool for the same job, if she brought one along and it can work here
  local best, plot = id and toolById(id), farm.plotAt(fc, fr)
  for _, t in ipairs(best and plot and handTools() or {}) do
    if t.row and t.action == best.action and farm.rowTile(t.action, plot) then id = t.id end
  end
  if not id or currentTool().id == id then return end
  if not selectTool(id) then state.missingTool = toolById(id) end
end

-- At the tool rack: take a big tool, or put one back. Two at most: taking a
-- third puts back the one she's had longest.
local function onRack(tool)
  for i, id in ipairs(state.carried) do
    if id == tool.id then
      table.remove(state.carried, i)
      say("I hang the " .. tool.name:lower() .. " back on the rack.")
      return
    end
  end
  local note = ""
  if #state.carried >= 2 then
    local old = toolById(table.remove(state.carried, 1))
    note = " (and put back the " .. old.name:lower() .. ")"
  end
  table.insert(state.carried, tool.id)
  selectTool(tool.id)
  say("I take the " .. tool.name:lower() .. note .. ".")
end

-- B button: a gentle sweep with the broom. It works anywhere (it's fun),
-- and if the raccoon is close it gets a fright and stays away longer.
local function pressB()
  if player.isBusy() then return end
  if state.placing == "base.field_stakes" then
    if state.stakeA then          -- pull up the first stake and choose again
      state.stakeA = nil
      say("Stake pulled up. Where should the first corner go? (B to stop)")
      return
    end
    say("No new field for now. I can always write to " .. farming.plough.who .. " again (mailbox).")
    state.placing = false
    return
  end
  if state.placing then
    if tins[state.placing] then
      state.placing = false
      say("I'll put the tin away for now.")
      return
    end
    say("The " .. placingName(state.placing) .. " goes back in my bag. I can set it down any time (X).")
    state.placing = false
    return
  end
  if catching.crate then
    say("My hands are full with this crate. (A lets the " .. catching.crateName() .. " out)")
    return
  end
  -- at the market stall, B fills the crates from the wheelbarrow
  if state.target and state.target.kind == "stall" and farmersMarket.stall then
    local n = farmersMarket.refill()
    say(n > 0 and ("You fill the crates: " .. n .. " more on the table.") or "The crates are as full as they'll get.")
    return
  end
  -- B is the wildlife button: a tired animal goes in the crate...
  local crateWhat = catching.crateTarget(player, critters.inReach(player))
  if crateWhat then
    local x, y = crateWhat == "raccoon" and raccoon.x or crateWhat.x, crateWhat == "raccoon" and raccoon.y or crateWhat.y
    player.faceToward(x, y)
    player.startAction("pick")
    catching.crateIt(crateWhat)
    stats.event("crate")
    effects.sparkle(x, y - 10)
    if crateWhat == "raccoon" then
      say("Got you! The raccoon grumbles in the crate. I'll carry it to the gate in the fence (A).")
    else
      say("In the crate! I could let the " .. catching.crateName() .. " go at the gate, or let it live on the farm (A).")
    end
    return
  end
  -- ...and a bug goes in the net, for a close look
  local bug = not raccoon.inReach(player) and not critters.inReach(player) and catching.bugInReach(player)
  if bug then
    player.faceToward(bug.x, bug.y)
    player.startAction("sweep")
    effects.sparkle(bug.x, bug.y - 16)
    say(catching.netBug(bug))
    quests.event("net", bug.id)
    return
  end
  local target = state.target
  if target.kind == "plot" and target.plot and target.plot.weeds
      and not raccoon.inReach(player) and not critters.inReach(player)     -- (they come first)
      and farm.apply({ type = "weed", plot = target.plot.id, by = "p1" }) then
    player.startAction("pick")
    say("There. A little more room to grow.")
    return
  end
  if target.kind == "plot" and target.saveSeed
      and not raccoon.inReach(player) and not critters.inReach(player)
      and farm.apply{type="saveSeed", plot=target.plot.id, by="p1"} then
    player.startAction("pick")
    say("I'll leave this one for "..farming.seedMornings.." mornings, like Mum did.")
    return
  end
  if raccoon.inReach(player) then player.faceToward(raccoon.x, raccoon.y)
  elseif critters.inReach(player) then player.faceToward(critters.inReach(player).x, critters.inReach(player).y) end
  player.startAction("sweep")
  local fx, fy = player.facingVector()
  effects.whoosh(player.x + fx * 12, player.y - 10 + fy * 8, fx, fy)
  if raccoon.inReach(player) then
    raccoon.startle("broom", player.x)
    critters.callPets()                        -- the cat comes running to help
    say("Swish! The raccoon's seeing stars. Off home it goes.")
    quests.event("turned")
    return
  end
  -- a gentle sweep tires a wild animal out; a tired one sits down to rest
  local a = critters.inReach(player)
  if a and not a.tame and not a.def.rescue then
    player.faceToward(a.x, a.y)
    local result = critters.tire(a, player.x, player.y)
    critters.callPets()
    local name = a.def.name:lower()
    if result == "rest" then
      say("The " .. name .. " is tired and sits down. Now might be the time for a carrot"
        .. (catching.crateTarget(player, a) and ", or crate it (B)." or "."))
    else
      say("Swish! The " .. name .. " hops away, puffing a little.")
    end
  end
end

-- Where the bee hotel stands, in pixels
local function beeHotelSpot()
  return { x = (state.beeHotel.col - 0.5) * map.TILE, y = (state.beeHotel.row - 0.5) * map.TILE }
end

-- Called by the crafting menu when something is made
local function onCraft(recipe)
  applyUpgrades()
  quests.event("craft", recipe.id)
  if recipe.id == "base.big_can" then
    state.water = state.canCapacity
    say("The bigger can holds " .. state.canCapacity .. " waterings. Filled it right up!")
  elseif recipe.id == "base.bee_hotel" then
    state.placing = "base.bee_hotel"
    say("A bee hotel! Now, where to put it? (face an empty spot, A)")
  elseif recipe.id=="base.coop" then
    state.placing = "base.coop"
    say("A snug little coop. I'll find a patch of open ground.")
  elseif recipe.id == "base.beehive" then
    state.placing = "base.beehive"
    say("A beehive! It should go near flowers: the meadow, the garden, the shrubs. (face an empty spot, A)")
  elseif farm.coverDefs[recipe.id] then
    state.placing = recipe.id
    say(recipe.id == "base.tunnel" and "Three sections of low tunnel! End to end over a bed, like a caterpillar. (face the bed, A)"
      or recipe.id == "base.poly_tunnel" and "A whole poly tunnel! It needs a big, flat, open spot. The grass east of the lane, maybe? (face the spot, A)"
      or "A cold frame! Any open spot will do. (face an empty spot, A)")
  elseif toolById(recipe.id) then
    say("A " .. recipe.name:lower() .. "! It's waiting on the tool rack.")
  elseif deterrentDefs[recipe.id] then
    state.placing = recipe.id
    say("A " .. placingName(recipe.id) .. "! It should go near the crops. (face an empty spot, A)")
  else
    say("Made " .. recipe.name:lower() .. "! I have " .. bag.count(recipe.makes[1]) .. ".")
  end
end

-- Start a brand-new farm: wipe the save and put everything back to day 1.
-- (Done in place rather than restarting the program, which the browser
-- version can't do.)
-- Testing mode's head start for a new game (data/testing.lua): every crop's
-- seeds, materials, and a big garden of raked beds. The beds are made with the
-- same farm actions the game uses (loosen, then rake), so they're ordinary beds.
local function testingKit()
  if not testing.on then return end
  if testing.seeds then
    for id in pairs(crops) do bag.add(market.seedItem(id), testing.seeds) end
  end
  if testing.materials then
    for _, id in ipairs({ "base.wood", "base.stone", "base.fibre" }) do bag.add(id, testing.materials) end
  end
  local g = testing.garden
  if g then
    local top = map.regions.farm.first
    for _, p in ipairs(farm.plots) do
      if p.field and p.height >= 0 then
        local c, r = p.col, p.row
        farm.apply({ type = "loosen", plot = p.id, by = "testing" })
        farm.apply({ type = "rake", plot = p.id, by = "testing" })
        if g.planted then
          -- every vegetable in turn, a row each (flowers in the flower bed); a little over half ready to
          -- pick and the rest part-grown, so there's something at every stage
          local ids = {}
          local f = testing.flowerBed
          local inBed = f and c >= f.c1 and c <= f.c2 and r - top + 1 >= f.r1 and r - top + 1 <= f.r2
          for id, def in pairs(crops) do
            if (def.flower ~= nil) == (inBed or false) then ids[#ids + 1] = id end
          end
          table.sort(ids)   -- the same garden every time
          local id = ids[(inBed and c - f.c1 or r - top) % #ids + 1]
          farm.apply({ type = "plant", plot = p.id, crop = id, by = "testing" })
          local ready = (c * 7 + r * 3) % 10 < 6
          p.growth = crops[id].growTime * (ready and 1 or 0.3 + ((c + r) % 5) * 0.12)
          p.wet = farming.wetTime
        end
      end
    end
  end
  -- the farm stand starts full
  if testing.stand then
    for _, id in ipairs(testing.stand.crops) do
      if crops[id] then market.putOut(id, testing.stand.count) end
    end
  end
  -- a ready tray and a growing one on the potting bench, and pots on the stand
  local young = testing.seedlings
  if young then
    local s = require("src.seedlings")
    for i, id in ipairs(young.bench) do s.trays[i] = { crop = id, ready = day.number + i - 1 } end
    for _, id in ipairs(young.stand) do market.putOut(s.item(id), 2) end
  end
  -- start in the middle of the garden instead of on the porch
  if testing.startAt then
    player.x = (testing.startAt.col - 0.5) * map.TILE
    player.y = (map.regions.farm.first + testing.startAt.row - 1.5) * map.TILE
  end
end

local function newFarm()
  save.clear()
  day.number, day.hour = 1, farming.dayStartHour
  weather.setDay(1)
  farm.setup()
  stats.newGame(stats.job)               -- (the job picked at New Game, or the same one again)
  bag.items, bag.built = {}, {}
  market.reset()
  insects.list, insects.extraBees = {}, 0
  hens.loadData(nil)
  bees.reset()
  state.beeHotel, state.placing, state.ploughOrder, state.stakeA = nil, false, nil, nil
  journal.notes = {}
  house.reset()
  deterrents.reset()
  toolById("base.watering_can").icon = 4   -- the small can again
  state.carried, state.learned = { "base.shovel" }, {}   -- the shed holds the rest
  state.canCapacity = farming.canCapacity
  state.water = state.canCapacity
  state.toolIndex, state.speedIndex, state.menu = 1, farming.startSpeed, nil
  state.hasSave = false
  state.seed, state.tab = "base.carrot", 1
  player.x, player.y, player.facing = map.startX, map.startY, "down"
  player.energy, player.action = stats.energyMax(), nil
  pickups.newDay(1, false, weather.today.wind)
  raccoon.newDay(1, day.sunset(), weather.today.id)
  require("src.encounter").stop(false)
  critters.reset(love.math.random(1,1000000))
  critters.newDay(day.number)
  catching.reset()
  villagers.reset()
  chunks.loadData(nil)          -- the fog comes back over the area map
  later, sayQueue = {}, {}
  quests.reset()                -- the tasks start again from the note on the table
  freshness.loadData(nil)
  farmersMarket.loadData(nil)
  plants.loadData(nil)
  require("src.seedlings").reset()
  guide.loadData(nil)
  villagers.marketDay = farmersMarket.isMarketDay(day.number)
  testingKit()
  if not (testing.on and testing.skipStory) then say("Home again. All I have is a shovel and a watering can... Dad's other tools must still be in the garden shed.") end
end

-- The intro (src/cutscene.lua, data/cutscenes.lua): Thea comes home. It plays
-- on every new farm; the pause menu can play it again (replay = true), and
-- then Thea goes back to wherever she was.
local function playIntro(replay)
  if travel or doorway then return end
  local back = { x = player.x, y = player.y, facing = player.facing, scene = state.scene }
  state.scene, state.menu = "place", nil
  cutscene.start("intro", {
    player = player, map = map, name = heroName(), words = heroText,
    onDone = function()
      if replay then
        player.x, player.y, player.facing, state.scene = back.x, back.y, back.facing, back.scene
      else
        player.x, player.y, player.facing = map.startX, map.startY, "down"
      end
      player.animTime = 0
    end,
  })
end

local function startNewGame(choices)
  choices = choices or {}                 -- from src/hero_page.lua
  state.hero = heroes[choices.hero or ""] and choices.hero or "thea"
  state.heroName = choices.name
  player.hero = state.hero
  wardrobe.reset(choices.shirt)
  wardrobe.setLook(choices.look)
  wardrobe.apply(state.hero)
  stats.job = choices.job                -- their old job in the city (src/job_page.lua)
  newFarm()
  state.scene, state.menu = "place", nil
  state.titleNote = nil
  if not (testing.on and testing.skipStory) then playIntro() end
end

local function continueGame()
  local data = save.load()
  if not data then
    state.hasSave = false
    state.titleNote = "No saved farm was found."
    return
  end
  farm.setup()
  applySave(data)
  day.hour = stats.wakeHour()
  player.energy = stats.energyMax()
  player.action = nil
  sleepTimer = nil
  travel = nil
  player.x, player.y = map.bedsideX, map.bedsideY
  state.scene, state.menu = "place", nil
  state.titleNote = nil
  say("Back on the farm. " .. day.dateText() .. ". " .. (weather.today.tip or "A mild day. Good for farming."))
  raccoon.newDay(day.number, day.sunset(), weather.today.id)
  state.hasSave = true
end

-- Testing mode (data/testing.lua quickStart): skip the title and carry on
-- with the saved farm, or start a new one with the testing kit
quickStart = function()
  if state.hasSave and not testing.freshStart then continueGame() end
  if state.scene == "title" then startNewGame() end
end

local function saveOptions(options)
  local ok, err = save.writeOptions(options)
  if not ok then
    state.optionsNote = "Options could not be saved: " .. tostring(err)
    print(state.optionsNote)
  else
    state.optionsNote = nil
  end
end

local function saveAndQuitToTitle()
  local ok, err = save.write(gatherSave())
  if not ok then
    state.pauseNote = "Could not save: " .. tostring(err)
    print("Save failed: " .. tostring(err))
    return
  end
  state.hasSave = true
  state.pauseNote = nil
  state.scene, state.menu, state.titlePage = "title", nil, "menu"
  state.titleIndex = 1
end

local function titleContext()
  return {
    hasSave = state.hasSave,
    options = state.options,
    optionsNote = state.optionsNote,
    titleNote = state.titleNote,
    onContinue = continueGame,
    onNewGame = startNewGame,
    showQuit = love.system.getOS() ~= "Web",
    onQuit = love.event.quit,
    onOptionsChanged = saveOptions,
  }
end

-- Test scenes (testing mode, Hans 2026-12-15): places laid out like the
-- target paintings (data/places.lua test = true). The pause menu's "Test
-- scenes" row hops to the next one, then back home.
local TEST_SCENES = { "scene_woods", "scene_farm", "north_woods", "marsh", "cedar_hollow", "sandbar" }
local function nextTestScene()
  local here = map.regionAt(player.feetTile())
  local at
  for i, name in ipairs(TEST_SCENES) do if name == here then at = i end end
  local nextName = TEST_SCENES[(at or 0) + 1]       -- (after the last one: home)
  state.menu, state.scene, travel = nil, "place", nil
  if nextName then
    local r = map.regions[nextName]
    local start = placesData.places[r.place].start
    if start then
      player.x, player.y = (start[1] - 0.5) * map.TILE, (r.first - 1 + start[2] - 0.5) * map.TILE
    else
      player.x, player.y = map.entryOf(nextName)
      say(placesData.places[r.place].arrive)
    end
  else
    player.x, player.y = map.startX, map.startY
  end
  player.facing = "down"
end

-- Testing mode's "Change hero": the same farm with another look or name.
-- nil = they backed out, so dress the hero as before.
local function changeHero(choices)
  if choices then
    state.hero, state.heroName, player.hero = choices.hero, choices.name, choices.hero
    wardrobe.owned[choices.shirt], wardrobe.worn = true, choices.shirt
    wardrobe.setLook(choices.look)
  end
  wardrobe.apply(state.hero)
end

local function pauseContext()
  return {
    onHero = changeHero,
    hero = { hero = state.hero or "thea", name = state.heroName, shown = heroName(),
             shirt = wardrobe.worn, look = wardrobe.look },
    options = state.options,
    optionsNote = state.optionsNote,
    onOptionsChanged = saveOptions,
    onSaveQuit = saveAndQuitToTitle,
    onPerf = function() cyclePerf() end,   -- the speed tests, from Options (phones have no F1)
    onIntro = function() playIntro(true) end,
    onScene = function() nextTestScene() end,
    inGame = true,
  }
end

-- Eat something from the bag (or a raw carrot) for energy
local function onEat(meal)
  if meal.raw then farm.carrots = farm.carrots - 1 else bag.take(meal.id) end
  local before = player.energy
  player.energy = math.min(stats.energyMax(), player.energy + meal.energy)
  state.menu = nil
  say("Yum! " .. meal.name .. ": +" .. math.floor(player.energy - before) .. " energy.")
end

-- Cook a meal at the stove: it goes in the bag to eat later
local function onCook(meal)
  farm.carrots = farm.carrots - (meal.carrots or 0)
  for _, need in ipairs(meal.needs or {}) do bag.take(need[1], need[2]) end
  state.water = state.water - (meal.water or 0)
  bag.add(meal.id)
  state.menu = nil
  quests.event("cook", meal.id)
  say("I cooked " .. meal.name:lower() .. "! It's in my backpack for later (X), +" .. meal.energy .. " energy.")
end

-- What the menus need to know and do
local function menuContext()
  return { hero = state.hero or "thea", carrots = farm.carrots, water = state.water, seed = state.seed, money = market.money,
           onPutOut = function(cropId)
             local n
             if cropId == "base.carrot" then n = farm.carrots; farm.carrots = 0
             elseif require("src.seedlings").cropOf(cropId) then n = 1; bag.take(cropId, 1)      -- one pot at a time: some may be for planting
             else n = bag.count(cropId); bag.take(cropId, n) end
             market.putOut(cropId, n)
             local p = market.price(cropId)
             local b, rest = market.bunches(cropId, market.stand[cropId])
             local name = (crops[cropId] or items[cropId]).name:lower()   -- a crop, or honey
             if not require("src.seedlings").wanted(cropId) then
               say("I can put it out, but nobody's planting " .. name .. "s at this time of year.")
             elseif b == 0 then
               say(n .. " " .. name .. " on the stand. It takes " .. p.per .. " to make " .. market.dollars(p.sell) .. ", so I'd better add more.")
             else
               say(name:sub(1, 1):upper() .. name:sub(2) .. " on the stand: " .. b .. " at " .. market.dollars(p.sell) .. " "
                 .. market.unitText(p) .. ". They should sell overnight." .. (rest > 0 and (" (" .. rest .. " wait for more)") or ""))
             end
           end,
           onSow = function(cropId)
             local nights, why = require("src.seedlings").sow(cropId)
             if nights then
               say("A tray of " .. crops[cropId].name:lower() .. ", tucked in. They should be up in "
                 .. (nights == 1 and "a night." or nights .. " nights."))
             elseif why == "full" then say("The bench is full. These trays need their time first.")
             else say("A tray takes " .. require("data.seedlings").trayHolds .. " seeds. I could order more at the mailbox.") end
           end,
           hasBarrow = bag.built["base.wheelbarrow"],
           onLoad = function(cropId)
             syncFreshness()
             local ok, why = farmersMarket.load(cropId, true, day.number)
             local p = market.price(cropId)
             if ok then
               syncFreshness()
               say("Loaded " .. farmersMarket.phrase(cropId, 1) .. ". The wheelbarrow holds "
                 .. #farmersMarket.barrow .. " of " .. marketData.barrowHolds .. ".")
             elseif why == "full" then
               say("The wheelbarrow's full.")
             else
               say("It takes " .. p.per .. " " .. (crops[cropId] or items[cropId]).name:lower() .. " to make one " .. p.unit .. ".")
             end
           end,
           onUnload = function()
             local n = #farmersMarket.barrow
             farmersMarket.unloadAll()
             say("I unload " .. n .. " back into my bag.")
           end,
           onOrder = function(cropId)
             if market.order(cropId) then
               say("Ordered " .. crops[cropId].name:lower() .. " seeds. They should come in the mail tomorrow.")
             else
               say("Not enough money yet. I should sell some produce at the farm stand.")
             end
           end,
           onBuy = function(cropId)
             if market.buy(cropId) then
               say(villagers.keeperOf(1).def.name .. " wraps a packet of " .. crops[cropId].name:lower() .. " seeds. Into my bag.")
             else
               say("Not enough money yet. I should sell some produce at the farm stand.")
             end
           end,
           onOutfit = function(outfit)
             local result = wardrobe.choose(outfit.id, market, state.hero)
             if result == "bought" then
               say(villagers.keeperOf(1).def.name .. " folds the " .. outfit.name:lower() .. " into brown paper. "
                 .. heroName() .. " puts it on.")
             elseif result == "worn" then
               say(heroName() .. " changes into the " .. outfit.name:lower() .. ".")
             else
               say("Not enough money yet. I should sell some produce at the farm stand.")
             end
           end,
           onBuyStock = function(row)
             local ok, why = market.buyStock(row)
             if not ok then
               say(why == "have" and "I already have one of those."
                 or "Too dear for me. Everything here is handmade... I'd be better off making it myself.")
               return
             end
             local r = row.recipe
             if r and (r.once or deterrentDefs[r.id]) then
               onCraft(r)                                -- same as making it: fill the can, set it down...
               if state.placing then state.menu = nil end
             else
               local id = row.item or r.makes[1]
               say("Bought " .. (row.item and items[id].name:lower() or r.name:lower()) .. " for " .. market.dollars(stats.shopPrice(row.price))
                 .. ". I have " .. bag.count(id) .. ".")
             end
           end,
           ploughCost = farming.plough.minCost, ploughPerTile = farming.plough.perTile, ploughBooked = state.ploughOrder ~= nil,
           onHirePlough = function()
             if state.ploughOrder then
               say(farming.plough.who .. "'s already coming tomorrow morning.")
             elseif market.money < farming.plough.minCost then
               say("Ploughing costs at least $" .. farming.plough.minCost .. ". I'll need to sell some produce first.")
             else
               state.menu, state.placing, state.stakeA = nil, "base.field_stakes", nil
               say("Where should the new field go? (face one corner, A for the first stake, B: not now)")
             end
           end,
           onChooseSeed = function(id)
             state.seed = id
             state.menu = nil
             say(crops[id].name .. " seeds in my pouch, ready to plant (seed pouch, L / R).")
           end,
           onCraft = onCraft, onEat = onEat, onCook = onCook, onNewFarm = function() newFarm(); if not (testing.on and testing.skipStory) then playIntro() end end,
           tools = tools, carried = state.carried, onRack = onRack, owned = toolOwned,
           placing = state.placing,
           canPlaceHotel = bag.built["base.bee_hotel"] and not state.beeHotel and not state.placing,
           onPlaceHotel = function()
             state.placing = "base.bee_hotel"
             say("Where should the bee hotel go? (face an empty spot, A)")
           end,
           canPlaceCoop = bag.built["base.coop"] and not hens.coop and not state.placing,
           henSpace = hens.coop and hens.space(),
           onOrderHen = function(id)
             if hens.order(id,market) then
               local name = require("data.breeds").kinds[id].name
               say((name:find("^[AEIOU]") and "An " or "A ")..name.." hen is coming tomorrow!")
             elseif hens.space()==0 then say("Every roost is taken.")
             else say("I'll save up a little longer.") end
           end,
           canPlaceHive = bag.built["base.beehive"] and not bees.hive and not state.placing,
           canOrderBees = bees.canOrder(day.season().key, day.dayOfSeason()),
           onOrderBees = function()
             if market.money < beeData.colony.price then
               say("A colony costs $" .. beeData.colony.price .. ". I'll need to sell some produce first.")
               return
             end
             market.money = market.money - beeData.colony.price
             bees.ordered = true
             state.menu = nil
             say("Ordered a colony of honeybees. They come by post, would you believe it. Tomorrow morning!")
           end,
           onPlace = function(id)
             state.placing = id
             if id=="base.coop" then say("Face an empty patch and press A.") return end
             if tins[id] then say("Face Dad's old pump and press A. B puts the tin away.") return end
             say(farm.coverDefs[id] and "Now, where should the " .. placingName(id) .. " go? (face the spot, A)"
               or "Somewhere near the crops for the " .. placingName(id) .. ". (face an empty spot, A)")
           end }
end

-- Is Thea standing inside the house?
local function isInside()
  return map.isInside(player.feetTile())
end

-- One frame of walking and working in a place (the farm, the house or the
-- village): doors, what's in front of Thea, the buttons, and the ways out.
local function updatePlace(dt, dx, dy)
  if not require("src.encounter").dodge(dt,player,dx,dy,input) then player.update(dt,dx,dy) end
  require("src.boat").follow(player, dt, dx ~= 0 or dy ~= 0)   -- (the rowboat goes where she rows)
  player.animate(dt, dx, dy)
  do local fc, fr = player.feetTile(); liftoff.update(dt, map.regionAt(fc, fr), fc, fr) end

  -- Walking into tall grass: it rustles, and a few seeds fly up
  local fc, fr = player.feetTile()
  if fc ~= state.lastFeetCol or fr ~= state.lastFeetRow then
    state.lastFeetCol, state.lastFeetRow = fc, fr
    local plot = farm.plotAt(fc, fr)
    if plot and farm.isTall(plot) and not plot.crop then
      worldDraw.rustle(fc, fr)
      effects.rustle(player.x, player.y)
    end
  end

  -- Walking through a door: zoom through it to the other side
  -- Walking through a door. The steps: (1) love.draw keeps a snapshot of
  -- the picture as it is, (2) Thea moves to the other side, (3) the snapshot
  -- zooms in toward the door and dissolves away, showing the new side
  -- settling into place underneath. No dark screen in between.
  if doorway then
    if doorway.captured and not doorway.moved then
      doorway.moved = true
      local d = doorway.door             -- which door (src/map.lua doors)
      if doorway.goingIn then
        player.x, player.y, player.facing = d.inX, d.inY, "up"
      else
        player.x, player.y, player.facing = d.outX, d.outY, "down"
      end
    elseif doorway.moved then
      doorway.t = doorway.t + dt / DOORWAY_TIME
      if doorway.t >= 1 then doorway = nil end
    end
  else
    -- the house's, the barn's or the greenhouse's door
    local door, goingIn = map.doorAt(player.feetTile())
    if door and liftoff.handles(door) then
      -- a building whose roof lifts off (src/liftoff.lua): no zoom, she just
      -- steps in and the roof fades away around her
      local fromX, fromY = liftoff.toFarm(player.x, player.y, map.regionAt(player.feetTile()))
      if goingIn then
        player.x, player.y, player.facing = door.inX, door.inY, door.side == "right" and "left" or "up"
      else
        player.x, player.y, player.facing = door.outX, door.outY, door.side == "right" and "right" or "down"
      end
      local toX, toY = liftoff.toFarm(player.x, player.y, map.regionAt(player.feetTile()))
      liftoff.walkedThrough(fromX, fromY, toX, toY)
    elseif door then doorway = { t = 0, goingIn = goingIn, door = door } end
  end

  autoPickTool()
  state.target = findTarget()
  -- B is the wildlife button: crate a tired animal, or net a bug
  if not catching.crate and not state.placing then
    local t = state.target
    local crateWhat = catching.crateTarget(player, t.kind == "critter" and t.animal or nil)
    if crateWhat then
      t.bHint = "Crate it"
    elseif t.kind ~= "critter" and t.kind ~= "raccoon" then
      local bug = catching.bugInReach(player)
      if bug then t.bHint = "Net the " .. bug.def.one end
    end
  end
  if state.missingTool and not state.target.action and not state.target.label then
    local m = state.missingTool
    if toolOwned(m) then state.target.note = "This needs the " .. m.name:lower() .. ". It's in the tool shed"
    elseif m.from == "shed" then state.target.note = "This needs the " .. m.name:lower() .. ". Maybe Dad left it in the garden shed?"
    else state.target.note = m.missing or ("This needs the " .. m.name:lower() .. ". I'll have to learn how first") end
  end
  -- the tool in her hand while she walks (how she holds it: data/held_tools.lua)
  player.carry = currentTool().held or currentTool().action
  local fighting = require("src.encounter").active
  if fighting or (not travel and not doorway and not catching.crate and not state.placing and not player.isBusy()) then
    fighting = require("src.encounter").controls(player,state.target,input)
  end
  if not fighting then
    if input.wasPressed("use") then pressA() end
    if input.wasPressed("sweep") then pressB() end
    if input.wasPressed("prevTool") then switchTool(-1) end
    if input.wasPressed("nextTool") then switchTool(1) end
  end
  if input.wasPressed("fps") then cyclePerf() end
  if testing.on and input.wasPressed("sprites") then require("src.sprite_browser").open(state, true) end

  -- Leaving: through the gap in the farm fence, or along the road out of
  -- the village. The view zooms out to the area map.
  if not travel and not doorway then
    local col, row = player.feetTile()
    local region = map.regionAt(col, row)
    if region == "farm" and row <= 1 and map.letter(col, row) == "d" then   -- the gap in the top fence
      travel = { t = 0, mode = "out", from = "base.farm" }
    elseif map.letter(col, row) == "Z" and map.regions[region].place then
      -- the road out of the village, a neighbour's farm or a wild area
      travel = { t = 0, mode = "out", from = map.regions[region].place }
    end
  end
end

-- F1 or Tab: speed tests for the handheld (data/perf.lua). Each press shows the
-- frame rate and switches one more costly thing off, so Hans can see which
-- one slows the R36 down; after the last, everything is back on and hidden.
local perf = require("data.perf")
-- Draw the world at a different sharpness: r = canvas pixels per world unit
-- (2 = painted art at full detail, 1 = half, softer but a quarter of the
-- pixels for the graphics chip to fill). Only the speed tests use 1.
local function setResolution(r)
  perfRes = r
  r = math.min(perfRes, screenRes)
  if r == RES then return end
  RES = r
  makeCanvases()
end

function cyclePerf()
  state.perfMode = (state.perfMode + 1) % (#perf.modes + 1)
  state.showFps = state.perfMode > 0
  perf.apply(state.perfMode)
  setResolution(perf.off.halfRes and 1 or 2)
  -- say which test is on in big words, so it's easy to see on a phone
  if state.perfMode > 0 then
    say(string.format("Speed test %d of %d: %s", state.perfMode, #perf.modes, (perf.name:gsub("^test: ", ""))))
  else
    say("Speed tests off: everything back on")
  end
end

local updateMs, drawMs = 0, 0
local realUpdate, realDraw   -- the game's own update and draw, below
-- The rest of each frame, outside our own update and draw: showing the
-- picture (where the graphics chip does its painting), the browser or system,
-- and waiting for the screen. Shown as "wait" beside the fps.
local lastFrameAt, waitMs = nil, 0
local function noteFrame(started)
  if lastFrameAt then
    local wait = (started - lastFrameAt) * 1000 - (state.perfUpdate or 0) - (state.perfDraw or 0)
    waitMs = waitMs * 0.9 + math.max(0, wait) * 0.1
    state.perfWait = waitMs
  end
  lastFrameAt = started
end
function love.update(dt)
  local started = love.timer.getTime()
  -- a test scene shows its own season (data/places.lua "season")
  local r = state.scene == "place" and map.regions[map.regionAt(player.feetTile()) or ""]
  local p = r and r.place and placesData.places[r.place]
  day.forceSeason = p and p.season or nil
  noteFrame(started)
  realUpdate(dt)
  updateMs = updateMs * 0.9 + (love.timer.getTime() - started) * 100   -- smoothed, in ms
  state.perfUpdate = updateMs
end

touchUpdate = function(dt)
  local started = love.timer.getTime()
  noteFrame(started)
  local x = state.scene == "overworld" and overworld.x or player.x
  local y = state.scene == "overworld" and overworld.y or player.y
  touch.update(dt, touchHold)          -- a held finger turns into a run
  touch.beforeUpdate(x, y, not state.menu and not paused
    and not sleepTimer and not player.isBusy() and not doorway and not travel)
  -- running (touch and hold): faster, and it costs a little energy.
  -- Too tired to run? She walks.
  local walkSpeed = player.speed
  local runCost = (testing.on and testing.freeEnergy) and 0 or touchButtons.runEnergy * dt
  local running = touch.running and state.scene ~= "overworld" and player.energy >= runCost
  if running then player.speed = walkSpeed * touchButtons.runSpeed end
  realUpdate(dt)
  player.speed = walkSpeed
  if running and (player.x ~= x or player.y ~= y) then
    player.energy = math.max(0, player.energy - runCost)
  end
  x = state.scene == "overworld" and overworld.x or player.x
  y = state.scene == "overworld" and overworld.y or player.y
  touch.afterUpdate(x, y)
  updateMs = updateMs * 0.9 + (love.timer.getTime() - started) * 100
  state.perfUpdate = updateMs
end

function realUpdate(dt)
  dt = math.min(dt, 1 / 20)   -- avoid big jumps if the game stutters
  wideView.update(dt, liftoff.active())

  -- In the background (another window, or the browser tab lost focus): the
  -- farm waits, so no time passes while nobody is playing.
  if paused then
    input.endFrame()
    return
  end

  if state.scene == "title" then
    title.update(state, input, titleContext())
    input.endFrame()
    return
  end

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

  -- The intro (or another little scene) is playing: it moves Thea and the
  -- camera itself, and world time waits
  -- (the frame it ends in, too: the B that skipped it shouldn't also sweep)
  local playing = cutscene.active
  cutscene.update(dt, input)
  if playing then
    input.endFrame()
    return
  end

  -- A menu is open (crafting or the calendar): the game waits
  -- A letter or a task to read (src/quests.lua): shown as a page, one at a time
  -- (testing mode can keep them from popping up: data/testing.lua skipStory)
  if not state.menu and not travel and not doorway and not (testing.on and testing.skipStory) then
    local page = quests.nextPage()
    if page then
      page.title, page.text = heroText(page.title or ""), heroText(page.text or "")
      page.sender = page.sender and heroText(page.sender)
      state.letter, state.menu = page, "letter"
    end
  end
  if state.menu then
    if state.menu == "letter" then letter.update(state, input)
    elseif state.menu == "pause" or state.menu == "options" or state.menu == "sprites" or state.menu == "trial" or state.menu == "hero" then pauseMenu.update(state, input, pauseContext(), dt)
    elseif state.menu == "backpack" then backpack.update(state, input, menuContext())
    elseif state.menu == "journal" then journal.update(state, input, menuContext())
    else menus.update(state, input, menuContext()) end
    state.messageTimer = state.messageTimer - dt
    input.endFrame()
    return
  end
  if input.wasPressed("pause") then
    state.menu, state.menuIndex, state.pauseNote = "pause", 1, nil
    input.endFrame()
    return
  end
  if input.wasPressed("menu") then state.menu, state.menuIndex = "backpack", 1 end
  if input.wasPressed("journal") then state.menu = "journal"; guide.scan(guideContext()) end
  -- the little map in the corner: hidden until the player wants it (Hans, 2026-12-09)
  if input.wasPressed("minimap") then
    state.showMinimap = not state.showMinimap
    say(state.showMinimap and "Map shown" or "Map hidden")
  end
  -- step back for a wider view, or come close again (Hans, 2026-12-14).
  -- The area map is already a wide view, so it stays as it is.
  if input.wasPressed("zoom") and state.scene == "place" then wideView.toggle() end
  if input.wasPressed("speed") then
    state.speedIndex = state.speedIndex % #farming.speeds + 1
    hud.peek()   -- Y also peeks at the clock, money and tools
    say("Time speed: " .. farming.speeds[state.speedIndex] .. "x")
  end
  -- Game time runs faster or slower than real time (Y button)
  local gameDt = dt * farming.speeds[state.speedIndex]

  -- the D-pad and stick go by the screen; a tapped walk already knows its way on the grid
  local dx, dy = iso.walkDirection(input.getMove())
  if touch.walkX then dx, dy = touch.walkX, touch.walkY end
  if player.isBusy() or doorway or travel then dx, dy = 0, 0 end   -- stand still while busy
  if state.scene == "overworld" then
    -- On the area map: walk across the county; step onto a place to go there
    overworld.update(dt, dx, dy)
    player.animate(dt, dx, dy)
    if not travel and overworld.arrived then travel = { t = 0, mode = "in", to = overworld.arrived } end
    state.target = { note = overworld.placeName() or "Where to?" }
    if input.wasPressed("fps") then cyclePerf() end
    if testing.on and input.wasPressed("sprites") then require("src.sprite_browser").open(state, true) end
    player.carry = nil
  else
    updatePlace(dt, dx, dy)   -- on the farm, in the house or in the village
  end

  -- Travelling: fade out (travel.fade 0 -> 1), move Thea, then fade back
  -- in (travel.t 0 -> 1). Hans, 2026-12-14: a plain fade, no zoom.
  if travel and not travel.moved and not travel.captured then
    travel.fade = (travel.fade or 0) + dt / (TRAVEL_TIME / 2)
    if travel.fade >= 1 then travel.captured = true end
  end
  if travel then
    if travel.captured and not travel.moved then
      travel.moved = true
      if travel.mode == "out" then
        state.scene = "overworld"
        overworld.enter(travel.from)
        player.facing = "down"
        local from = overworldData.places[travel.from]
        say(from.leave or "Back on the road.")
      else
        state.scene = "place"
        local to = overworldData.places[travel.to]
        quests.event("visit", travel.to)
        if to.region then
          -- the village, a neighbour's farm or a wild area: in along its road
          player.x, player.y = map.entryOf(to.region)
          player.facing = "right"
          if to.arrive then say(to.arrive) end
        else
          player.x, player.y, player.facing = map.farmEntryX, map.farmEntryY, "down"
        end
        critters.bringPets(player.x, player.y)   -- pets at her side come along
      end
    elseif travel.moved then
      travel.t = travel.t + dt / (TRAVEL_TIME / 2)
      if travel.t >= 1 then travel = nil end
    end
  end
  -- Pets stay home on the farm and follow Thea everywhere else
  critters.place = (state.scene == "place" and map.regionAt(player.feetTile()) == "farm"
    or map.isInside(player.feetTile())) and "home" or "outside"

  if day.update(gameDt) then goToSleep("It's late. {name} yawns and heads to bed.") end
  farm.season = day.season().key          -- warm and cool crops grow at their own pace
  -- (the farm's 2,880 plots are looked over ten times a second, not every
  -- frame: drying and growing are slow, and it was a steady cost everywhere)
  farmTime = farmTime + gameDt
  if farmTime >= 0.1 then
    farm.update(farmTime, dryRate(), growRate())
    farmTime = 0
  end
  local visitors = require("src.wildlife")
  visitors.update(dt, state.scene == "place" and map.regionAt(player.feetTile()) or nil, player, day.number, critters.follower())
  if visitors.discovery then
    sayNext(visitors.discovery.." added to your journal!")
    visitors.discovery = nil
  end
  raccoon.update(dt, day.hour)
  villagers.update(dt, day.hour)
  -- the Saturday market: customers come while the stall is up; leaving town packs it up
  if farmersMarket.stall then
    local inTown = state.scene == "place" and map.regionAt(player.feetTile()) == "village"
    if not inTown then
      say(farmersMarket.packUp(day.number))
    else
      farmersMarket.update(dt, { day = day.number, hour = day.hour, rainy = weather.today.rain, say = say })
    end
  end
  if state.scene=="place" and map.regionAt(player.feetTile())=="farm" then
    require("src.hens").update(dt,day.isNight())
  end
  -- (on the area map, pets walk along with her: "outdoors")
  critters.update(dt, day.hour, player, state.scene == "overworld" or not isInside())
  local result = require("src.encounter").update(dt,player)
  local reward = require("src.wildlife").reward
  if reward then
    result = result and (result.." "..reward) or reward
    require("src.wildlife").reward = nil
  end
  if result then say(result) end
  local companion = critters.follower()
  if companion then
    local walker = state.scene == "overworld" and overworld or player
    if require("src.bond").walk(companion, walker.x, walker.y, state.scene, day.number) then
      bag.add("base.wood",1)
      sayNext((companion.nickname or companion.def.name).." found a fallen branch!")
    end
  end
  -- bees gather round the bee hotel if there is one, or else the flowery yard
  if not (testing.on and testing.insects == false) then          -- data/testing.lua
    -- honeybees fly from the hive once the bees have moved in
    local h = bees.colony and bees.hive
    insects.hive = h and { x = (h.col - 0.5) * map.TILE, y = (h.row - 0.5) * map.TILE } or nil
    insects.update(dt, state.beeHotel and beeHotelSpot() or BEE_YARD, player)
  end
  effects.update(dt)
  for i = #later, 1, -1 do
    later[i].time = later[i].time - dt
    if later[i].time <= 0 then later[i].fn(); table.remove(later, i) end
  end
  -- after the raccoon-tracks message, show the weather tip
  if state.morningTip and state.messageTimer <= 0 then
    say(state.morningTip)
    state.morningTip = nil
  elseif #sayQueue > 0 and state.messageTimer <= 0.5 then
    say(table.remove(sayQueue, 1))
  end
  if raccoon.justAte then
    raccoon.justAte = false
    say(raccoon.passedBy and ("The raccoon walked right past the " .. placingName(raccoon.passedBy.id)
      .. " and ate a crop. " .. usedToAdvice(raccoon.passedBy))
      or "Oh no, the raccoon ate a crop! I'll plant another.")
  end
  if raccoon.justScared then
    raccoon.justScared = false
    quests.event("turned")
    say(raccoon.scaredBy.animal and (guardName(raccoon.scaredBy.id) .. " chased the raccoon off!")
      or ("The " .. placingName(raccoon.scaredBy.id) .. " gave the raccoon a fright! Off it runs."))
  end

  state.messageTimer = state.messageTimer - dt
  state.saveNoteTimer = (state.saveNoteTimer or 0) - dt
  input.endFrame()
end

-- The cursor: four corner brackets around a tile (or around the raccoon).
-- Bright and gently pulsing when A will do something there, faint otherwise.
-- Smooth start and stop for the zoom
local function ease(x) return x * x * (3 - 2 * x) end

-- Where the camera looks when nothing is moving between inside and outside:
-- returns the zoom and the centre of the view.
local INSIDE_ZOOM = 1.25   -- inside, everything is drawn a little bigger
local function steadyView(inside)
  local sx, sy = cutscene.view()
  if sx then return 1, sx, sy end           -- a scene aims the camera itself
  if inside then
    -- the farmhouse has several rooms now, so the camera follows Thea
    return INSIDE_ZOOM, player.x, player.y
  end
  return wideView.zoom(), player.x, player.y  -- outside, the camera follows Thea
end

-- During a doorway zoom the new side starts a little zoomed in, centred
-- near the door Thea just came through, and eases out to the normal view.
local function doorwayView()
  local e = ease(math.min(1, doorway.t))          -- 0 -> 1
  local zoom, cx, cy = steadyView(isInside())
  local door = isInside() and doorway.door.exit or doorway.door
  local dx, dy = (door.col - 0.5) * map.TILE, (door.row - 0.5) * map.TILE
  return zoom * (1 + 0.7 * (1 - e)), dx + (cx - dx) * e, dy + (cy - dy) * e
end

function love.draw()
  local started = love.timer.getTime()
  realDraw()
  drawMs = drawMs * 0.9 + (love.timer.getTime() - started) * 100
  state.perfDraw = drawMs
end

touchDraw = function()
  local started = love.timer.getTime()
  realDraw()
  if state.scene ~= "title" then touch.drawFlash(worldToLogical) end
  touch.draw(state.menu ~= nil or state.scene == "title" or cutscene.active, hud.touchFont)
  drawMs = drawMs * 0.9 + (love.timer.getTime() - started) * 100
  state.perfDraw = drawMs
end

-- Draw the world with a building's roof lifted off (src/liftoff.lua): the
-- farm, a paper haze beyond a ring round the building, the rooms in place,
-- then the house picture fading out (or back in). The rooms are drawn the
-- same size as the farm (zoom is 1, but for a moment if she steps in while
-- the view is stepped back).
local function drawLifted(view, viewW, zoom)
  local door = liftoff.door
  local lift = worldDraw.liftAt(door.col, door.row)     -- the rooms sit on the farm's ground
  local region = map.regionAt(player.feetTile()) or "farm"
  local inside = liftoff.floor ~= nil
  local fade = liftoff.eased()
  local base = { state = state, tools = tools, view = view, viewW = viewW, zoom = zoom, res = RES,
                 groundRes = screenRes < 2 and 2 or nil }
  local function ctxWith(t) for k, v in pairs(base) do t[k] = v end; return t end
  love.graphics.push()
  love.graphics.scale(zoom * RES)
  -- 1. outside (the farm or the town), without the building (and without
  --    Thea while she's inside)
  local b = door.building                               -- a town building (nil = the farmhouse)
  local outside = map.regionOfRow(door.row) or "farm"
  love.graphics.push()
  love.graphics.translate(-camera.x, -camera.y)
  worldDraw.draw(ctxWith({ region = outside, inside = false, hideHouse = not b, hideBuilding = b, noCursor = inside,
                           camX = camera.x, camY = camera.y }))
  -- 2. the paper haze, centred on the building, a ring of tiles clear around it
  if fade > 0 then
    local h = map.house
    if b then
      h = { x = (b.col1 - 1) * map.TILE, y = (b.row1 - 1) * map.TILE,
            w = (b.col2 - b.col1 + 1) * map.TILE, h = (b.row2 - b.row1 + 1) * map.TILE }
    end
    liftoff.drawHaze(h, lift, fade, camera.x, camera.y, viewW, view)
  end
  love.graphics.pop()
  -- 3. the rooms, shifted onto the house's spot: the ground floor, and the
  --    floor Thea is on if she's upstairs (the one below dims). Floors above
  --    her aren't drawn.
  if fade > 0 then
    local floors = { door.region }
    if inside and liftoff.floor ~= door.region then floors[2] = liftoff.floor end
    for i, floor in ipairs(floors) do
      local ox, oy = liftoff.offset(floor)
      local isx, isy = iso.point(ox, oy)                -- the rooms' shift on screen
      local camX, camY = camera.x - isx, camera.y - isy + lift + liftoff.raise(floor)
      love.graphics.push()
      love.graphics.translate(-camX, -camY)
      worldDraw.draw(ctxWith({ region = floor, inside = true, roomOnly = true,
                               noCursor = not (inside and floor == liftoff.floor), camX = camX, camY = camY }))
      if i < #floors then
        -- Thea is on a floor above this one: it dims under her
        local r = map.regions[floor]
        love.graphics.setColor(palette.get("ink", liftoff.data.dimBelow))
        iso.flat(function()
          love.graphics.rectangle("fill", -map.TILE, (r.first - 2) * map.TILE, (r.cols + 2) * map.TILE, (r.last - r.first + 3) * map.TILE)
        end)
      end
      love.graphics.pop()
    end
  end
  -- 4. the house picture, fading away as the roof lifts off
  love.graphics.push()
  love.graphics.translate(-camera.x, -camera.y)
  if b then worldDraw.drawBuildingOver(b, 1 - fade) else worldDraw.drawHouseOver(1 - fade) end
  love.graphics.pop()
  love.graphics.pop()
end

function realDraw()
  if state.scene == "title" then
    screen.begin()
    title.draw(state, titleContext())
    if paused then
      love.graphics.setColor(palette.get("ink", 0.6))
      love.graphics.rectangle("fill", 0, 0, screen.W, screen.H)
      love.graphics.setColor(palette.get("cream"))
      love.graphics.setFont(hud.headFont)
      love.graphics.printf("Paused", 0, screen.H / 2 - 20, screen.W, "center")
    end
    screen.finish()
    return
  end

  -- 1. Work out the zoom and where the camera looks
  local zoom, cx, cy
  local onMap = state.scene == "overworld"     -- the area map
  local lifted = not onMap and liftoff.active() and not cutscene.view()
  if onMap then zoom, cx, cy = overworld.ZOOM, overworld.x, overworld.y
  elseif lifted then
    -- a roof lifted off: the camera follows Thea in the farm frame, at the
    -- farm's own size (src/liftoff.lua)
    cx, cy = liftoff.toFarm(player.x, player.y, map.regionAt(player.feetTile()))
    zoom, cx, cy = wideView.zoom(), cx + liftoff.shiftX, cy + liftoff.shiftY
  elseif doorway and doorway.moved then zoom, cx, cy = doorwayView()
  else zoom, cx, cy = steadyView(isInside()) end
  lastZoom = zoom
  local view = BASE / zoom                    -- how tall the view is, in picture pixels
  local viewW = view * CANVAS_W / CANVAS      -- and how wide (wider on a phone held sideways)
  local inside = isInside()
  -- the centre of the view in the isometric picture, aimed at Thea's middle
  local icx, icy = iso.point(cx, cy)
  if onMap then icy = icy - (overworld.lift or 0)         -- up and down the hills with her
  else icy = icy - iso.liftAt(cx, cy) end
  if lifted and liftoff.floor then icy = icy - liftoff.raise(liftoff.floor) end   -- and up to the attic
  -- (to the nearest canvas pixel, like Thea: see iso.snap)
  local px = RES * zoom
  iso.res = (onMap or inside) and RES or px      -- Thea snaps to the same pixels as the camera
  camera.x, camera.y = math.floor((icx - viewW / 2) * px + 0.5) / px, math.floor((icy - 20 - view / 2) * px + 0.5) / px

  -- 2. Draw the world onto the small canvas, shifted so the camera's view shows
  love.graphics.setCanvas(canvas)
  -- past the edge of a place: the dark of deep woods outdoors (ink with a
  -- little green; the wider view can see some of it), plain dark indoors
  local r, g, b = palette.get("ink")
  if not inside then
    local lr, lg, lb = palette.get("leaf_dark")
    r, g, b = r + (lr - r) * 0.3, g + (lg - g) * 0.3, b + (lb - b) * 0.3
  end
  love.graphics.clear(r, g, b)
  love.graphics.push()
  love.graphics.scale(zoom * RES)
  love.graphics.translate(-camera.x, -camera.y)
  if onMap then
    overworld.draw(camera.x, camera.y, view, worldDraw, viewW)
  elseif lifted then
    love.graphics.pop(); love.graphics.push()     -- (drawLifted sets its own shift)
    drawLifted(view, viewW, zoom)
  else
    worldDraw.draw({ state = state, tools = tools, doorway = doorway, inside = inside,
                     -- (or the farm: the intro walks her in from the lane beyond the fence)
                     region = map.regionAt(player.feetTile()) or "farm",
                     camX = camera.x, camY = camera.y, view = view, viewW = viewW, zoom = zoom, res = RES,
                     groundRes = screenRes < 2 and 2 or nil })
    -- under a roof that lifts off where it stands (a greenhouse Thea built):
    -- the paper haze rings it (src/liftoff.lua roofs)
    local roof = liftoff.roof
    if roof then
      liftoff.drawHaze({ x = (roof.col - 1) * map.TILE, y = (roof.row - 1) * map.TILE,
                         w = roof.w * map.TILE, h = roof.h * map.TILE },
                       worldDraw.liftAt(roof.col, roof.row), liftoff.eased(), camera.x, camera.y, viewW, view)
    end
  end
  love.graphics.pop()

  -- Travelling: a plain fade to dark and back (Hans 2026-12-14; the old
  -- zoom and snapshot were too slow on the handheld)
  if travel then
    local dark = travel.moved and (1 - math.min(1, travel.t)) or math.min(1, travel.fade or 0)
    love.graphics.setCanvas(canvas)
    love.graphics.origin()
    love.graphics.setColor(palette.get("ink", ease(dark)))
    love.graphics.rectangle("fill", 0, 0, CANVAS_W, CANVAS)
    love.graphics.setColor(1, 1, 1)
  end

  if doorway and not doorway.captured then
    -- Keep a copy of this picture, and remember where the door is on it
    love.graphics.setCanvas(snapshot)
    love.graphics.clear(0, 0, 0, 0)
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(canvas)
    local door = isInside() and doorway.door.exit or doorway.door
    local dx, dy = iso.point((door.col - 0.5) * map.TILE, (door.row - 0.5) * map.TILE)
    doorway.sx = (dx - camera.x) * zoom * RES
    doorway.sy = (dy - camera.y) * zoom * RES
    doorway.captured = true
  elseif doorway and doorway.moved then
    -- The old picture rushes toward the door and fades out
    love.graphics.setCanvas(canvas)
    local e = ease(math.min(1, doorway.t))
    local grow = 1 + 2.5 * e
    love.graphics.setColor(1, 1, 1, 1 - e)
    -- it grows around the door, and the door drifts to the middle of the view
    local px = doorway.sx + (CANVAS_W / 2 - doorway.sx) * e
    local py = doorway.sy + (CANVAS / 2 - doorway.sy) * e
    love.graphics.draw(snapshot, px, py, 0, grow, grow, doorway.sx, doorway.sy)
  end
  love.graphics.setCanvas()

  -- 3. Shrink the 800x800 canvas smoothly to 720
  love.graphics.setColor(1, 1, 1)   -- white = draw the canvas with its own colours

  -- From here on we draw the 720x720 picture, fitted into the real window
  screen.begin()
  love.graphics.draw(canvas, 0, 0, 0, screen.W / CANVAS_W, screen.H / CANVAS)
  -- the watercolour-on-paper finish over the world (src/paper.lua, data/look.lua)
  paper.draw(0, 0, screen.W, screen.H)


  -- 4. On-screen text and icons, drawn at full size so they stay sharp
  -- (in the middle square on a wide phone screen, as on the R36)
  screen.beginSquare()
  -- (the HUD hides while a menu is open: the menus' big words need the room;
  -- the latest message still shows on top, so the shops can say "Bought ...")
  if not state.menu and not cutscene.active then
    hud.draw(state, farm.carrots, player.energy)
    minimap.draw(state, overworld, player)
  end
  if state.menu == "letter" then letter.draw(state)
  elseif state.menu == "backpack" then backpack.draw(state, menuContext())
  elseif state.menu == "journal" then journal.draw(state)
  elseif state.menu == "pause" or state.menu == "options" or state.menu == "sprites" or state.menu == "trial" or state.menu == "hero" then pauseMenu.draw(state, pauseContext())
  elseif state.menu then menus.draw(state, menuContext()) end
  if state.menu and state.menu ~= "letter" and state.menu ~= "hero" then hud.drawMessage(state, screen.H - 70) end
  screen.endSquare()
  -- a wide phone screen: dim the world beside the square too while a menu is open
  if state.menu and screen.W > screen.H then
    local side = math.floor((screen.W - screen.H) / 2)
    love.graphics.setColor(palette.get("ink", 0.55))
    love.graphics.rectangle("fill", 0, 0, side, screen.H)
    love.graphics.rectangle("fill", side + screen.H, 0, screen.W - side - screen.H, screen.H)
  end

  -- A scene playing: black bars, fades, words (src/cutscene.lua)
  cutscene.draw()

  -- Falling asleep: fade to dark and back
  if sleepTimer then
    local a = 1 - math.abs(sleepTimer / (SLEEP_FADE / 2) - 1)
    love.graphics.setColor(palette.get("ink", a))
    love.graphics.rectangle("fill", 0, 0, screen.W, screen.H)
  end

  -- Paused in the background: dim the picture and say so
  if paused then
    love.graphics.setColor(palette.get("ink", 0.6))
    love.graphics.rectangle("fill", 0, 0, screen.W, screen.H)
    love.graphics.setColor(palette.get("cream"))
    love.graphics.setFont(hud.headFont)
    love.graphics.printf("Paused", 0, screen.H / 2 - 20, screen.W, "center")
  end
  love.graphics.setColor(1, 1, 1)
  screen.finish()
end

-- The window changed size (on a PC): fit the picture again
function love.resize(w, h)
  refit(w, h)
end

-- Touch screens (src/touch.lua): turning a spot on the 720x720 picture into
-- a world point and back. They use the zoom and camera of the last frame drawn.
-- (Hills are drawn lifted up the screen, so a tap on a hillside is over
-- ground further back than the flat sum says. Hans, 2026-12-16: tapping on
-- the farm's hill picked a spot up to two tiles off. So: look along the
-- line of ground under the finger, from the front, and take the first spot
-- whose drawn place reaches up to the finger, the ground you actually see.)
local function logicalToWorld(logicalX, logicalY)
  local canvasX, canvasY = logicalX * CANVAS_W / screen.W, logicalY * CANVAS / screen.H
  local sx, sy = canvasX / (lastZoom * RES) + camera.x, canvasY / (lastZoom * RES) + camera.y
  if state.scene == "overworld" then return iso.toWorld(sx, sy + (overworld.lift or 0)) end
  local function drawnY(x, y) return select(2, iso.point(x, y)) - iso.liftAt(x, y) end
  local x, y = iso.toWorld(sx, sy + 160)       -- in front of anything a hill could lift (160 = the tallest)
  for _ = 1, 160 do                            -- back in 3-pixel steps until the ground reaches the finger
    if drawnY(x, y) <= sy then break end
    x, y = x - 3, y - 3
  end
  -- then halve the last step a few times to land on it exactly
  local lo = 0
  local hi = 3
  for _ = 1, 6 do
    local mid = (lo + hi) / 2
    if drawnY(x + mid, y + mid) <= sy then lo = mid else hi = mid end
  end
  return x + lo, y + lo
end

function worldToLogical(worldX, worldY)
  local sx, sy = iso.point(worldX, worldY)
  if state.scene == "overworld" then sy = sy - (overworld.lift or 0)
  else sy = sy - iso.liftAt(worldX, worldY) end
  local k = lastZoom * RES * screen.H / CANVAS
  return (sx - camera.x) * k, (sy - camera.y) * k
end

-- The four corners of a tile, for the glow
local function tileCorners(col, row)
  local T = map.TILE
  local x0, y0 = (col - 1) * T, (row - 1) * T
  return { { x0, y0 }, { x0 + T, y0 }, { x0 + T, y0 + T }, { x0, y0 + T } }
end

-- Can the player do anything with a tap right now?
local function touchBlocked()
  return state.menu or paused or sleepTimer or player.isBusy() or doorway or travel
end

-- An animal, person or the raccoon drawn under the finger, or nil. Their
-- pictures stand up from their feet, so the finger can be on their body.
local function subjectAt(logicalX, logicalY)
  local k = lastZoom * RES * screen.H / CANVAS     -- logical pixels per picture pixel
  local best, bestD
  local function try(x, y, thing)
    local fx, fy = worldToLogical(x, y)
    local dx, dy = logicalX - fx, logicalY - fy
    if math.abs(dx) <= 16 * k and dy >= -44 * k and dy <= 10 * k then
      local d = math.abs(dx) + math.abs(dy + 16 * k)
      if not best or d < bestD then best, bestD = thing, d end
    end
  end
  for _, a in ipairs(critters.list) do
    if a.state ~= "away" then try(a.x, a.y, a) end
  end
  for _, v in ipairs(villagers.list) do
    if v.present then try(v.x, v.y, v) end
  end
  if raccoon.isActive() then try(raccoon.x, raccoon.y, raccoon) end
  return best
end

-- The free spot next to a tile that's nearest Thea, to stand on while
-- she works on that tile (or the tile itself if there's none)
local function standingSpotFor(col, row)
  local best, bestD
  for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
    local c, r = col + d[1], row + d[2]
    local x, y = (c - 0.5) * map.TILE, (r - 0.5) * map.TILE
    if not map.isSolid(x, y) and map.heightAt(c, r) >= 0 then
      local dist = player.distanceTo(x, y)
      if not best or dist < bestD then best, bestD = { x = x, y = y }, dist end
    end
  end
  return best or { x = (col - 0.5) * map.TILE, y = (row - 0.5) * map.TILE }
end

-- Turn to a world point and press A, as if the A button had been pressed
local function actToward(x, y)
  player.faceToward(x, y)
  input.press("use")
end

-- A quick tap on the game: like pressing A there. Thea walks up to the
-- animal, person or tile first if it's out of reach.
local function touchTap(logicalX, logicalY)
  -- the title, or a letter on screen: a tap anywhere is A
  if state.scene == "title" or state.menu == "letter" or cutscene.active then
    input.press("confirm")
    return
  end
  if touchBlocked() then return end
  local worldX, worldY = logicalToWorld(logicalX, logicalY)
  local col, row = map.tileOf(worldX, worldY)
  local tileX, tileY = (col - 0.5) * map.TILE, (row - 0.5) * map.TILE

  -- the area map: tapping just walks there (step on a place to go in)
  if state.scene == "overworld" then
    touch.flashAt(tileCorners(col, row))
    touch.walkTo(tileX, tileY)
    return
  end

  -- an animal or a person: go up to them and press A
  local who = subjectAt(logicalX, logicalY)
  if who then
    touch.flashAt({ { who.x, who.y } })
    if player.distanceTo(who.x, who.y) <= 30 then
      touch.cancelWalk()
      actToward(who.x, who.y)
    else
      -- stop a little short of them, on her side
      local d = player.distanceTo(who.x, who.y)
      local stopX = who.x + (player.x - who.x) / d * 20
      local stopY = who.y + (player.y - who.y) / d * 20
      touch.walkTo(stopX, stopY, false, function()
        if player.distanceTo(who.x, who.y) <= 40 then actToward(who.x, who.y) end
      end)
    end
    return
  end

  -- a tile: press A on it, walking next to it first if it's out of reach
  touch.flashAt(tileCorners(col, row))
  local playerCol, playerRow = player.feetTile()
  local facingCol, facingRow = player.facingTile()
  local adjacent = math.abs(col - playerCol) + math.abs(row - playerRow) == 1
  if (col == facingCol and row == facingRow)
      or (col == state.target.col and row == state.target.row and state.target.label) then
    touch.cancelWalk()
    input.press("use")
  elseif adjacent then
    touch.cancelWalk()
    actToward(tileX, tileY)
  elseif col == playerCol and row == playerRow then
    touch.cancelWalk()
    input.press("use")             -- tapping Thea herself: A on what she faces
  else
    local spot = standingSpotFor(col, row)
    touch.walkTo(spot.x, spot.y, false, function()
      local c, r = player.feetTile()
      if math.abs(col - c) + math.abs(row - r) <= 1 then actToward(tileX, tileY) end
    end)
  end
end

-- Touch and hold: run toward the finger (no A at the end). Called every
-- frame while the finger stays down; first is true on the first frame.
function touchHold(logicalX, logicalY, first)
  if touchBlocked() then return end
  local worldX, worldY = logicalToWorld(logicalX, logicalY)
  local col, row = map.tileOf(worldX, worldY)
  if first then touch.flashAt(tileCorners(col, row)) end
  touch.walkTo((col - 0.5) * map.TILE, (row - 0.5) * map.TILE, state.scene ~= "overworld")
end

-- The game lost or got back focus, or was hidden or shown. While it's in
-- the background, world time stops (see love.update). On the R36 Max the
-- game always has focus, so this never happens there.
-- Going into the background also saves the game, so nothing is lost if a
-- phone closes the app while it's away (phones often do).
local function backgroundChanged()
  local wasPaused = paused
  paused = not (hasFocus and isVisible)
  if paused and not wasPaused and state.scene ~= "title"
      and not sleepTimer and not travel and not doorway then
    local ok, err = save.write(gatherSave())
    if ok then state.hasSave = true else print("Save failed: " .. tostring(err)) end
  end
end
function love.focus(f)
  hasFocus = f
  backgroundChanged()
end
function love.visible(v)
  isVisible = v
  backgroundChanged()
end

-- Pass button presses to the input module
function love.textinput(text)
  if state.naming then require("src.companion_names").type(state.naming,text) end
end

function love.keypressed(key)
  input.keypressed(key,state.naming)
  if input.wasPressed("touchTest") and not touch.test then
    touch.enableTest()
    refit()
    installTouchMode()
  end
end

function love.gamepadpressed(_, button)
  input.gamepadpressed(button)
end

function love.gamepadaxis(_, axis, value)
  input.gamepadaxis(axis, value)
end

function love.touchpressed(id, x, y)
  local wasOn = touch.on
  touch.enable()
  if not wasOn then
    refit()
    installTouchMode()
  end
  touch.pressed(id, x, y, state.menu ~= nil or state.scene == "title" or cutscene.active, touchTap)
end

function love.touchmoved(id, x, y)
  touch.moved(id, x, y)
end

function love.touchreleased(id)
  touch.released(id, touchTap)
end

function love.mousepressed(x, y, button, istouch)
  if istouch or button ~= 1 or not touch.test then return end
  touch.mousepressed(x, y, state.menu ~= nil or state.scene == "title" or cutscene.active, touchTap)
end

function love.mousereleased(_, _, _, istouch)
  if not istouch and touch.test then touch.released("mouse", touchTap) end
end
