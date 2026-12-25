local map = require("src.map")
local farm = require("src.farm")
local player = require("src.player")
local raccoon = require("src.raccoon")
local critters = require("src.critters")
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
local crops = require("data.crops")
local market = require("src.market")
local freshness = require("src.freshness")
local farmersMarket = require("src.farmers_market")
local items = require("data.items")
local farming = require("data.farming")

return function(game)
local state = game.state

-- what the hive (src/bees.lua) looks at to count the flowers round it
local beeContext = {
  plotAt = function(col, row) return farm.plotAt(col, row) end,
  plantAt = function(col, row) return map.plantAt(col, row) end,
  growth = function(plot) return plot.growth / crops[plot.crop].growTime end,
}
-- What Thea notices on the first morning of each season
local SEASON_NEWS = {
  spring = "Spring! I can smell the ground thawing.",
  summer = "Summer already. Long, warm days ahead.",
  autumn = "Autumn. The days are getting shorter... better make the most of them.",
  winter = "Winter. The ground's frozen solid until spring.",
}

local function wakeUp()
  state.scene, game.travel = "place", nil    -- she always wakes up at home
  villagers.newDay()
  -- The night passes: crops in wet ground keep growing until it dries
  local hoursAsleep = 24 - day.hour + stats.wakeHour()
  farm.season = day.season().key
  farm.passTime(hoursAsleep * farming.secondsPerHour, weather.today.dry * farming.nightDrying, game.growRate())
  -- If the raccoon hadn't come yet, it helped itself while Thea slept
  local raided = raccoon.raidWhileAsleep()
  -- remember why, before the new day clears it: a scarecrow it ignored, or one that scared it
  local passedBy = raided and raccoon.passedBy
  local scaredBy = raccoon.lastNight == "scared" and raccoon.scaredBy

  local seasonBefore = day.season()
  game.syncFreshness()                        -- what was picked yesterday counts as picked yesterday
  if farmersMarket.stall then farmersMarket.packUp(day.number) end   -- (never left up overnight)
  local yesterday = weather.today
  local rained = yesterday.rain
  day.nextMorning()
  day.hour = stats.wakeHour()            -- (earlier with the Early Riser skill)
  stats.newDay()
  weather.setDay(day.number)
  raccoon.newDay(day.number, day.sunset(), weather.today.id, true)
  farm.regrowTrees(day.number)
  require("src.ground_litter").morning(farm,rained,weather.today)
  plants.newDay(day.number, weather.today)      -- sap drips into the pails on tapped trees
  local arrivals = hens.newDay(day.season().key)
  local beeNews = bees.newDay(beeContext, day.season().key, weather.today.rain)   -- honey from the flowers
  farm.growWild(day.season().frozen)
  critters.newDay(day.number)
  local jobNews = critters.morningJobs(day.season().frozen, day.number)   -- tame animals help out
  pickups.newDay(day.number, day.season().frozen, weather.today.wind)
  require("src.winter_chores").morning(weather.today,yesterday)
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
  farm.apply({ type = "gardenMorning", day = day.number, rained = rained })
  if farm.ladybugNews then game.sayNext(farm.ladybugNews) end
  -- the neighbour's horses plough the new field at dawn (one action per tile)
  local ploughNews
  if state.ploughOrder then
    local o, n = state.ploughOrder, 0
    local w, h = game.fieldSize(o)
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
    game.takePicked(id, n)
    spoiled[id], spoiledN = n, spoiledN + n
  end
  if farm.cellar then
    for id, n in pairs(freshness.spoil(day.number, farm.cellar.stock)) do
      spoiled[id], spoiledN = (spoiled[id] or 0) + n, spoiledN + n
    end
  end
  local barrowSpoiled = farmersMarket.spoil(day.number)
  spoiledN = spoiledN + barrowSpoiled
  if spoiledN > 0 then bag.add("base.compost", spoiledN) end
  villagers.marketDay = farmersMarket.isMarketDay(day.number)
  local earned, buyers = market.overnight()      -- the stand's takings; seed orders arrive
  if earned > 0 then quests.event("earn", nil, earned) end
  if scaredBy then quests.event("turned") end   -- the raccoon turned back in the night
  local lapse = require("src.requests").morning()
  if lapse then game.sayNext(lapse) end
  quests.event("supper")                 -- (to bed without any: a crust in the dark counts)
  quests.event("sleep")
  quests.morning(day.number)             -- letters under the door
  guide.scan(game.guideContext())
  player.energy = stats.energyMax()
  player.x, player.y, player.facing = map.bedsideX, map.bedsideY, "down"
  player.action = nil
  -- Every morning the game saves (a small note shows at the top)
  state.saveNote, state.saveNoteTimer = game.saveGame(), 4
  local tip = weather.today.tip or "A mild day. Good for farming."
  if day.season() ~= seasonBefore then
    tip = SEASON_NEWS[day.season().key] .. " " .. (weather.today.tip or "")
  end
  -- the first morning of winter: there's sharpening to do, if she likes
  if day.season() ~= seasonBefore and require("src.workshop").toSharpen() then
    tip = tip .. " " .. require("data.workshop").sharpen.news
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
  if require("src.seedlings").hasMail() then tip = tip .. " There's a letter in my mailbox!" end
  if next(market.mail) then tip = tip .. " And the mail's come... seeds!" end
  if farmersMarket.isMarketDay(day.number) then
    tip = "Fivesday! Market day on Bramblewick's green, 8 AM to 1 PM. " .. tip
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
    game.say("Raccoon tracks, right past my " .. game.placingName(passedBy.id) .. "! " .. game.usedToAdvice(passedBy))
    state.morningTip = tip
  elseif raided then
    game.say("Raccoon tracks! It ate one of my crops in the night.")
    state.morningTip = tip
  elseif scaredBy and scaredBy.animal then
    game.say(game.guardName(scaredBy.id) .. " chased the raccoon off in the night. Good job!")
    state.morningTip = tip
  elseif scaredBy then
    game.say("Raccoon tracks by the " .. game.placingName(scaredBy.id) .. ", but it turned back. Phew, the crops are safe.")
    state.morningTip = tip
  else
    game.say("Morning! " .. tip)
  end
end

game.wakeUp = wakeUp
end
