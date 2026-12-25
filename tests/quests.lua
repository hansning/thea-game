-- tests/quests.lua: plays through all of Thea's first-spring tasks
-- (data/quests.lua) with the rules in src/quests.lua, without the game.
-- Run from the repo folder with:  luajit tests/quests.lua

package.path = "./?.lua;" .. package.path
local quests = require("src.quests")
local list = require("data.quests")

local function check(ok, msg)
  print((ok and "PASS " or "FAIL ") .. msg)
  if not ok then os.exit(1) end
end

-- 0. The data makes sense: unique IDs, "after" names real tasks, steps have text
local seen = {}
for _, q in ipairs(list) do
  check(not seen[q.id], q.id .. " has a unique ID")
  seen[q.id] = true
  for _, a in ipairs(q.after or {}) do check(quests.byId[a] ~= nil, q.id .. " comes after a real task (" .. a .. ")") end
  check(q.intro and q.done and q.title and q.from, q.id .. " has a title, intro, done line and sender")
  for _, s in ipairs(q.steps) do check(type(s.text) == "string" and s.kind, q.id .. ": step " .. s.text) end
end

-- A pretend game: a bag with soup and vegetables, money, friendships
local game = { money = 0, said = {}, have = {}, friends = {} }
local date = { "spring", 1, 1 }      -- the season, the day of it and the year
quests.hooks = {
  date = function() return date[1], date[2], date[3] end,
  storySkipped = function() return false end,
  already = function() return 0 end,
  skip = function(step) return step.needs == "insects" end,   -- like testing mode: no bugs
  reward = function(q)
    local r = q.reward or {}
    game.money = game.money + (r.money or 0)
    for id, n in pairs(r.friends or {}) do game.friends[id] = (game.friends[id] or 0) + n end
  end,
  say = function(t) table.insert(game.said, t) end,
  have = function(what) return game.have[what] or 0 end,
  take = function(what, n) game.have[what] = game.have[what] - n end,
}

local function state(id) return quests.status[id] and quests.status[id].state end
local function pages() local n = #quests.inbox; quests.inbox = {}; return n end

-- 1. A new farm: the first tasks come one after another (data/opening.lua)
quests.reset()
check(state("base.q_home") == "active" and state("base.q_shed") == nil, "a new farm starts with one task, the boxes")
check(quests.nextPage(false, function(p) return not p.indoors end) == nil, "the note waits until she's indoors")
check(quests.nextPage().title == "Home again", "and then she reads it")

quests.event("sort"); quests.event("sort")
check(state("base.q_home") == "active", "two boxes isn't enough")
quests.event("sort")
check(state("base.q_home") == "done", "three boxes finish Home again")
check(state("base.q_tidy") == "active" and state("base.q_shed") == nil, "the yard to tidy comes next")
for _ = 1, 5 do quests.event("clear") end
check(state("base.q_shed") == "active" and state("base.q_bed") == nil, "then the shed, and the bed waits for its tools")
check(quests.nextPage().title == "From Mum's diary", "the last piece hides a page of Mum's diary")
check(quests.nextPage().scene == "shed", "a look at the shed")

-- clearing the shed brings the first bed along
quests.event("shed") quests.event("scrub", nil, 3)
check(state("base.q_shed") == "done" and state("base.q_bed") == "active", "the shed cleared: a first bed starts")
pages()
-- steps count in any order
for _ = 1, 4 do quests.event("plant", "base.carrot") end
for _, k in ipairs({ "pull", "rake" }) do for _ = 1, 4 do quests.event(k) end end
check(state("base.q_bed") == "active", "watering still to do")
check(state("base.q_wick") == nil, "Meet the Wick waits for the bed")
for _ = 1, 6 do quests.event("water") end
check(state("base.q_bed") == "done", "a first bed is done")
check(state("base.q_first_night") == "active" and state("base.q_wick") == nil and quests.nextPage() == nil,
  "the first evening comes next, without a page to read")
check(state("base.q_cat") == nil, "the barn cat waits for the second day")
quests.event("supper")
check(state("base.q_wick") == nil, "supper, and then a night's sleep")
quests.event("sleep")
check(state("base.q_wick") == "active" and quests.nextPage().scene == "wick", "Meet the Wick begins in the morning")
quests.morning(2)
check(state("base.q_cat") == "active" and pages() == 1, "the cat's note comes on day 2")
for _ = 1, 3 do quests.event("pet", "base.barn_cat") end
check(state("base.q_cat") == "done", "the barn cat, petted on 3 days")

