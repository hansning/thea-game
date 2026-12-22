-- src/deterrents.lua: scarecrows, wind chimes and other deterrents standing
-- on the farm, and how well each one still works (see data/deterrents.lua).
--
-- Each placed deterrent is { id, col, row, placedDay }. placedDay is the day
-- it was set down; the longer it stays in one spot, the less animals care
-- about it. Moving it sets placedDay again.
--
-- On top of that, each pest animal remembers how many nights it has met each
-- KIND of deterrent ("used"). Once it has met a kind often enough it stops
-- caring about that kind, wherever it stands, until it has had some nights
-- away from it. This is why swapping kinds now and then helps.
--
-- Everything here works for any animal with a "pest" entry in
-- data/animals.lua, so rabbits or deer can use it later. Only the raccoon
-- raids crops for now.

local defs = require("data.deterrents")
local animals = require("data.animals")
local weather = require("src.weather")
local stats = require("src.stats")

local deterrents = {
  list = {},   -- every deterrent standing on the farm (saved)
  used = {},   -- used[animal ID][kind] = how used to that kind it is (saved)
}

function deterrents.reset()
  deterrents.list = {}
  deterrents.used = {}
end

function deterrents.place(id, col, row, dayNumber)
  local d = { id = id, col = col, row = row, placedDay = dayNumber }
  table.insert(deterrents.list, d)
  return d
end

-- The deterrent standing on this tile, if any
function deterrents.at(col, row)
  for _, d in ipairs(deterrents.list) do
    if d.col == col and d.row == row then return d end
  end
end

function deterrents.remove(d)
  for i, other in ipairs(deterrents.list) do
    if other == d then table.remove(deterrents.list, i) return end
  end
end

-- How much this one still works in its spot: 1 = always, 0 = not at all.
-- Full strength for freshNights, then it fades a step each night.
-- Wind chimes are as good as new on windy days.
function deterrents.freshness(d, dayNumber)
  local def = defs[d.id]
  if def.windyFresh and weather.today and weather.today.wind then return 1 end
  local nights = dayNumber - d.placedDay
  if nights < def.freshNights then return 1 end
  return math.max(0, 1 - (nights - def.freshNights + 1) / (def.fadeNights + 1))
end

-- How wary this animal still is of a kind of deterrent: 1 = fully, 0 = not
-- at all. It stays fully wary for the first half of its "learn" nights, then
-- cares less and less. A kind it doesn't fear at all is always 0.
function deterrents.wariness(animalId, kind)
  local pest = animals[animalId] and animals[animalId].pest
  local learn = pest and pest.learn[kind]
  if not learn then return 0 end
  local used = (deterrents.used[animalId] or {})[kind] or 0
  return math.max(0, math.min(1, (learn - used) / (learn / 2)))
end

-- How well it works on this animal tonight (0 to 1): fresh in its spot,
-- and the animal not yet used to its kind. animalId defaults to the raccoon.
function deterrents.strength(d, dayNumber, animalId)
  return deterrents.freshness(d, dayNumber) * deterrents.wariness(animalId or "base.raccoon", defs[d.id].kind)
end

-- Does it scare the animal tonight? The "dice roll" comes from the day and
-- the spot, not from random numbers, so two handhelds would agree.
function deterrents.worksTonight(d, dayNumber, animalId)
  local s = deterrents.strength(d, dayNumber, animalId)
  local roll = ((dayNumber * 53 + d.col * 7 + d.row * 13) % 100) / 100
  return roll < s
end

-- Is a tile inside this deterrent's square?
local function covers(d, col, row)
  local r = defs[d.id].radius
  return math.abs(col - d.col) <= r and math.abs(row - d.row) <= r
end

-- Who guards this tile tonight against this animal?
-- Returns the deterrent that scares it off (or nil), and one that stands
-- nearby but no longer works on it (or nil), for the morning message.
function deterrents.guard(col, row, dayNumber, animalId)
  local stale
  for _, d in ipairs(deterrents.list) do
    if covers(d, col, row) then
      if deterrents.worksTonight(d, dayNumber, animalId) then return d, nil end
      stale = d
    end
  end
  return nil, stale
end

-- The end of a night: the animal met one kind of deterrent (metKind, or nil
-- if none), so it gets a bit more used to that kind and forgets a little
-- about every other kind (data/animals.lua pest.forget per night).
function deterrents.endNight(animalId, metKind)
  local pest = animals[animalId] and animals[animalId].pest
  if not pest then return end
  local used = deterrents.used[animalId] or {}
  deterrents.used[animalId] = used
  -- (Thea's Scarecrow Whisperer skill makes it learn half as fast)
  local step = stats.has("base.scarecrow_whisperer") and 0.5 or 1
  for kind in pairs(pest.learn) do
    if kind == metKind then
      used[kind] = math.min(pest.learn[kind], (used[kind] or 0) + step)
    else
      used[kind] = math.max(0, (used[kind] or 0) - pest.forget)
      if used[kind] == 0 then used[kind] = nil end   -- keeps the save small
    end
  end
end

function deterrents.saveData()
  return deterrents.list
end

-- Older saves have no deterrents: start with none
function deterrents.loadData(list)
  deterrents.list = {}
  for _, d in ipairs(list or {}) do
    if defs[d.id] then
      table.insert(deterrents.list, { id = d.id, col = d.col, row = d.row, placedDay = d.placedDay or 1 })
    end
  end
end

-- What each animal is used to, saved by animal ID and kind name
function deterrents.saveUsed()
  return deterrents.used
end

-- Older saves don't have it: no animal is used to anything yet
function deterrents.loadUsed(used)
  deterrents.used = {}
  for animalId, kinds in pairs(used or {}) do
    if type(kinds) == "table" then
      deterrents.used[animalId] = {}
      for kind, n in pairs(kinds) do
        if type(n) == "number" then deterrents.used[animalId][kind] = n end
      end
    end
  end
end

return deterrents
