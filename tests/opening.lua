-- tests/opening.lua: the guided first tasks (src/opening.lua, data/opening.lua):
-- Thea's thoughts, the gate in the top fence, and never being trapped.
-- Run from the repo folder with:  luajit tests/opening.lua

package.path = "./?.lua;" .. package.path
local quests = require("src.quests")
local opening = require("src.opening")
local data = require("data.opening")
local scenes = require("data.cutscenes")

local function check(ok, msg)
  print((ok and "PASS " or "FAIL ") .. msg)
  if not ok then os.exit(1) end
end

-- 0. Every thought belongs to a real step, and every scene exists
for _, t in ipairs(data.thoughts) do
  local q, found = quests.byId[t.task], false
  for _, s in ipairs(q and q.steps or {}) do found = found or s.kind == t.kind end
  check(found and (t.say or t.people), t.task .. " " .. t.kind .. " is a real step with something to think")
  check(not t.needs or t.fetch, t.kind .. ": a thought for when the tool is in the shed")
end
for _, id in ipairs({ "base.q_home", "base.q_tidy", "base.q_shed", "base.q_bed", "base.q_first_night" }) do      -- everything before the gate
  for _, s in ipairs(quests.byId[id].steps) do
    local found = false
    for _, t in ipairs(data.thoughts) do found = found or t.task == id and t.kind == s.kind and t.wall ~= nil end
    check(found, id .. " " .. s.kind .. ": she remembers something at the gate")
  end
end
for _, q in ipairs(require("data.quests")) do check(not q.scene or scenes[q.scene], q.id .. ": its scene exists") end
for name, late in pairs(data.late) do check(scenes[name] and scenes[late], late .. " exists") end

-- 1. The gate, step by step
local ctx = { region = "farm", water = 5, seeds = 10, late = false,
  tired = function() return false end, carries = function() return true end }
local function context() return ctx end
local function wait(seconds)          -- the first thought in that many seconds
  for _ = 1, seconds * 2 do
    local text, item = opening.update(0.5, context, true)
    if text then return text, item end
  end
end
local function saying(kind, text)
  for _, t in ipairs(data.thoughts) do
    if t.kind == kind then for _, s in ipairs(t.say or {}) do if s == text then return true end end end
  end
end

quests.reset(); opening.start()
check(opening.holding(1) and opening.clock(1) == data.clock, "a new game: she stays on the farm and the clock is slow")
check(saying("sort", wait(3)), "she thinks of the first step within 3 seconds")
check(wait(20) == nil, "and doesn't go on about it")
check(saying("sort", wait(30)), "but thinks of it again when nothing gets done")
local nagged = false
for i = 1, 12 do opening.explore(i * 8, 40) nagged = nagged or wait(8) ~= nil end
check(not nagged, "looking around new ground holds the reminders back")
for _ = 1, 9 do opening.explore(96, 40) nagged = nagged or wait(8) ~= nil end
check(nagged, "but not going round the same spot")
check(opening.bump():find("unpack") ~= nil, "at the gate she remembers Mum")
check(opening.bump() == nil, "without saying it twice in a row")
for _ = 1, 3 do quests.event("sort") end
check(saying("clear", wait(3)), "then the yard to tidy")
for _ = 1, 5 do quests.event("clear") end
check(saying("shed", wait(3)), "then the shed")
quests.event("shed")
check(saying("scrub", wait(3)), "then the rust to scrub off")
quests.event("scrub", nil, 3)
ctx.carries = function(id) return id ~= "base.rake" end
for _, kind in ipairs({ "pull", "rake" }) do
  if kind == "rake" then
    check(wait(3):find("rake") ~= nil, "without the rake she thinks of fetching it")
    ctx.carries = function() return true end
  end
  check(saying(kind, wait(3) or wait(60)), "thinks about: " .. kind)
  if kind == "pull" then
    -- proper work clothes: a wish, once she has got her city jeans muddy
    quests.event(kind, nil, 1)
    ctx.cityClothes = true
    check(wait(3) == nil, "one spot weeded: no wish for work clothes yet")
    quests.event(kind, nil, 1)
    local wish, gives = wait(3)
    check(wish == data.clothes.wish and gives.once == "clothes" and not gives.item, "two spots weeded: she wishes for work clothes")
    ctx.cityClothes = false                                  -- (main.lua remembers she has wished)
    quests.event(kind, nil, 2)
  else
    quests.event(kind, nil, 4)
  end
end

-- Dad's overalls: in the first box after the three of the first task
local owned = {}
check(opening.clothesIn(3, owned) == nil and next(owned) == nil, "not in the first three boxes")
check(opening.clothesIn(4, owned) == data.clothes.found and owned["base.plaid_overalls"], "the next box has Dad's overalls")
check(opening.clothesIn(5, owned) == nil, "and only that one")
check(require("src.wardrobe").byId[data.clothes.item], "they're clothes the game knows")