-- 2. The Wick: visiting, then three different people
quests.event("visit", "base.village")
quests.talk("base.marguerite"); quests.talk("base.marguerite")
check(state("base.q_wick") == "active", "talking to the same person twice counts once")
quests.talk("base.owen"); quests.talk("base.paloma")
check(state("base.q_wick") == "done" and game.money == 10, "everyone met: +$10")
check(state("base.q_stand") == "waiting" and state("base.q_raccoon") == "waiting", "two people want a word")
pages()

check(quests.talk("base.marguerite") ~= nil and state("base.q_stand") == "active", "Marguerite asks about the stand")
quests.event("harvest", "base.carrot", 4); quests.event("harvest", "base.tomato", 3)
quests.event("earn", nil, 12); quests.event("earn", nil, 12)
check(state("base.q_stand") == "done", "picked 5 and earned $20")
check(state("base.q_woods") == "waiting", "Marguerite has another favour")

quests.talk("base.owen")
quests.event("craft", "base.scarecrow"); quests.event("place", "base.scarecrow")
quests.event("turned"); quests.event("turned")
check(state("base.q_raccoon") == "done", "the raccoon is kept off twice")

-- 3. Bugs are skipped (no insects), so making the net is all that's left
quests.talk("base.paloma")
check(state("base.q_bugs") == "active", "Paloma's field guide")
quests.event("craft", "base.bug_net")
check(state("base.q_bugs") == "done", "skipped steps don't block a task")
quests.talk("base.paloma"); quests.event("tame", "base.cottontail")
check(state("base.q_rabbit") == "done", "the cottontail trusts Thea")
quests.talk("base.owen"); quests.event("tame", "base.red_fox")
check(state("base.q_fox") == "done", "the fox trusts Thea")

quests.talk("base.marguerite")
quests.event("look", "I", 1, "base.village")
quests.event("visit", "base.north_woods")
quests.event("look", "I", 1, "base.north_woods"); quests.event("look", "I", 1, "base.north_woods")
quests.event("look", "F", 1, "base.north_woods")
check(state("base.q_woods") == "active", "looks elsewhere, or the same spot twice, don't count")
quests.event("look", "e", 1, "base.north_woods")
check(state("base.q_woods") == "done", "three wildlife spots in the woods")

-- 4. The soup waits for day 6
pages()
quests.morning(5)
check(state("base.q_soup") == nil, "no soup letter before day 6")
quests.morning(6)
check(state("base.q_soup") == "active", "the soup letter comes on day 6")
game.have["base.carrot_soup"] = 1
check(quests.talk("base.marguerite") == quests.byId["base.q_soup"].steps[2].remind, "she can't take soup that isn't cooked yet")
quests.event("cook", "base.carrot_soup")
quests.talk("base.marguerite")
check(state("base.q_soup") == "done" and game.have["base.carrot_soup"] == 0, "the soup is handed over")

quests.talk("base.owen")
game.have.veg = 4
quests.talk("base.owen")
check(state("base.q_supper") == "active" and game.have.veg == 4, "four vegetables aren't enough")
local summer = require("data.calendar").daysPerSeason + 1
quests.morning(summer)
quests.loadData(quests.saveData(), summer)
check(state("base.q_supper") == "active", "supper survives the change to summer and a reload")
game.have.veg = 7
quests.talk("base.owen")
check(state("base.q_supper") == "done" and game.have.veg == 1, "six vegetables for the supper")

