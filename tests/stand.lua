-- tests/stand.lua: taking produce back off the farm stand (src/market.lua,
-- src/menu_context.lua, src/menus.lua) and keeping picking dates intact
-- (src/freshness.lua).
-- Run from the repo folder with:  bash tools/run_tests.sh stand

love = {
  graphics = {},
  filesystem = { getInfo = function() end },
  keyboard = { isDown = function() return false end },
  joystick = { getJoysticks = function() return {} end },
  timer = { getDelta = function() return 0 end, getTime = function() return 0 end },
  math = { random = math.random },
}
package.path = "./?.lua;" .. package.path
require("data.testing").on = false
math.randomseed(7)

local function check(ok, msg)
  print((ok and "PASS " or "FAIL ") .. msg)
  if not ok then os.exit(1) end
end

local bag = require("src.bag")
local day = require("src.day")
local farm = require("src.farm")
local market = require("src.market")
local freshness = require("src.freshness")
local menus = require("src.menus")
local seedlings = require("src.seedlings")

local said = {}
local game = {
  state = { menu = "stand", menuIndex = 1, hero = "thea", water = 0, seed = "base.carrot" },
  say = function(t) table.insert(said, t) end,
  heroName = function() return "Thea" end,
  onCraft = function() end,
  onRack = function() end,
  toolOwned = function() return false end,
  placingName = function(id) return id end,
}
local function picked(id) return id == "base.carrot" and farm.carrots or bag.count(id) end
game.syncFreshness = function()
  for _, id in ipairs(freshness.kinds) do freshness.sync(id, picked(id), day.number) end
end
require("src.menu_context")(game)

local function resetAll()
  bag.items, bag.built = {}, {}
  farm.carrots = 0
  day.number = 5
  market.reset()
  seedlings.reset()
  freshness.loadData(nil)
  said = {}
  game.state.menu, game.state.menuIndex = "stand", 1
end

local function totalInBatches(list)
  local n = 0
  for _, b in ipairs(list or {}) do n = n + b.n end
  return n
end

local function press(job)
  menus.update(game.state, { wasPressed = function(j) return j == job end }, game.menuContext())
end

local function findRow(rows, kind, crop)
  for i, r in ipairs(rows) do
    if r.kind == kind and r.crop == crop then return i, r end
  end
end

