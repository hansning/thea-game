-- src/deterrents.lua: scarecrows (and later other deterrents) standing on
-- the farm, and how well each one still works (see data/deterrents.lua).
--
-- Each placed deterrent is { id, col, row, placedDay }. placedDay is the day
-- it was set down; the longer it stays in one spot, the less the raccoon
-- cares about it. Moving it sets placedDay again.

local defs = require("data.deterrents")

local deterrents = {
  list = {},   -- every deterrent standing on the farm (saved)
}

function deterrents.reset()
  deterrents.list = {}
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

-- How well it works on this night: 1 = always, 0 = the raccoon ignores it.
-- Full strength for freshNights, then it fades a step each night.
function deterrents.strength(d, dayNumber)
  local def = defs[d.id]
  local nights = dayNumber - d.placedDay
  if nights < def.freshNights then return 1 end
  return math.max(0, 1 - (nights - def.freshNights + 1) / (def.fadeNights + 1))
end

-- Does it scare the raccoon tonight? The "dice roll" comes from the day and
-- the spot, not from random numbers, so two handhelds would agree.
function deterrents.worksTonight(d, dayNumber)
  local s = deterrents.strength(d, dayNumber)
  local roll = ((dayNumber * 53 + d.col * 7 + d.row * 13) % 100) / 100
  return roll < s
end

-- Is a tile inside this deterrent's square?
local function covers(d, col, row)
  local r = defs[d.id].radius
  return math.abs(col - d.col) <= r and math.abs(row - d.row) <= r
end

-- Who guards this tile tonight?
-- Returns the deterrent that scares the raccoon off (or nil), and one that
-- stands nearby but no longer works (or nil), for the morning message.
function deterrents.guard(col, row, dayNumber)
  local stale
  for _, d in ipairs(deterrents.list) do
    if covers(d, col, row) then
      if deterrents.worksTonight(d, dayNumber) then return d, nil end
      stale = d
    end
  end
  return nil, stale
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

return deterrents