-- Mum's apron: one memory, the first time it goes on
local had = {}
check(opening.worn("base.hoodie", had) == nil and opening.worn(data.apron.item, had) == data.apron.say
  and opening.worn(data.apron.item, had) == nil, "the apron brings back how Mum started a day, once")
check(opening.worn(data.clothes.item, had) == data.clothes.worn and opening.worn(data.clothes.item, had) == nil,
  "so do Dad's overalls, once")

-- 2. Never trapped
local bread
for _, m in ipairs(require("data.meals")) do bread = m.id == data.bread.item and m or bread end
check(bread and bread.energy * data.bread.count >= 50, "Marguerite's bread keeps her going")
ctx.seeds = 0
local _, packet = wait(3)
check(packet == data.spareSeeds and require("data.items")[packet.item], "out of seeds: a packet turns up")
ctx.seeds = 6
check(select(2, wait(60)) == nil, "only one")
ctx.tired = function() return true end
check(wait(60) == data.tired, "worn out: she thinks of bed")
ctx.tired = function() return false end
quests.event("plant", nil, 4)
ctx.water = 0
check(wait(3) == data.empty, "an empty can: she thinks of the well")
check(opening.holding(data.openDay) == false, "after a few days the gate opens whatever is left")

-- 3. Saving part way, and older saves
local saved, tasks = opening.saveData(), quests.saveData()
quests.loadData(tasks, 1); opening.loadData(saved)
check(opening.holding(1), "a game saved part way still holds her")
opening.loadData(nil)
check(not opening.holding(1) and opening.clock(1) == 1, "an older save never does")
opening.loadData(true)

-- 4. The last step opens it
quests.event("water", nil, 4)
ctx.water, ctx.tins = 5, true
check(wait(5):find("seed tins"), "a bed planted: there's still day left to look around")
check(saying("supper", wait(60)) and opening.wall():find("Supper"), "and then supper")
quests.event("supper")
check(saying("sleep", wait(5)) and quests.status["base.q_wick"] == nil, "then bed")
quests.event("sleep")
check(opening.holding(1), "held until the scene that sends her to the Wick")
check(opening.scene("base.q_wick", "wick", 10) == "wick" and not opening.holding(1), "which opens the gate")
check(opening.scene("base.q_wick", "wick", 18) == "wick_late", "in the evening she'll wait for morning")
check(opening.saveData() == nil, "and nothing more is saved")

-- 5. In the Wick she thinks of whoever is left
quests.event("visit", "base.village")
ctx.region = "village"
quests.event("talk", "base.marguerite")
check(wait(60):find("Owen") ~= nil, "Marguerite met: Owen next")
quests.event("talk", "base.owen"); quests.event("talk", "base.paloma")
check(wait(200) == nil, "and once everyone's met she has nothing more to say")

-- 6. The shed cleared before the boxes: no scene pointing at it
quests.reset()
quests.hooks.already = function(step) return step.kind == "shed" and 1 or step.kind == "scrub" and 3 or 0 end
for _ = 1, 3 do quests.event("sort") end
for _ = 1, 5 do quests.event("clear") end
local stale = false
for _, p in ipairs(quests.inbox) do stale = stale or p.scene == "shed" end
check(not stale and quests.status["base.q_bed"].state == "active", "no scene about a shed she's already cleared")

-- a game that had already met the Wick doesn't get a first night
quests.reset()
quests.status["base.q_bed"] = { state = "done", counts = {}, seen = {} }
quests.status["base.q_home"] = { state = "done", counts = {}, seen = {} }
quests.status["base.q_wick"] = { state = "active", counts = { 0, 0 }, seen = {} }
quests.morning(9)
check(quests.status["base.q_first_night"] == nil, "older games are past the first night")

-- a new farm's first night has no raccoon, and the intro lets go just inside the gap
do
  local raccoon, map = require("src.raccoon"), require("src.map")
  raccoon.newDay(1, 20, "base.clear")
  assert(raccoon.visitedTonight, "no raccoon on the first night")
  raccoon.newDay(4, 20, "base.clear")
  assert(not raccoon.visitedTonight, "the raccoon comes later on")
  local place
  for _, step in ipairs(require("data.cutscenes").intro) do if step[1] == "walk" then place = step end end
  assert(map.gateX == (place[2] - 0.5) * map.TILE
    and map.gateY == (place[3] - 0.5 + map.regions.farm.first - 1) * map.TILE, "the hero doesn't jump when the intro ends")
  print("PASS a quiet first night, and the intro ends where the player starts")
end
