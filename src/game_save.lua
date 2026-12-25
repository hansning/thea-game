local map = require("src.map")
local farm = require("src.farm")
local player = require("src.player")
local critters = require("src.critters")
local catching = require("src.catching")
local chunks = require("src.chunks")
local villagers = require("src.villagers")
local day = require("src.day")
local weather = require("src.weather")
local pickups = require("src.pickups")
local plants = require("src.plants")          -- picking from shrubs and nut trees; sap taps
local hens = require("src.hens")
local bees = require("src.bees")              -- the beehive: honey, wax, pollination
local guide = require("src.field_guide")      -- the journal's field guide: what Thea has found
local bag = require("src.bag")
local quests = require("src.quests")
local stats = require("src.stats")            -- Thea's own stats and skills
local house = require("src.house")
local crops = require("data.crops")
local market = require("src.market")
local freshness = require("src.freshness")
local farmersMarket = require("src.farmers_market")
local deterrents = require("src.deterrents")
local save = require("src.save")
local farming = require("data.farming")
local wardrobe = require("src.wardrobe")
local heroes = require("data.heroes")

return function(game)
local state = game.state

-- Old saves (from before the bee hotel could be moved) had it here
local OLD_BEE_HOTEL = { col = 10, row = 7 }   -- (on the farm's old layout)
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
    toolOwned = game.toolOwned,
    hasGear = function(id) return bag.built[id] ~= nil or bag.count(id) > 0 end,
    animals = critters.list,
    bugs = catching.bugs,
  }
end

-- what the Fivesday market (src/farmers_market.lua) needs from the rest of the game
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
    -- what the start screen shows for this save spot
    summary = { name = game.heroName(), date = day.monthName() .. " " .. day.dayOfMonth(),
                year = day.year(), money = market.money },
    day = day.number,
    calendar = day.saveData(),             -- how long seasons are, so a date survives a change
    farm = farm.saveData(),
    bag = { items = bag.items, built = bag.built },
    pickups = pickups.list,
    water = state.water,
    toolIndex = state.toolIndex,
    carried = state.carried,
    learned = state.learned,               -- what she has: the shed's tools ("base.shed_tools")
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
    apothecary = require("src.apothecary").saveData(),   -- and Farida
    bakery = require("src.bakery").saveData(),   -- what Ambrose has bought today
    villagers = villagers.saveData(),      -- friendships, by villager ID
    explored = chunks.saveData(),          -- where the area map's fog has lifted
    request = require("src.requests").current or false,
    quests = quests.saveData(),            -- tasks: by task ID (data/quests.lua)
    opening = require("src.opening").saveData(),   -- true while the first tasks keep her on the farm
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
  day.loadData(data.day, data.calendar)    -- older saves: the same point of the same season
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
  game.applyUpgrades()
  pickups.list = data.pickups or {}
  state.water = math.min(data.water or state.canCapacity, state.canCapacity)
  state.carried = data.carried or { "base.scythe", "base.broadfork" }
  state.learned = data.learned
  local learnedOld = not state.learned
  if learnedOld then
    -- older saves (before the shovel-and-can start, 2026-12-09) keep every
    -- tool: the broadfork is known, and the shed counts as cleared
    state.learned = { ["base.broadfork"] = true }
    farm.rebuilt[game.SHED] = true
    for _, rep in ipairs(map.repairs) do                 -- the fence and the dock are whole
      if rep.kind == "fence_gap" or rep.kind == "dock" then farm.rebuilt[rep.id] = true end
    end
  end
  -- the shed stands open from the start now, and its tools are hers once she has taken
  -- them down (2026-12-25). Farms where she had cleared the boards have them already.
  local olderTools = state.learned["base.shed_tools"] == nil
  if olderTools then
    state.learned["base.shed_tools"] = learnedOld or false
    for _, id in ipairs(data.farm and data.farm.rebuilt or {}) do       -- (from the save itself: the shed is always open now)
      if id == game.SHED then state.learned["base.shed_tools"] = true end
    end
  end
  -- (her shovel used to do the broadfork's job: those farms get the broadfork at once)
  if olderTools and state.learned["base.shed_tools"] then state.learned["base.broadfork"] = true end
  farm.rebuilt[game.SHED] = true
  state.toolIndex, state.heldId = data.toolIndex or 1, nil
  state.speedIndex = math.min(data.speedIndex or farming.startSpeed, #farming.speeds)
  require("src.encounter").stop(false)
  critters.loadData(data.animals, data.day, true)   -- placed after quests load below
  catching.loadData(data.catching)            -- older saves have none: nothing caught yet
  villagers.loadData(data.villagers)          -- older saves: nobody met yet
  -- (before version 5 the area map had another shape, so what was explored
  -- of it starts over: only home and the town are known)
  chunks.loadData(data.version >= 5 and data.explored or nil)
  state.seed = crops[data.seed or ""] and data.seed or "base.carrot"
  require("src.apothecary").loadData(data.apothecary)
  require("src.bakery").loadData(data.bakery)      -- older saves: nothing sold there yet
  market.loadData(data.market)      -- older saves: starting money and carrot seeds
  -- (the first bed used to start with mowing and digging; its steps are weeds, rake, seeds, water now)
  local oldBed = olderTools and data.quests and data.quests["base.q_bed"]
  if oldBed and oldBed.c and #oldBed.c == 5 then table.remove(oldBed.c, 1) end
  quests.loadData(data.quests, data.day)   -- older saves: the first tasks start now
  local firstBed = quests.status["base.q_bed"]          -- (not planted yet: Mum's garden still needs weeding)
  if farm.finds and not (firstBed and firstBed.state == "done") then require("src.farm_finds").overgrow(farm) end
  require("src.opening").loadData(data.opening)   -- older saves: she can leave whenever she likes
  critters.newDay(data.day)                -- after quests load, so the cat starts by the porch if needed
  freshness.loadData(data.freshness)       -- older saves: everything picked counts as picked today
  farmersMarket.loadData(data.farmersMarket)   -- older saves: a new market-goer
  require("src.seedlings").loadData(data.seedlings)   -- older saves: an empty bench
  plants.loadData(data.plants, data.version)             -- older saves: nothing picked or tapped yet
  guide.loadData(data.guide)               -- older saves: found again as Thea looks around
  syncFreshness()
  require("src.requests").load(data.request)
  villagers.marketDay = farmersMarket.isMarketDay(day.number)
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

game.applySave = applySave
game.gatherSave = gatherSave
game.guideContext = guideContext
game.picked = picked
game.saveGame = saveGame
game.syncFreshness = syncFreshness
game.takePicked = takePicked
end
