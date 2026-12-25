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
local function state() return quests.status[ID] and quests.status[ID].state end
local function wickDone(day)            -- a farm where she's been to the Wick
  quests.loadData({ ["base.q_wick"] = { s = "done", c = { 1, 3 } } }, day)
end

-- the note comes under the door the morning after, not before day 4
wickDone(3)
assert(state() == nil, "too early")
quests.morning(4)
assert(state() == "active" and #repairs.broken("cold_frame") == 3)

-- straight to town with the wood in her bag: they own up, but one thing's left to see
bag.add("base.wood", 6)
assert(quests.talk(DEZ):find("It was us"))
assert(quests.talk(DEZ):find("Pim too"))
assert(quests.talk(PIM):find("found us"))
assert(quests.talk(PIM) == nil, "Pim says it once")
assert(quests.talk(DEZ):find("Pim too") and bag.count("base.wood") == 6)
quests.event("look", "cold_frame")
assert(said[#said]:find("slingshot"))
-- halfway through, saved and loaded again
quests.loadData(quests.saveData(), 5)
local before = villagers.talk(villagers.get(DEZ), 5)
assert(quests.talk(DEZ):find("really came back"))
assert(state() == "done" and bag.count("base.wood") == 0)
assert(#repairs.broken("cold_frame") == 0, "the frames are mended")
for _, rep in ipairs(require("data.repairs")) do
  if rep.kind == "cold_frame" then
    local p = farm.plotAt(rep.tiles[1][1], map.regions.farm.first + rep.tiles[1][2] - 1)
    assert(p.soil == "bed" and p.glass, "a raked bed under glass")
  end
end
assert(said[#said]:find("heron"))
-- they talk differently afterwards
local later = villagers.get(DEZ).def.later.lines
local after = villagers.talk(villagers.get(DEZ), 6)
local found
for _, l in ipairs(later) do found = found or l == after; assert(l ~= before) end
assert(found)

-- she mended all three herself first: no note
wickDone(9); quests.morning(10)
assert(state() == nil, "nothing broken, nothing to be sorry for")
-- she mends them after the note came: it can still be finished
farm.rebuilt["base.cold_frame_1"], farm.rebuilt["base.cold_frame_2"], farm.rebuilt["base.cold_frame_3"] = nil, nil, nil
quests.morning(11)                       -- (let in...)
if state() ~= "active" then quests.morning(12) end
for i = 1, 3 do farm.apply({ type = "rebuild", id = "base.cold_frame_" .. i }) end
quests.event("look", "cold_frame"); bag.add("base.wood", 6)
quests.talk(PIM); quests.talk(DEZ); quests.talk(DEZ)
assert(state() == "done")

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
print("PASS the hooligans: the note, owning up, mended frames, their day")
