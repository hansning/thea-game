-- tests/barn_cat.lua: checks that the barn cat stays near the porch until
-- "The barn cat" (base.q_cat) is done, then roams the farm again.
-- Run from the repo folder with:  luajit tests/barn_cat.lua

love = {
  graphics = {},
  math = { random = math.random },
  timer = { getDelta = function() return 0 end },
}
package.path = "./?.lua;" .. package.path
math.randomseed(42)

local testing = require("data.testing")
testing.on = false

local map = require("src.map")
local farm = require("src.farm")
local critters = require("src.critters")
local quests = require("src.quests")
local farming = require("data.farming")

farm.setup()
require("src.quest_hooks")({ sayNext = function() end, SHED = "base.shed", hasShedTools = function() return false end })

local function check(ok, msg)
  print((ok and "PASS " or "FAIL ") .. msg)
  if not ok then os.exit(1) end
end

local T = map.TILE
local PORCH_LIMIT = 6 * T
local function distFromPorch(a)
  local dx, dy = a.x - map.startX, a.y - map.startY
  return math.sqrt(dx * dx + dy * dy)
end

local function checkSafeSpot(a, label)
  local c, r = map.tileOf(a.x, a.y)
  check(not map.isSolid(a.x, a.y) and map.heightAt(c, r) >= 0,
    label .. " (" .. math.floor(a.x) .. "," .. math.floor(a.y) .. " tile " .. c .. "," .. r .. ")")
end

-- Check the porch spot itself is walkable and dry.
check(not map.isSolid(map.startX, map.startY) and map.heightAt(map.tileOf(map.startX, map.startY)) >= 0,
  "the spot outside the door is open and dry")

-- Run the cat through 5 whole days on the real map (6 AM to 10 PM each day).
local player = { x = map.startX, y = map.startY + 2 * T, facingVector = function() return 0, 1 end }
local function runFiveDays(startDay, label)
  local farthest = 0
  local secondsPerDay = 16 * farming.secondsPerHour
  local dt = 0.2
  local steps = math.floor(secondsPerDay / dt)
  for d = startDay, startDay + 4 do
    critters.newDay(d)
    local cat = critters.get("base.barn_cat")
    checkSafeSpot(cat, label .. " day " .. d .. " morning")
    farthest = math.max(farthest, distFromPorch(cat))
    for i = 1, steps do
      local hour = 6 + (i * dt) / farming.secondsPerHour
      critters.update(dt, hour, player, true)
      local dist = distFromPorch(cat)
      if dist > farthest then farthest = dist end
      if map.isSolid(cat.x, cat.y) or map.heightAt(map.tileOf(cat.x, cat.y)) < 0 then
        check(false, label .. " day " .. d .. " stepped onto blocked/water tile at " .. cat.x .. "," .. cat.y)
      end
    end
  end
  return farthest
end

-- 1. New farm: quests reset before critters.newDay (as in main.lua).
critters.reset(1)
quests.reset()
critters.newDay(1)
local cat = critters.get("base.barn_cat")
check(cat ~= nil and cat.tame, "new farm has the tame barn cat")
check(distFromPorch(cat) <= PORCH_LIMIT, "new farm starts the cat near the porch")
checkSafeSpot(cat, "new farm start")

-- Activate base.q_cat and run 5 whole days with it unfinished.
for _ = 1, 3 do quests.event("sort") end
for _ = 1, 5 do quests.event("clear") end quests.event("shed") quests.event("scrub", nil, 3)
for _, kind in ipairs({ "pull", "rake", "plant", "water" }) do quests.event(kind, nil, 4) end
quests.morning(2)            -- (her task waits for the second day)
check(quests.status["base.q_cat"] and quests.status["base.q_cat"].state == "active",
  "base.q_cat is active")
local unfinishedMax = runFiveDays(1, "unfinished")
print(string.format("Farthest distance (task unfinished): %.1f px (%.2f tiles)", unfinishedMax, unfinishedMax / T))
check(unfinishedMax <= PORCH_LIMIT, "cat stays within 6 tiles of the porch for 5 days while task is unfinished")

-- 2. Fallback: if no spot is free nearby, she starts outside the door.
do
  local realIsSolid = map.isSolid
  map.isSolid = function() return true end
  local ok, err = pcall(function()
    critters.newDay(6)
    check(cat.x == map.startX and cat.y == map.startY, "fallback puts her at the spot outside the door")
  end)
  map.isSolid = realIsSolid
  if not ok then error(err) end
end

-- 3. Coming home from town and the bell while task is unfinished.
cat.state = "follow"
cat.bond = 100
cat.x, cat.y = 50, 50
critters.bell = nil
critters.engaged = 0
critters.bringPets(map.farmEntryX, map.farmEntryY)
check(cat.state == "wander" and distFromPorch(cat) <= PORCH_LIMIT,
  "coming home from town without the bell returns the cat near the porch")
checkSafeSpot(cat, "after coming home from town")

