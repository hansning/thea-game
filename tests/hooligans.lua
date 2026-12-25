-- tests/hooligans.lua: "Stones in the glass" (data/quests.lua), with the real farm,
-- villagers and rewards.  Run from the repo folder:  luajit tests/hooligans.lua
package.path = "./?.lua;" .. package.path
love = { graphics = {}, timer = { getTime = function() return 0 end } }
local farm, bag = require("src.farm"), require("src.bag")
local quests, villagers, repairs = require("src.quests"), require("src.villagers"), require("src.repairs")
local map = require("src.map")
local ID, DEZ, PIM = "base.q_hooligans", "base.townsfolk_dez", "base.townsfolk_pim"
local said = {}
require("src.quest_hooks")({ SHED = "base.garden_shed", sayNext = function(t) said[#said + 1] = t end })
farm.setup()
local day = require("src.day")
local function state() return quests.status[ID] and quests.status[ID].state end
-- the first day of spring in this year of the farm, and a few mornings on
local function spring(year)
  for n = 1, 9999 do
    if day.year(n) == year and day.seasonOf(n).key == "spring" and day.dayOfSeason(n) == 1 then return n end
  end
end
local function mornings(from, count)
  for n = from, from + count do day.number = n; quests.morning(n) end
end
local function supperDone(from)
  quests.loadData({ ["base.q_supper"] = { s = "done", c = { 6 } } }, from)
end

-- not in the first two years, whatever else is going on
supperDone(1)
for n = 1, spring(3) + 1, 5 do day.number = n; quests.morning(n); assert(state() == nil, "too early: day " .. n) end
-- the third spring: a letter from the two of them
supperDone(spring(3)); mornings(spring(3) + 2, 4)
assert(state() == "active")
bag.add("base.wood", 6)                  -- (she happens to have it on her)
assert(quests.talk(DEZ):find("That was us"))
assert(quests.talk(DEZ):find("Pim out too") and bag.count("base.wood") == 6)
assert(quests.talk(PIM):find("so sorry"))
assert(quests.talk(PIM) == nil, "Pim says it once")
quests.loadData(quests.saveData(), day.number)      -- halfway through, saved and loaded again
local before = villagers.talk(villagers.get(DEZ), day.number)
farm.rebuilt["base.cold_frame_2"] = true            -- (one she mended herself)
assert(#repairs.broken("cold_frame") == 2)
assert(quests.talk(DEZ):find("Leave it with us"))
assert(state() == "done" and bag.count("base.wood") == 0 and bag.count("base.cold_frame") == 2)
assert(#repairs.broken("cold_frame") == 0, "the frames are mended")
assert(said[#said]:find("heron"))
-- they talk differently afterwards
local found
local after = villagers.talk(villagers.get(DEZ), day.number)
for _, l in ipairs(villagers.get(DEZ).def.later.lines) do found = found or l == after; assert(l ~= before) end
assert(found)
-- it still comes, and can be finished, when every frame is already mended
supperDone(spring(3)); mornings(spring(3) + 2, 4)
assert(state() == "active")
bag.add("base.wood", 6); quests.talk(PIM); quests.talk(DEZ); quests.talk(DEZ)
assert(state() == "done" and bag.count("base.cold_frame") == 4)

-- Cold frames aren't a first-year job: no mending, no building, and not in the shop
farm.setup(); bag.add("base.wood", 9); bag.add("base.fibre", 9)
local stats, hardware = require("src.stats"), require("data.hardware")
stats.has = function() return true end
local rep, frame
for _, r in ipairs(require("data.repairs")) do rep = r.id == "base.cold_frame_1" and r or rep end
for _, r in ipairs(bag.recipes) do frame = r.id == "base.cold_frame" and r or frame end
local function known() for _, r in ipairs(bag.known()) do if r == frame then return true end end return false end
day.number = 1
assert(repairs.missing(rep):find("can wait") and not known() and not bag.canCraft(frame))
day.number = spring(2)
assert(repairs.missing(rep) == nil and known() and bag.canCraft(frame))
-- low tunnels in the second year too, the poly tunnel in the third
local function covers()
  local n = {}
  for _, r in ipairs(bag.known()) do n[r.id] = true end
  return n["base.tunnel"] or false, n["base.poly_tunnel"] or false
end
for year, want in ipairs({ { false, false }, { true, false }, { true, true } }) do
  day.number = spring(year)
  local low, poly = covers()
  assert(low == want[1] and poly == want[2], "covers in year " .. year)
end

-- both walk to both of their spots and home again, never into anything
villagers.reset()
local two = { villagers.get(DEZ), villagers.get(PIM) }
villagers.list = two
local seconds, arrived = require("data.farming").secondsPerHour, {}
math.randomseed(3)
for frame = 0, 15 * seconds * 30 do
  local hour = 8 + frame / (seconds * 30)
  villagers.update(1 / 30, hour)
  for _, v in ipairs(two) do
    if v.present and v.arrived then
      assert(not map.isSolid(v.x, v.y), v.id .. " in something at " .. hour)
      arrived[v.id .. v.spot] = arrived[v.id .. v.spot] or hour
    end
  end
end
for _, v in ipairs(two) do
  assert(arrived[v.id .. "green"] and arrived[v.id .. "beach"] and not v.present, v.id)
  print(v.id, "green " .. arrived[v.id .. "green"], "beach " .. arrived[v.id .. "beach"])
end
print("PASS the hooligans: the third spring, owning up, mended frames, their day")
