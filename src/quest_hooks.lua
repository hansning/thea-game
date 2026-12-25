local farm = require("src.farm")
local critters = require("src.critters")
local catching = require("src.catching")
local villagers = require("src.villagers")
local bag = require("src.bag")
local quests = require("src.quests")
local day = require("src.day")
local stats = require("src.stats")            -- Thea's own stats and skills
local house = require("src.house")
local crops = require("data.crops")
local market = require("src.market")
local farmersMarket = require("src.farmers_market")
local deterrents = require("src.deterrents")
local repairs = require("src.repairs")
local testing = require("data.testing")

return function(game)

-- What src/quests.lua needs to know about the rest of the game
local function vegCount()
  local n = farm.carrots
  for id in pairs(crops) do
    if id ~= "base.carrot" then n = n + bag.count(id) end   -- carrots are counted on their own
  end
  return n
end

-- Until "The barn cat" is done, she waits near the porch where the note says she is.
critters.stayNearPorch = function(a)
  if a.id ~= "base.barn_cat" then return false end
  local st = quests.status["base.q_cat"]
  return not (st and st.state == "done")
end

quests.hooks = {
  -- how much of a step is done already, before the task came along
  already = function(step)
    local what = step.what
    if step.kind == "sort" then return house.sortedCount() end
    if step.kind == "plant" then return #farm.cropPlots() - require("src.farm_finds").onions(farm) end   -- (planted before the task came along)
    if step.kind == "shed" then return farm.rebuilt[game.SHED] and 1 or 0 end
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
    if step.kind == "look" and what == "cold_frame" then      -- (nothing broken left to look at)
      return #repairs.broken("cold_frame") == 0 and 1 or 0
    end
    if step.kind == "cook" then return bag.count(what) end
    if step.kind == "stall" then return farmersMarket.lastMarket > 0 and 1 or 0 end
    if step.kind == "net" and step.distinct then      -- (Paloma's guide; the others ask for fresh catches)
      local n = 0
      for _ in pairs(catching.bugs) do n = n + 1 end
      return n, catching.bugs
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
    for _, rep in ipairs(r.mend and repairs.broken(r.mend) or {}) do farm.apply({ type = "rebuild", id = rep.id }) end
    for id, n in pairs(r.friends or {}) do
      local v = villagers.get(id)
      if v then v.friendship = v.friendship + n end
    end
  end,
  say = game.sayNext,
  did = stats.event,                     -- jobs that count for tasks also teach Thea something
  have = function(what)
    if what == "veg" then return vegCount() end
    if what == "base.carrot" then return farm.carrots end
    return bag.count(what)
  end,
  date = function(today) return day.seasonOf(today).key, day.dayOfSeason(today), day.year(today) end,
  storySkipped = function() return testing.on and testing.skipStory end,
  -- running totals some tasks wait for (data/quests.lua "needs")
  tally = function(name)
    if name == "standSold" then return market.sold end
    if name == "brokenFrames" then return #repairs.broken("cold_frame") end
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
end
