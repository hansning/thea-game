-- src/quests.lua: the rules for Thea's tasks (the list is data/quests.lua).
--
-- How it works, in plain words:
--   * Each task is "waiting" (it's on its way: a letter tomorrow, or someone
--     wants a word), "active" (in the journal's To do page) or "done".
--     Tasks nobody has mentioned yet aren't anywhere.
--   * The game tells this module what Thea just did, with quests.event:
--     quests.event("plant") or quests.event("tame", "base.cottontail").
--     Every active task's steps that match count up. All the steps of a task
--     count at the same time, so players can do them in any order.
--   * When every step is full, the task is done: its line is said, its reward
--     given, and the tasks that come after it are let in.
--   * Letters and chats that should be shown as a page of paper go in
--     quests.inbox; main.lua shows them one at a time (src/letter.lua).
--
-- Kinds of step (what main.lua reports, and the "what" that goes with it):
--   sort (a box), clear (a piece of clutter), shed (took the tools down from the shed's rack),
--   scrub (the rust off a tool), fetch (a tool off the rack; tool ID), pull (weeds in Mum's garden), mow, loosen, rake, plant, water, harvest (crop ID, n picked),
--   pet (animal ID), tame (animal ID), turned (the raccoon turned back),
--   visit (place ID), talk (villager ID), earn (n = dollars), craft (recipe ID),
--   place (deterrent ID), net (insect ID), look (map letter; where = place ID),
--   watch (a shy animal, data/shy_animals.lua; where = place ID), soak (in the hot spring),
--   cook (meal ID), supper (the first evening), sleep, give (handled in quests.talk: bring something to someone),
--   stall (set up at the Fivesday market), serve (n customers served there).
--
-- main.lua fills in quests.hooks, so this file doesn't need the rest of the
-- game: that keeps it small and easy to test (tests/quests.lua).
-- Saved by task ID (quests.saveData), so the list can grow without breaking saves.

local list = require("data.quests")

local quests = {}

-- What main.lua tells us about the rest of the game. The defaults do nothing,
-- so tests can run without the game.
quests.hooks = {
  already = function(step) return 0 end,      -- how much of a step is done already (tamed, built...)
  skip = function(step) return false end,     -- true when testing mode has switched off what it needs
  reward = function(q) end,                   -- hand out q.reward
  say = function(text) end,                   -- a line at the bottom of the screen
  have = function(what) return 0 end,         -- how many of an item (or "veg") Thea has
  take = function(what, n) end,               -- take them from her bag
  did = function(kind) end,                   -- every event passes through here (Thea's experience, src/stats.lua)
  date = function(today) return nil end,      -- season key, day of the season and year, for tasks with a season
  storySkipped = function() return false end, -- true while testing mode skips the story: season tasks come anyway
  tally = function(name) return 0 end,        -- a running total for "needs" ("standSold": bunches sold at the stand)
}

quests.byId = {}
for _, q in ipairs(list) do quests.byId[q.id] = q end

-- task ID -> { state = "waiting" / "active" / "done", counts = { n per step }, seen = { ... } }
quests.status = {}
quests.inbox = {}        -- pages to show: { title, sender, text }
local unknown = {}       -- saved tasks this version doesn't know (kept, so newer content survives)

-- ------------------------------------------------------------ helpers
local function stepCount(step) return step.count or 1 end

local function matches(want, got)
  if want == nil then return true end
  if type(want) == "table" then
    for _, w in ipairs(want) do if w == got then return true end end
    return false
  end
  return want == got
end

local function isDone(q, st)
  for i, step in ipairs(q.steps) do
    if st.counts[i] < stepCount(step) then return false end
  end
  return true
end

-- Is everything done except step number i?
local function othersDone(q, st, i)
  for j, other in ipairs(q.steps) do
    if j ~= i and st.counts[j] < stepCount(other) then return false end
  end
  return true
end

-- q = the task it belongs to (story = one testing mode keeps from popping up)
local function show(q, title, sender, text)
  local page = { title = title, sender = sender, text = text, story = not q.season and not q.at }
  table.insert(quests.inbox, page)
  return page
end

-- The page a task begins with (or the scene that plays instead: data/cutscenes.lua)
local function showIntro(q)
  local page = show(q, q.title, q.sender, q.intro)
  page.task, page.scene, page.indoors = q.id, q.scene, q.indoors
end

-- A task's steps that are already done before it starts (the fox is already
-- tame...) or that testing mode has made impossible are filled in.
local function catchUp(q, st)
  for i, step in ipairs(q.steps) do
    if quests.hooks.skip(step) then
      st.counts[i] = stepCount(step)
      st.skipped = st.skipped or {}
      st.skipped[i] = true
    else
      local count, kinds = quests.hooks.already(step)
      -- A bug caught before Paloma asked must not count again after she asks.
      if step.distinct and kinds then
        for id in pairs(kinds) do st.seen[i .. ":" .. id] = true end
      end
      st.counts[i] = math.max(st.counts[i], math.min(stepCount(step), count or 0))
    end
  end
end

local finish, unlock   -- below

-- Tasks with a season come one at a time, a few days apart, so a player who's
-- behind doesn't get a heap of letters on one morning.
local SEASON_GAP = 3
local lastSeasonDay    -- the day the last one came along

local function inSeason(q, today)
  if not q.season then return true end
  local season, dayOfSeason, year = quests.hooks.date(today)
  if season ~= q.season or dayOfSeason < (q.seasonDay or 1) or year < (q.year or 1) then return false end
  return lastSeasonDay == nil or today - lastSeasonDay >= SEASON_GAP
end

local function activate(q)
  local st = quests.status[q.id]
  st.state = "active"
  catchUp(q, st)
  -- testing mode switched off everything it needs (the barn cat isn't on the
  -- farm): it's quietly done, so the tasks after it can still come along
  local allSkipped = st.skipped ~= nil
  for i = 1, #q.steps do if not (st.skipped and st.skipped[i]) then allSkipped = false end end
  if allSkipped then
    st.state = "done"
    unlock(quests.today)
    return
  end
  -- (a scene that shows her where to go is no use once she's been: no page then)
  if not q.quiet and not (q.scene and isDone(q, st)) then showIntro(q) end
  if isDone(q, st) then finish(q) end
end

-- Let in the tasks whose earlier tasks are all done. today = day number.
-- "found" ones start at once; "door" ones wait for the morning; a
-- villager's wait until Thea talks to them.
function unlock(today)
  for _, q in ipairs(list) do
    if not quests.status[q.id] and (today or 1) >= (q.fromDay or 1) and inSeason(q, today or 1) then
      local ready = not (q.unless and quests.status[q.unless])
      for _, before in ipairs(q.after or {}) do
        local b = quests.status[before]
        local skipped = q.season and before == "base.q_supper" and quests.hooks.storySkipped()
        if not (b and b.state == "done") and not skipped then ready = false end
      end
      -- some tasks also wait for a running total (sold 30 bunches...)
      local tally = quests.hooks.tally
      if q.needs and not (tally and tally(q.needs.tally) >= q.needs.count) then ready = false end
      if ready then
        local counts = {}
        for i = 1, #q.steps do counts[i] = 0 end
        quests.status[q.id] = { state = "waiting", counts = counts, seen = {}, day = q.season and today or nil }
        if q.season then lastSeasonDay = today end
        if q.from == "found" then activate(q) end
      end
    end
  end
end

quests.today = 1
function finish(q)
  local st = quests.status[q.id]
  st.state = "done"
  quests.hooks.reward(q)
  quests.hooks.say(q.done)
  if q.page then show(q, "From Mum's diary", "A loose page", q.page) end
  if q.finale then show(q, q.title, "", q.finale) end
  unlock(quests.today)
end

-- ------------------------------------------------------------ the game calls these
-- Start (a new farm, or a save from before tasks existed)
function quests.start(today)
  quests.today = today or 1
  unlock(quests.today)
end

-- Something happened. kind = what (see the top), what = which thing,
-- n = how many (default 1), where = the place it happened (for "look")
function quests.event(kind, what, n, where)
  n = n or 1
  if quests.hooks.did then quests.hooks.did(kind) end
  for _, q in ipairs(list) do
    local st = quests.status[q.id]
    if st and st.state == "active" then
      local changed = false
      for i, step in ipairs(q.steps) do
        if step.kind == kind and step.kind ~= "give" and matches(step.what, what)
            and (step.where == nil or step.where == where) and st.counts[i] < stepCount(step)
            and (not step.last or othersDone(q, st, i)) then
          if step.distinct then
            local key = i .. ":" .. tostring(what)
            if not st.seen[key] then
              st.seen[key] = true
              st.counts[i] = st.counts[i] + 1
              changed = true
            end
          else
            st.counts[i] = math.min(stepCount(step), st.counts[i] + n)
            changed = true
          end
        end
      end
      if changed and isDone(q, st) then finish(q) end
    end
  end
end

-- Thea talks to a villager. Returns a line for them to say instead of their
-- usual one, or nil. A task they were waiting to give starts here (shown as
-- a page), and a "give" step is handed over here.
function quests.talk(villagerId)
  -- 0. a "talk" step may have words of its own for this person, the first time
  local says
  for _, q in ipairs(list) do
    local st = quests.status[q.id]
    for i, step in ipairs(st and st.state == "active" and q.steps or {}) do
      if step.kind == "talk" and step.says and st.counts[i] < stepCount(step)
          and not st.seen[i .. ":" .. villagerId] then says = says or step.says[villagerId] end
    end
  end
  quests.event("talk", villagerId)
  if says then return says end
  -- 1. something she can hand over now (every other step has to be done first:
  --    cook the soup, then bring it). Any task will do, not just the first, so
  --    one she hasn't finished never blocks another.
  local reminder
  for _, q in ipairs(list) do
    local st = quests.status[q.id]
    if st and st.state == "active" then
      for i, step in ipairs(q.steps) do
        if step.kind == "give" and step.to == villagerId and st.counts[i] < stepCount(step) then
          local need = stepCount(step) - st.counts[i]
          if othersDone(q, st, i) and quests.hooks.have(step.what) >= need then
            quests.hooks.take(step.what, need)
            st.counts[i] = stepCount(step)
            if isDone(q, st) then finish(q) end
            return step.thanks or "For me? Oh, thank you!"
          end
          reminder = reminder or (not othersDone(q, st, i) and step.early) or step.remind or (step.text .. ", when you can.")
        end
      end
    end
  end
  -- 2. something new they've been waiting to ask
  for _, q in ipairs(list) do
    local st = quests.status[q.id]
    if st and st.state == "waiting" and q.from == villagerId then
      activate(q)
      return q.greet or "Oh, {name}! I was hoping to see you."
    end
  end
  -- 3. or what they're still waiting for
  return reminder
end

-- Each morning: letters for "door" tasks arrive, and tasks that wait for a
-- certain day are let in.
function quests.morning(today)
  quests.today = today
  unlock(today)
  for _, q in ipairs(list) do
    local st = quests.status[q.id]
    -- ("found" too: a task that used to come by letter, in an older save)
    if st and st.state == "waiting" and (q.from == "door" or q.from == "found") then activate(q) end
  end
end

-- Thea walks into a place (place ID): its own tasks (from = "arrive") begin.
function quests.arrive(place)
  for _, q in ipairs(list) do
    local st = quests.status[q.id]
    if st and st.state == "waiting" and q.from == "arrive" and q.at == place then activate(q) end
  end
end

-- The next page to show, or nil (main.lua shows it, then calls this again).
-- skipStory = testing mode: pages of the first spring's story wait in the inbox
-- ready(page) = optional: false while a page has to wait (for Thea to come indoors...)
function quests.nextPage(skipStory, ready)
  for i, page in ipairs(quests.inbox) do
    if not (skipStory and page.story) and (not ready or ready(page)) then return table.remove(quests.inbox, i) end
  end
end

-- How far along a task's step of this kind is: how many are done, and out of
-- how many. nil if the task isn't going on.
function quests.progress(id, kind)
  local q, st = quests.byId[id], quests.status[id]
  if not (q and st and st.state == "active") then return nil end
  for i, step in ipairs(q.steps) do
    if step.kind == kind then return st.counts[i], stepCount(step) end
  end
end

-- Has this one been counted already, for a step where each counts once?
function quests.counted(id, kind, what)
  local q, st = quests.byId[id], quests.status[id]
  for i, step in ipairs(q and st and q.steps or {}) do
    if step.kind == kind then return st.seen[i .. ":" .. what] == true end
  end
  return false
end

-- Show a going task's first page again (the game was closed before it was
-- read). As a page, not a scene: Thea wakes up in bed.
function quests.remind(id)
  local q, st = quests.byId[id], quests.status[id]
  if q and st and st.state == "active" then show(q, q.title, q.sender, q.intro) end
end

-- ------------------------------------------------------------ for the journal
-- {name}, {pet} and so on filled in (main.lua heroText), if the game is there to do it
local function words(text)
  return quests.hooks.words and quests.hooks.words(text) or text
end

-- What's on the To do page: a list of { title, lines = { { text, done } } }
-- for active tasks, then hints for waiting ones, then the titles done.
function quests.journal()
  local active, waiting, done = {}, {}, {}
  for _, q in ipairs(list) do
    local st = quests.status[q.id]
    if st and st.state == "active" then
      local lines = {}
      for i, step in ipairs(q.steps) do
        local n, max = st.counts[i], stepCount(step)
        local text = words(step.text)
        if st.skipped and st.skipped[i] then text = text .. " (skipped: testing mode)"
        elseif max > 1 and n < max then text = text .. " (" .. n .. "/" .. max .. ")" end
        table.insert(lines, { text = text, done = n >= max })
      end
      table.insert(active, { title = words(q.title), lines = lines })
    elseif st and st.state == "waiting" then
      if q.from == "arrive" then            -- (a surprise: she hasn't been there yet)
      elseif q.from == "door" then table.insert(waiting, "Something may come in the post tomorrow.")
      else
        local villagers = require("data.villagers").people
        local who = villagers[q.from] and villagers[q.from].name or "Someone"
        table.insert(waiting, who .. " wanted a word with you, in the Wick.")
      end
    elseif st and st.state == "done" then
      table.insert(done, words(q.title))
    end
  end
  return active, waiting, done, #list
end

-- ------------------------------------------------------------ saving
-- { [task ID] = { s = "active", c = { counts }, seen = { ... } } }
function quests.saveData()
  local out = {}
  for id, st in pairs(unknown) do out[id] = st end
  for id, st in pairs(quests.status) do
    out[id] = { s = st.state, c = st.counts, seen = st.seen, day = st.day }
  end
  return out
end

-- data = what saveData gave, or nil (a new farm, or an older save)
function quests.loadData(data, today)
  quests.status, quests.inbox, unknown = {}, {}, {}
  lastSeasonDay = nil
  quests.today = today or 1
  for id, saved in pairs(data or {}) do
    local q = quests.byId[id]
    if not q then
      unknown[id] = saved
    else
      local counts = {}
      for i, step in ipairs(q.steps) do
        counts[i] = math.min(stepCount(step), (saved.c and saved.c[i]) or 0)
      end
      quests.status[id] = { state = saved.s or "waiting", counts = counts, seen = saved.seen or {}, day = saved.day }
      if saved.day then lastSeasonDay = math.max(lastSeasonDay or saved.day, saved.day) end
    end
  end
  -- quietly catch up: new steps that are already done, or skipped in testing mode
  for _, q in ipairs(list) do
    local st = quests.status[q.id]
    if st and st.state == "active" then catchUp(q, st) end
  end
  if data == nil then quests.start(quests.today) else unlock(quests.today) end
  -- an active task finished by catching up (say, testing mode skipped its only step)
  for _, q in ipairs(list) do
    local st = quests.status[q.id]
    if st and st.state == "active" and isDone(q, st) then finish(q) end
  end
end

function quests.reset() quests.loadData(nil, 1) end

return quests