-- The Fivesday market (midyear): asked only once the stand has sold 30 bunches
local sold = 0
quests.hooks.tally = function(name) return name == "standSold" and sold or 0 end
quests.morning(20)
check(state("base.q_market") == nil, "no market invitation before 30 bunches are sold")
sold = 30
quests.morning(21)
check(state("base.q_market") == "waiting", "30 bunches sold: the market farmer wants a word")
check(quests.talk("base.townsfolk_farmer") ~= nil and state("base.q_market") == "active", "he asks Thea to join")
quests.event("craft", "base.wheelbarrow")
quests.event("talk", "base.townsfolk_fisher"); quests.event("talk", "base.townsfolk_fisher")
quests.event("talk", "base.townsfolk_girl")
quests.event("stall")
for _ = 1, 5 do quests.event("serve") end
check(state("base.q_market") == "active", "saying hello to the same vendor twice counts once")
quests.event("talk", "base.townsfolk_grandma")
check(state("base.q_market") == "done", "a first market morning finishes the task")
-- the wild places' tasks begin by walking in (watching and finishing: tests/shy_animals.lua)
check(state("base.q_dunes") == "waiting" and #select(2, quests.journal()) == 0, "nothing gives away the wild places' tasks")
for _, q in ipairs(require("data.quests")) do
  if q.from == "arrive" then
    quests.arrive(q.at)
    check(state(q.id) == "active", q.title .. " begins on arriving")
    for _, step in ipairs(q.steps) do
      for n = 1, step.count or 1 do quests.event(step.kind, step.what or n, 1, step.where) end
      if step.kind == "give" then
        game.have[step.what] = step.count
        quests.talk(step.to)
      end
    end
  end
end
local _, _, done, total = quests.journal()
local seasonal = 0
for _, q in ipairs(list) do if q.season then seasonal = seasonal + 1 end end
check(#done == total - seasonal, "every task without a season is done")

-- 5. Saving and loading by task ID, keeping tasks this version doesn't know
local saved = quests.saveData()
saved["addon.q_future"] = { s = "active", c = { 1 } }
quests.loadData(saved, 12)
check(state("base.q_supper") == "done" and #quests.inbox == 0, "a loaded save keeps every task, with no pages to reread")
check(quests.saveData()["addon.q_future"] ~= nil, "unknown tasks are kept for newer versions")
quests.loadData(nil, 1)
check(state("base.q_home") == "active", "an older save without tasks starts them fresh")

-- 6. Testing mode without the barn cat: her task is quietly done, no note to read
quests.hooks.skip = function(step) return step.needs ~= nil end
quests.reset()
for _ = 1, 3 do quests.event("sort") end
for _ = 1, 5 do quests.event("clear") end
quests.event("shed") quests.event("scrub", nil, 3)
for _, kind in ipairs({ "pull", "rake", "plant", "water" }) do quests.event(kind, nil, 4) end
pages()
quests.morning(2)
check(state("base.q_cat") == "done" and pages() == 0, "a task testing mode can't run is skipped without a note")


local bugs = quests.byId["base.q_bugs"]
check(bugs.steps[2].distinct and bugs.steps[2].text:find("late spring") and bugs.intro:find("fireflies at dusk"),
  "the journal explains when three different catches are possible")
for _, recipe in ipairs(require("data.recipes")) do
  if recipe.id == "base.bug_net" then
    check(recipe.about:find("(B)", 1, true), "the net recipe agrees with the sweep button")
  end
end
check(quests.byId["base.q_stand"].intro:find("whole stack") and quests.byId["base.q_soup"].intro:find("mailbox")
  and quests.byId["base.q_soup"].steps[1].text:find("3 carrots, 1 water"), "warn before selling and explain how to recover")

quests.hooks.skip = function() return false end
quests.hooks.already = function(step)
  if step.kind == "net" then return 1, { ["base.bumblebee"] = 2 } end
  return 0
end
quests.loadData({ ["base.q_bugs"] = { s = "active", c = { 1, 0 } } }, 10)
quests.event("net", "base.bumblebee")
quests.event("net", "base.monarch")
check(state("base.q_bugs") == "active", "a repeat of an early catch cannot be the third kind")
quests.event("net", "base.firefly")
check(state("base.q_bugs") == "done", "a third species completes the guide")

-- 7. "Quiet as a rabbit" comes after "Meet the Wick" (not after Paloma's guide)
quests.hooks.already = function() return 0 end
-- (a real save has the opening tasks done by now; without them they'd start again and add letters)
local function saveWith(more)
  local data = {}
  for _, id in ipairs({ "base.q_home", "base.q_tidy", "base.q_shed", "base.q_bed", "base.q_cat", "base.q_wick" }) do
    local counts = {}
    for i, step in ipairs(quests.byId[id].steps) do counts[i] = step.count or 1 end
    data[id] = { s = "done", c = counts }
  end
  for id, saved in pairs(more or {}) do data[id] = saved end
  return data
end
quests.loadData(saveWith(), 3)
check(state("base.q_bugs") == "waiting" and state("base.q_rabbit") == "waiting" and pages() == 0,
  "after Meet the Wick, both of Paloma's tasks are waiting")
quests.talk("base.paloma")
check(state("base.q_bugs") == "active" and state("base.q_rabbit") == "waiting" and pages() == 1,
  "Paloma gives the field guide first, one task per chat")
quests.talk("base.paloma")
check(state("base.q_bugs") == "active" and state("base.q_rabbit") == "active" and pages() == 1,
  "a second chat gives the rabbit task even while the guide is unfinished")

-- Older save partway through the guide, with the rabbit already tame when Paloma asks
quests.hooks.already = function(step)
  return (step.kind == "tame" and step.what == "base.cottontail") and 1 or 0
end
quests.loadData(saveWith({ ["base.q_bugs"] = { s = "active", c = { 1, 1 } } }), 8)
check(state("base.q_bugs") == "active" and state("base.q_rabbit") == "waiting" and pages() == 0,
  "loading a save partway through the guide unlocks the rabbit task as waiting")
quests.talk("base.paloma")
check(state("base.q_rabbit") == "done" and state("base.q_bugs") == "active"
  and quests.status["base.q_bugs"].counts[2] == 1,
  "if the cottontail is already tame when Paloma asks, the task finishes at once")
quests.hooks.already = function() return 0 end

-- 8. The rest of the year (data/quests_year.lua)
quests.hooks.skip = function() return false end
quests.hooks.tally = function() return 999 end
local function done(id)
  local counts = {}
  for i, step in ipairs(quests.byId[id].steps) do counts[i] = step.count or 1 end
  return { s = "done", c = counts }
end
local function springDone()
  local data = {}
  for _, q in ipairs(list) do if not q.season and not q.at then data[q.id] = done(q.id) end end
  return data
end
local function seasonTasks()      -- how many season tasks have come along
  local n = 0
  for _, q in ipairs(list) do if q.season and quests.status[q.id] then n = n + 1 end end
  return n
end
date = { "spring", 25, 1 }
quests.loadData(springDone(), 25)
check(seasonTasks() == 0, "the second spring's tasks stay away in the first")
date = { "autumn", 28, 1 }
quests.loadData(springDone(), 88)
check(seasonTasks() == 1, "someone who's behind gets one season task, not a heap")
quests.morning(89)
quests.loadData(quests.saveData(), 90)
check(seasonTasks() == 1, "and no second one for a few days, even after a reload")
quests.morning(91)
check(seasonTasks() == 2, "then the next one")

-- Bringing one thing isn't blocked by another task that's still half done
date = { "autumn", 28, 1 }
local give = { ["base.q_autumn_walnuts"] = { s = "active", c = { 0, 0 } }, ["base.q_autumn_pawpaw"] = { s = "active", c = { 1, 0 } } }
local data = springDone()
for id, st in pairs(give) do data[id] = st end
quests.loadData(data, 88)
game.have = { ["base.pawpaw_fruit"] = 2 }
quests.talk("base.farida")
check(state("base.q_autumn_pawpaw") == "done" and state("base.q_autumn_walnuts") == "active", "a finished errand isn't held up by an unfinished one")

-- "Report back" only counts once there's something to report
data = springDone(); data["base.q_summer_fireflies"] = { s = "active", c = { 0, 0 } }
quests.loadData(data, 40)
quests.talk("base.paloma")
quests.event("net", "base.firefly", 3)
check(state("base.q_summer_fireflies") == "active", "a chat before the fireflies isn't a report")
quests.talk("base.paloma")
check(state("base.q_summer_fireflies") == "done", "a chat after them is")

-- Testing mode: story pages wait, the year's own pages still open
quests.inbox = { { title = "a", story = true }, { title = "b" } }
check(quests.nextPage(true).title == "b" and quests.nextPage(true) == nil and quests.nextPage().title == "a",
  "testing mode only holds back the first spring's pages")

-- Every one of them can be started, finished, and is kept short enough to read
local places, people = require("data.places"), require("data.villagers").people
local map = require("src.map")
quests.hooks.have = function() return 999 end
quests.hooks.take = function() end
for _, q in ipairs(require("data.quests_year")) do
  date = { q.season or "summer", q.seasonDay or 1, q.year or 1 }
  data = springDone()
  for _, a in ipairs(q.after or {}) do data[a] = done(a) end
  for _, other in ipairs(list) do if other.season and other ~= q and not data[other.id] then data[other.id] = done(other.id) end end
  quests.loadData(data, 200)
  quests.morning(200)
  if q.at then quests.arrive(q.at) end
  if people[q.from] then quests.talk(q.from) end
  local ok = state(q.id) == "active"
  local last
  for _, s in ipairs(q.steps) do
    if s.kind == "look" then
      -- the thing to look at is really on that place's map
      local found = false
      for _, region in pairs(map.regions) do
        if region.place == s.where then
          for row = region.first, region.last do
            for col = 1, map.cols or 200 do if map.letter(col, row) == s.what then found = true end end
          end
        end
      end
      if s.where == "base.lookout_ridge" and s.what == "-" then found = true end   -- (the bench: src/hot_spring.lua)
      ok = ok and found
      if not found then print("nothing to look at:", q.id, s.where, s.what) end
    end
    if s.kind == "give" or s.last then last = s
    elseif s.distinct and type(s.what) == "table" then for _, w in ipairs(s.what) do quests.event(s.kind, w, 1, s.where) end
    else quests.event(s.kind, s.kind == "pet" and s.what[1] or s.what, s.count, s.where) end
  end
  if last then quests.talk(last.to or last.what) end
  check(ok and state(q.id) == "done", q.id .. " can be started and finished")
  check(#q.title <= 23 and #q.done <= 95, q.id .. " has a short title and ending")
end
print("All quest checks passed")