-- With the bell rung for her, she still follows Thea from the farm gate.
critters.bell = cat.id
cat.state = "follow"
critters.bringPets(map.farmEntryX, map.farmEntryY)
check(cat.state == "follow" and cat.x == map.farmEntryX and cat.y == map.farmEntryY,
  "with the bell rung for her, she still comes to Thea at the gate")

-- Recalling her with the bell puts her near the porch while the task is unfinished.
check(critters.ring(cat), "recalling the cat with the bell works")
check(cat.state == "wander" and distFromPorch(cat) <= PORCH_LIMIT,
  "bell recall returns the cat near the porch while task is unfinished")
checkSafeSpot(cat, "after bell recall")

-- Helping with a wild animal still brings her to Thea's side.
critters.bell = nil
critters.engaged = 0
critters.callPets()
critters.update(0.1, 12, player, true)
check(cat.state == "follow", "helping with a wild animal still calls the cat over")
critters.engaged = 0
critters.update(0.1, 12, player, true)
check(cat.state == "wander", "after helping she goes back to wandering")

-- 4. Finish the task and run 5 whole days: she should roam well past 6 tiles.
for _ = 1, 3 do quests.event("pet", "base.barn_cat") end
check(quests.status["base.q_cat"].state == "done", "base.q_cat is done after petting on 3 days")
-- Also check that a loaded save (cat placed after quests load, as in src/game_save.lua) lets her roam.
local savedAnimals = critters.saveData()
local savedQuests = quests.saveData()
critters.loadData(savedAnimals, 7, true)
quests.loadData(savedQuests, 7)
critters.newDay(7)
local finishedMax = runFiveDays(7, "finished")
print(string.format("Farthest distance (task finished): %.1f px (%.2f tiles)", finishedMax, finishedMax / T))
check(finishedMax > PORCH_LIMIT, "cat roams farther than 6 tiles from the porch once task is done")

-- 5. Loading an unfinished save after a finished session puts her back at the porch.
critters.loadData(savedAnimals, 2, true)
quests.loadData({ ["base.q_home"] = { s = "done", c = { 3 } }, ["base.q_cat"] = { s = "active", c = { 1 } } }, 2)
critters.newDay(2)
cat = critters.get("base.barn_cat")
check(distFromPorch(cat) <= PORCH_LIMIT, "loaded save with unfinished task starts the cat near the porch")
checkSafeSpot(cat, "loaded unfinished save")

-- 6. Testing mode without the barn cat still works without error.
testing.on = true
testing.creatures = { "base.cottontail" }
critters.reset(2)
quests.reset()
critters.newDay(1)
for _ = 1, 3 do quests.event("sort") end
for _ = 1, 5 do quests.event("clear") end quests.event("shed") quests.event("scrub", nil, 3)
for _, kind in ipairs({ "pull", "rake", "plant", "water" }) do quests.event(kind, nil, 4) end
quests.morning(2)
check(critters.get("base.barn_cat") == nil, "testing mode without the cat has no cat")
check(quests.status["base.q_cat"].state == "done", "without the cat, her task is skipped")
testing.on = false
testing.creatures = nil

-- 7. The puppy, if that's who was picked at New Game: in the cat's place, with the same task.
critters.starter = "base.farm_dog"
critters.reset(3)
quests.reset()
critters.newDay(1)
local dog = critters.get("base.farm_dog")
check(dog and dog.tame and not critters.get("base.barn_cat"), "a puppy's farm has a tame dog and no cat")
check(critters.stayNearPorch(dog) and distFromPorch(dog) <= PORCH_LIMIT, "the dog waits by the porch")
for _ = 1, 3 do quests.event("sort") end
for _ = 1, 5 do quests.event("clear") end quests.event("shed") quests.event("scrub", nil, 3)
for _, kind in ipairs({ "pull", "rake", "plant", "water" }) do quests.event(kind, nil, 4) end
quests.morning(2)
for _ = 1, 3 do quests.event("pet", "base.farm_dog") end
check(quests.status["base.q_cat"].state == "done" and not critters.stayNearPorch(dog), "petting the dog finishes the task")
dog.nickname, dog.bond = "Biscuit", 40
local kept = critters.saveData()
critters.loadData(nil, 1)
check(critters.get("base.barn_cat") and not critters.get("base.farm_dog"), "an older save has the cat")
critters.loadData(kept, 3)
check(critters.get("base.farm_dog").nickname == "Biscuit" and not critters.get("base.barn_cat"), "the dog is saved")
check(critters.starterName() == "farm dog", "and the story calls it a dog")
critters.starter = "base.barn_cat"

-- 8. Saying hello, once, when she first comes close
local opening, had = require("src.opening"), {}
check(opening.meet(dog, dog.x + 200, dog.y, had) == nil and opening.meet(dog, dog.x + 20, dog.y, had):find("dog")
  and opening.meet(dog, dog.x + 20, dog.y, had) == nil, "she says hello to it once")

print("All barn cat checks passed")
