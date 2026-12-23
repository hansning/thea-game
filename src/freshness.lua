-- src/freshness.lua: how fresh Thea's picked produce is.
--
-- Every picked crop remembers the day it was picked. The bag itself only
-- counts how many of each crop there are (src/bag.lua; carrots are counted
-- on their own in farm.carrots), so this file keeps a small notebook beside
-- it: for each crop, batches of { day picked, how many }, oldest first.
-- When the bag has fewer than the notebook (eaten, cooked, put on the farm
-- stand...), the oldest are crossed off first: people use up the old ones.
-- When it has more (just picked), the extra are written down as picked today.
--
-- How long each crop keeps is data/crops.lua "keeps" (game days, kept cold).
-- Out in the bag or the wheelbarrow it keeps half as long, at least a day,
-- unless the crop is cured (onions, squash). Past that it's spoiled: it can't
-- be sold and goes on the compost (base.compost).
-- Labels:  just picked (picked today or yesterday)
--          fresh       (up to half its keeping time)
--          tired       (up to its keeping time: sells, but people notice)
--          spoiled     (past it)

local crops = require("data.crops")
local items = require("data.items")

-- Crops, and foraged things that spoil (data/items.lua "keeps": pawpaws,
-- berries, sap). freshness.kinds lists every ID that's tracked.
local function def(id) return crops[id] or (items[id] and items[id].keeps and items[id]) end

local freshness = {
  batches = {},   -- crop id -> list of { day = n, n = how many }, oldest first
  kinds = {},     -- every ID tracked: the crops and the foraged things that spoil
}
for id in pairs(crops) do freshness.kinds[#freshness.kinds + 1] = id end
for id, item in pairs(items) do
  if item.keeps and not crops[id] then freshness.kinds[#freshness.kinds + 1] = id end
end
table.sort(freshness.kinds)

-- How many days a crop keeps out of the cold (the bag, the wheelbarrow, the stall)
function freshness.keepsOut(cropId)
  local c = def(cropId)
  if c.cured then return c.keeps end
  return math.max(1, c.keeps / 2)
end

-- The label for something picked on day `picked`, seen on day `today`
-- Count only completed nights. A cold night uses 1/keeps of the batch,
-- a warm one uses 1/keepsOut. Express both in equivalent warm days.
function freshness.label(cropId, picked, today, cold)
  local keeps = freshness.keepsOut(cropId)
  local nights = today - picked
  local age = nights - (cold or 0) * (1 - keeps / def(cropId).keeps)
  if age > keeps then return "spoiled" end
  if nights <= 1 then return "just picked" end   -- picked today or yesterday: pick Foursday, sell Fivesday
  if age <= keeps / 2 then return "fresh" end
  return "tired"
end

-- A mixed market bunch is only as good as its least fresh member.
local rank = { ["just picked"]=1, fresh=2, tired=3, spoiled=4 }
function freshness.unitLabel(unit, today)
  if not unit.parts then return freshness.label(unit.crop, unit.day, today) end
  local worst = "just picked"
  for _, b in ipairs(unit.parts) do
    local label = freshness.label(unit.crop, b.day, today, b.cold)
    if rank[label] > rank[worst] then worst = label end
  end
  return worst
end

local function total(list)
  local n = 0
  for _, b in ipairs(list) do n = n + b.n end
  return n
end

-- Bring the notebook in line with how many there really are (`count`):
-- cross off the oldest, or write the extra down as picked `today`
function freshness.sync(cropId, count, today)
  local list = freshness.batches[cropId] or {}
  freshness.batches[cropId] = list
  local have = total(list)
  if count > have then
    local last = list[#list]
    if last and last.day == today then last.n = last.n + (count - have)
    else table.insert(list, { day = today, n = count - have }) end
  end
  local extra = have - count
  while extra > 0 and #list > 0 do
    local take = math.min(extra, list[1].n)
    list[1].n = list[1].n - take
    extra = extra - take
    if list[1].n <= 0 then table.remove(list, 1) end
  end
end

-- Batches stay in picking order. Keep separate histories even on the same date.
function freshness.insert(list, picked, n, cold)
  local at = #list + 1
  for i, b in ipairs(list) do
    if b.day == picked and b.cold == cold then b.n = b.n + n; return end
    if b.day > picked then at = i; break end
  end
  table.insert(list, at, { day = picked, n = n, cold = cold })
end

-- Take n of a crop out of the notebook, oldest first, and say which days
-- they were picked: a list of { day, n }. (The caller takes them out of the bag.)
function freshness.split(list, n)
  local out = {}
  while n > 0 and #list > 0 do
    local k = math.min(n, list[1].n)
    table.insert(out, { day = list[1].day, n = k, cold = list[1].cold })
    list[1].n = list[1].n - k
    n = n - k
    if list[1].n <= 0 then table.remove(list, 1) end
  end
  return out
end

function freshness.take(cropId, n)
  return freshness.split(freshness.batches[cropId] or {}, n)
end

function freshness.putBack(cropId, picked, n, cold)
  local list = freshness.batches[cropId] or {}
  freshness.batches[cropId] = list
  freshness.insert(list, picked, n, cold)
end

-- The freshest label among what's in the bag (for menus): "just picked"...
function freshness.best(cropId, today)
  local list = freshness.batches[cropId]
  if not list or #list == 0 then return nil end
  local best = "spoiled"
  for _, b in ipairs(list) do
    local label = freshness.label(cropId, b.day, today, b.cold)
    if label == "just picked" then return label end
    if label == "fresh" or best == "spoiled" then best = label end
  end
  return best
end

-- Each morning: whatever has gone past its keeping time is spoiled.
-- Returns crop id -> how many spoiled (the caller takes them out of the bag
-- and adds compost).
function freshness.spoil(today, storage)
  local lost = {}
  -- A newer batch may spoil first if an older one spent longer in the cold.
  for id, list in pairs(storage or freshness.batches) do
    for i = #list, 1, -1 do
      local b = list[i]
      if storage then b.cold = (b.cold or 0) + 1 end
      if freshness.label(id, b.day, today, b.cold) == "spoiled" then
        lost[id] = (lost[id] or 0) + b.n
        table.remove(list, i)
      end
    end
  end
  return lost
end

-- Saved by crop ID: { ["base.tomato"] = { { 12, 3 }, { 13, 2 } } } (day, how many)
function freshness.saveData()
  local out = {}
  for id, list in pairs(freshness.batches) do
    if #list > 0 then
      out[id] = {}
      for _, b in ipairs(list) do table.insert(out[id], { b.day, b.n, b.cold }) end
    end
  end
  return out
end

-- data = saveData's table, or nil for older saves (then everything in the
-- bag counts as picked today, when the game first syncs)
function freshness.loadData(data)
  freshness.batches = {}
  for id, list in pairs(data or {}) do
    if def(id) then
      freshness.batches[id] = {}
      for _, b in ipairs(list) do table.insert(freshness.batches[id], { day = b[1], n = b[2], cold = b[3] }) end
    end
  end
end

return freshness