-- 1. Empty stand: nothing comes back, no take-back rows
resetAll()
local taken, parts = market.takeBack("base.tomato")
check(taken == 0 and #parts == 0, "empty stand returns nothing")
check(#menus.rows(game.state, game.menuContext()) == 0, "empty bag and empty stand have no rows")

-- 2. Full bunch and fewer than a bunch (tomatoes, per > 1)
resetAll()
local per = market.price("base.tomato").per
local sell = market.price("base.tomato").sell
check(per > 1, "tomatoes sell by the bunch (per=" .. per .. ")")
bag.add("base.tomato", per + 1)
local ctx = game.menuContext()
ctx.onPutOut("base.tomato")
check(bag.count("base.tomato") == 0 and market.stand["base.tomato"] == per + 1, "put out puts all tomatoes on the stand")
local n1, v1 = market.standTotal()
check(n1 == 1 and v1 == sell, "stand total counts one bunch before take-back")

ctx.onTakeBack("base.tomato")
check(bag.count("base.tomato") == per and market.stand["base.tomato"] == 1, "takeBack returns one full bunch")
check(said[#said] and #said[#said] > 0 and said[#said]:find("^I"), "Thea says a gentle first-person line: " .. tostring(said[#said]))
local n2, v2 = market.standTotal()
check(n2 == 0 and v2 == 0, "stand total drops after taking the bunch back")

ctx.onTakeBack("base.tomato")
check(bag.count("base.tomato") == per + 1 and market.stand["base.tomato"] == nil, "fewer than a bunch takes what's left and clears the stand entry")

-- 3. Seedling: comes back one pot at a time into the bag
resetAll()
local TOMATO_POT = "base.tomato_seedling"
bag.add(TOMATO_POT, 2)
ctx = game.menuContext()
ctx.onPutOut(TOMATO_POT)
ctx.onPutOut(TOMATO_POT)
check(bag.count(TOMATO_POT) == 0 and market.stand[TOMATO_POT] == 2, "two seedling pots on the stand")
ctx.onTakeBack(TOMATO_POT)
check(bag.count(TOMATO_POT) == 1 and market.stand[TOMATO_POT] == 1 and farm.carrots == 0, "seedling comes back one pot at a time into the bag")

-- 4. Honey: comes back one jar at a time into the bag
resetAll()
bag.add("base.honey", 3)
ctx = game.menuContext()
ctx.onPutOut("base.honey")
check(bag.count("base.honey") == 0 and market.stand["base.honey"] == 3, "three jars of honey on the stand")
local honeyBefore, honeyValBefore = market.standTotal()
ctx.onTakeBack("base.honey")
local honeyAfter, honeyValAfter = market.standTotal()
check(bag.count("base.honey") == 1 and market.stand["base.honey"] == 2, "honey comes back one jar at a time into the bag")
check(honeyAfter == honeyBefore - 1 and honeyValAfter == honeyValBefore - market.price("base.honey").sell, "tonight's total drops by one jar of honey")

-- 5. Carrots: return to farm.carrots, not the bag; rows show even when bag is empty
resetAll()
farm.carrots = 3
ctx = game.menuContext()
ctx.onPutOut("base.carrot")
check(farm.carrots == 0 and bag.count("base.carrot") == 0 and market.stand["base.carrot"] == 3, "carrots move from farm.carrots to the stand")
local rows = menus.rows(game.state, game.menuContext())
local idx, row = findRow(rows, "takeBack", "base.carrot")
check(idx == 1 and row and row.have == 3 and row.label:find("Take back", 1, true), "take-back row shows when bag is empty")

-- Keep the same row chosen while its pile lasts (even when farm.carrots goes 0 -> 1)
game.state.menuIndex = idx
press("confirm")
check(farm.carrots == 1 and bag.count("base.carrot") == 0 and market.stand["base.carrot"] == 2, "carrot returns to farm.carrots, not bag")
rows = menus.rows(game.state, game.menuContext())
local idxAfter = findRow(rows, "takeBack", "base.carrot")
check(idxAfter == 2 and game.state.menuIndex == 2, "selection stays on the take-back row after a stand row appears above it")
press("confirm")
press("confirm")
check(farm.carrots == 3 and market.stand["base.carrot"] == nil, "taking back the last carrot empties its pile")
rows = menus.rows(game.state, game.menuContext())
check(game.state.menuIndex >= 1 and game.state.menuIndex <= #rows and not findRow(rows, "takeBack", "base.carrot"), "selection clamps cleanly when the pile is gone")

-- 6. Tonight's total afterwards (overnight sale pays the reduced stand)
resetAll()
bag.add("base.tomato", 2 * per + 1)
ctx = game.menuContext()
ctx.onPutOut("base.tomato")
ctx.onTakeBack("base.tomato")
local moneyBefore = market.money
local earned = market.overnight()
check(earned == sell and market.money == moneyBefore + sell, "overnight pays only for the bunch still on the stand")
check(market.stand["base.tomato"] == 1, "the odd tomato remains on the stand after overnight")

-- 7. Freshness: picking dates survive putOut, takeBack, overnight, cold nights and save/load
resetAll()
day.number = 1
bag.add("base.tomato", per)
game.syncFreshness()
day.number = 2
bag.add("base.tomato", 1)
game.syncFreshness()
check(totalInBatches(freshness.batches["base.tomato"]) == per + 1, "bag notebook holds both batches before putOut")

-- Put all on the stand on day 2
ctx = game.menuContext()
ctx.onPutOut("base.tomato")
check(bag.count("base.tomato") == 0 and totalInBatches(freshness.batches["base.tomato"]) == 0, "bag and notebook are empty after putOut")
check(totalInBatches(market.standBatches["base.tomato"]) == per + 1, "stand remembers exact count of picking-day batches")
check(market.standBatches["base.tomato"][1].day == 1 and market.standBatches["base.tomato"][2].day == 2, "stand keeps day 1 and day 2 batches in order")

-- Save and load preserves standBatches
local saved = market.saveData()
market.loadData(saved)
check(market.standBatches["base.tomato"][1].day == 1 and market.standBatches["base.tomato"][2].day == 2, "save/load preserves standBatches")

-- Take back one bunch on day 2: oldest (day 1) comes back, day 2 stays on stand
ctx.onTakeBack("base.tomato")
game.syncFreshness()
check(bag.count("base.tomato") == per and totalInBatches(freshness.batches["base.tomato"]) == per, "no double counting in bag notebook after takeBack")
check(freshness.batches["base.tomato"][1].day == 1 and freshness.batches["base.tomato"][1].n == per, "taken-back tomatoes keep day 1 date (not refreshed to day 2)")
check(market.stand["base.tomato"] == 1 and market.standBatches["base.tomato"][1].day == 2, "remaining tomato on stand keeps day 2 date")

-- Overnight sale removes oldest sold batch and leaves odd leftover with its date
resetAll()
day.number = 1
bag.add("base.tomato", per)
game.syncFreshness()
day.number = 2
bag.add("base.tomato", 1)
game.syncFreshness()
ctx = game.menuContext()
ctx.onPutOut("base.tomato")
day.number = 3
market.overnight()
check(market.stand["base.tomato"] == 1 and market.standBatches["base.tomato"][1].day == 2, "overnight leaves odd tomato with its day 2 picking date")
day.number = 4
ctx.onTakeBack("base.tomato")
game.syncFreshness()
check(freshness.batches["base.tomato"][1].day == 2 and freshness.batches["base.tomato"][1].n == 1, "taking back overnight leftover keeps its day 2 date")
local lost = freshness.spoil(4)
check(lost["base.tomato"] == 1, "old leftover still spoils on schedule (never becomes fresher)")

-- Cold nights from the cellar are preserved through putOut and takeBack
resetAll()
day.number = 1
farm.carrots = 2
freshness.putBack("base.carrot", 1, 2, 3)
ctx = game.menuContext()
ctx.onPutOut("base.carrot")
check(market.standBatches["base.carrot"][1].cold == 3, "stand preserves cold nights")
ctx.onTakeBack("base.carrot")
check(freshness.batches["base.carrot"][1].day == 1 and freshness.batches["base.carrot"][1].cold == 3, "taking back preserves cold nights and picking day")

-- Older save without standBatches loads safely
market.loadData({ money = 10, stand = { ["base.carrot"] = 2 }, ordered = {}, mail = {} })
check(market.stand["base.carrot"] == 2 and next(market.standBatches) == nil, "older save without standBatches loads safely")

print("All stand checks passed.")
