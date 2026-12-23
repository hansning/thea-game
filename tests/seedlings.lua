-- tests/seedlings.lua: trays on the potting bench, selling seedlings, and
-- villagers remembering the one they bought (src/seedlings.lua).
-- Run from the repo folder with:  luajit tests/seedlings.lua
love = { graphics = {}, timer = { getTime = function() return 0 end } }
package.path = "./?.lua;" .. package.path
local data = require("data.seedlings")
local crops = require("data.crops")
local people = require("data.villagers").people
local prices = require("data.market")
local seedlings = require("src.seedlings")
local market = require("src.market")
local villagers = require("src.villagers")
local fm = require("src.farmers_market")
local farm = require("src.farm")
local bag = require("src.bag")
local day = require("src.day")

local function check(ok, msg)
  print((ok and "PASS " or "FAIL ") .. msg)
  if not ok then os.exit(1) end
end
require("data.testing").on = false      -- the real numbers
farm.setup(); market.reset(); seedlings.reset(); villagers.reset()
day.number = 1
local calendar = require("data.calendar")
local TOMATO = "base.tomato_seedling"

-- 1. the bench
bag.items["base.tomato_seeds"] = 13
check(seedlings.sow("base.tomato") == data.nights and bag.count("base.tomato_seeds") == 7, "a tray takes six seeds")
local ok, why = seedlings.sow("base.pepper")
check(not ok and why == "seeds", "no seeds, no tray")
seedlings.sow("base.tomato")
bag.items["base.pepper_seeds"] = 6
ok, why = seedlings.sow("base.pepper")
check(not ok and why == "full" and bag.count("base.pepper_seeds") == 6, "a full bench keeps the seeds in the bag")
check(seedlings.collect() == 0, "nothing to pot up yet")
day.number = 1 + data.nights
check(seedlings.collect() == 12 and bag.count(TOMATO) == 12 and seedlings.freePlace() == 1, "both trays pot up into the bag")

-- 2. planting one: a head start
local plot
for _, p in ipairs(farm.plots) do
  if p.field and not p.blocked and farm.canApply({ type = "loosen", plot = p.id }) then plot = p; break end
end
farm.apply({ type = "loosen", plot = plot.id }); farm.apply({ type = "rake", plot = plot.id })
farm.apply({ type = "plant", plot = plot.id, crop = "base.tomato", seedling = true })
check(math.abs(plot.growth / crops["base.tomato"].growTime - data.headStart) < 0.001, "a seedling has a head start")

-- 3. the stand sells them, and two villagers remember theirs
day.number = 4
local before = market.money
market.putOut(TOMATO, 2); market.putOut("base.pepper_seedling", 1)
local earned, buyers = market.overnight()
check(earned == 2 * prices.crops[TOMATO].sell + prices.crops["base.pepper_seedling"].sell and market.money == before + earned, "the pots sell")
check(#buyers == 2 and buyers[1].crop ~= buyers[2].crop, "two villagers bought, two different kinds")
local id = buyers[1].id
check(not seedlings.remember(id, "base.squash"), "one at a time: they're still growing the first")

-- 4. asking, stage by stage
check(not seedlings.askAbout(id), "nothing to tell on the first day")
local v = villagers.get(id)
for i, days in ipairs(data.tellAfter) do
  day.number = 4 + days
  check(seedlings.askAbout(id) == crops[buyers[1].crop].name:lower(), "news at stage " .. i)
  local friendship = v.friendship
  local line = villagers.talk(v, day.number, seedlings.ask(id))
  check(line and not line:find("{crop}", 1, true), "they say: " .. line)
  check(v.friendship == friendship + 1 + data.friendship, "asking adds a bit more friendship")
  check(not seedlings.askAbout(id), "each bit of news comes once")
  if i == 1 then       -- memories survive a save
    local saved = seedlings.saveData()
    seedlings.loadData(saved)
    check(seedlings.bought[id].told == 1 and seedlings.growing(id), "saved and loaded")
  end
end
check(not seedlings.growing(id) and seedlings.remember(id, "base.squash"), "after the harvest they'd like another")

-- 5. winter comes first
seedlings.reset(); day.number = 3 * calendar.daysPerSeason - 2
seedlings.remember("base.owen", "base.bok_choy")
day.number = 3 * calendar.daysPerSeason + 1
check(seedlings.ask("base.owen"):find("frost", 1, true) and not seedlings.growing("base.owen"), "the frost gets a late one")

-- 6. out of season they stay on the stand
market.stand = { [TOMATO] = 3 }
earned, buyers = market.overnight()
check(earned == 0 and #buyers == 0 and market.stand[TOMATO] == 3, "nobody buys tomato seedlings in winter")

-- 7. the Fivesday market: the customer you see is the one who remembers
seedlings.reset(); day.number = 5; market.stand = {}
fm.loadData(nil)
fm.hooks = { count = bag.count, take = bag.take, give = bag.add, pay = function() end }
bag.items = { [TOMATO] = 6 }
check(fm.setUp(5, false), "seedlings go on the market table")
fm.customers = { { state = "waiting", wants = { { crop = TOMATO, n = 1 } }, def = { painted = "grandma" } } }
local words, paid = fm.serve(5)
check(paid == fm.price(TOMATO), "sold: " .. words)
check(seedlings.bought["base.townsfolk_grandma"].crop == "base.tomato", "the woman with the basket remembers it")
check(fm.phrase(TOMATO, 2) == "2 pots of tomato seedlings", "customers can ask for them")

-- 8. the words: every stage has some, short enough, nobody left out
for _, set in ipairs({ data.lines, data.people["base.marguerite"], data.people["base.owen"], data.people["base.paloma"] }) do
  for key, lines in pairs(set) do
    for _, line in ipairs(type(lines) == "table" and lines or { lines }) do
      check(#line <= 130, key .. " line fits the speech box")
    end
  end
end
for who in pairs(data.people) do check(people[who], who .. " exists") end
seedlings.loadData(nil)
check(seedlings.freePlace() == 1 and not next(seedlings.bought), "older saves start with an empty bench")
print("All seedling checks passed.")
