-- src/seedlings.lua: trays on the potting bench, and the seedlings people
-- bought from Thea (the numbers and the words are in data/seedlings.lua).
--
-- A seedling is a bag item named after its crop: "base.tomato_seedling".
-- It sells like honey does: it's one of data/market.lua's "goods".
--
-- seedlings.bought is the memory, by villager ID:
--   { crop = "base.tomato", day = the day they got it, told = how many of the
--     three stages Thea has heard about (3 = finished: they may buy again) }

local data = require("data.seedlings")
local crops = require("data.crops")
local people = require("data.villagers").people
local testing = require("data.testing")
local bag = require("src.bag")
local fresh = require("src.freshness")
local day = require("src.day")

local seedlings = {
  trays = {},     -- by place on the bench (1 to benchHolds): { crop = id, ready = day number }
  gifts = {},     -- separate from bought so a new sale cannot replace an earlier gift
  letters = {},   -- pages just collected, shown in order
  bought = {},    -- by villager ID (see above)
}

function seedlings.item(cropId) return cropId .. "_seedling" end
-- "base.tomato_seedling" -> "base.tomato"; nil for anything else
function seedlings.cropOf(itemId)
  local crop = itemId:match("^(.*)_seedling$")
  return crop and data.kinds[crop] and crop or nil
end
local function word(cropId) return crops[cropId].name:lower() end

-- The crops that can be started in a tray, in the order of data/crops.lua
seedlings.kinds = {}
for id in pairs(data.kinds) do table.insert(seedlings.kinds, id) end
table.sort(seedlings.kinds, function(a, b) return crops[a].row < crops[b].row end)

-- ------------------------------------------------------------- the bench
function seedlings.freePlace()
  for i = 1, data.benchHolds do if not seedlings.trays[i] then return i end end
end

-- Sow a tray from the bag. Returns the nights it takes, or false and why
-- ("full" bench, or not enough "seeds").
function seedlings.sow(cropId)
  local place = seedlings.freePlace()
  if not place then return false, "full" end
  if not bag.take(cropId .. "_seeds", data.trayHolds) then return false, "seeds" end
  local nights = testing.on and testing.seedlings and testing.seedlings.nights or data.nights
  seedlings.trays[place] = { crop = cropId, ready = day.number + nights }
  return nights
end

-- How many seedlings are ready to lift out, and which crops ("tomato and squash")
function seedlings.ready()
  local n, names = 0, {}
  for i = 1, data.benchHolds do
    local t = seedlings.trays[i]
    if t and t.ready <= day.number then
      n = n + data.trayHolds
      if names[1] ~= word(t.crop) then table.insert(names, word(t.crop)) end
    end
  end
  return n, table.concat(names, " and ")
end

-- Take every ready seedling off the bench, into the bag. Returns the same as ready()
function seedlings.collect()
  local n, names = seedlings.ready()
  for i = 1, data.benchHolds do
    local t = seedlings.trays[i]
    if t and t.ready <= day.number then
      bag.add(seedlings.item(t.crop), data.trayHolds)
      seedlings.trays[i] = nil
    end
  end
  return n, names
end

-- ------------------------------------------------------------ selling
-- Would anyone buy this today? Seedlings only sell in their planting
-- seasons; everything else always does.
function seedlings.wanted(itemId, dayNumber)
  local crop = seedlings.cropOf(itemId)
  if not crop then return true end
  return data.kinds[crop].seasons[day.seasonOf(dayNumber or day.number).key] == true
end

-- Someone took a seedling home: remember it, unless they're still growing one
function seedlings.remember(villagerId, cropId)
  local b = seedlings.bought[villagerId]
  if b and b.told < #data.tellAfter then return false end
  seedlings.bought[villagerId] = { crop = cropId, day = day.number, told = 0 }
  return true
end

-- The stand sold these overnight ({ item ID = how many }). A villager or two
-- with a name were among the buyers. Returns { { id = villager, crop = id }, ... }
function seedlings.soldAtStand(sold)
  local pots = {}
  -- one of each kind in turn, so people go home with different things
  local round, more = 1, true
  while more do
    more = false
    for _, crop in ipairs(seedlings.kinds) do
      if (sold[seedlings.item(crop)] or 0) >= round then table.insert(pots, crop); more = true end
    end
    round = round + 1
  end
  -- whoever has waited longest since their last one goes first
  local buyers = {}
  for id, def in pairs(people) do if not def.townsfolk then table.insert(buyers, id) end end
  local function last(id) return seedlings.bought[id] and seedlings.bought[id].day or 0 end
  table.sort(buyers, function(a, b)
    if last(a) ~= last(b) then return last(a) < last(b) end
    return a < b
  end)
  local out = {}
  for _, id in ipairs(buyers) do
    local crop = pots[#out + 1]
    if not crop or #out >= data.buyersPerNight then break end
    if seedlings.remember(id, crop) then table.insert(out, { id = id, crop = crop }) end
  end
  return out
end

-- A market customer bought one: they're drawn as one of the townspeople
-- (their "painted" name), so that's who remembers it
function seedlings.soldAtMarket(itemId, painted)
  local crop = seedlings.cropOf(itemId)
  if not crop then return end
  for id, def in pairs(people) do
    if def.painted == painted then return seedlings.remember(id, crop) end
  end
end

-- ------------------------------------------------------------ asking
-- The newest stage someone could tell Thea about (1 to 3), or nil if
-- there's nothing new
local function stageDue(b)
  local after = testing.on and testing.seedlings and testing.seedlings.tellAfter or data.tellAfter
  local due
  for i, days in ipairs(after) do
    if i > b.told and day.number - b.day >= days then due = i end
  end
  return due, after
end

-- The crop (in words) Thea could ask this villager about today, or nil
function seedlings.askAbout(villagerId)
  local b = seedlings.bought[villagerId]
  if b and stageDue(b) then return word(b.crop) end
end

-- What they're growing from Thea just now (in words), or nil (the journal)
function seedlings.growing(villagerId)
  local b = seedlings.bought[villagerId]
  if b and b.told < #data.tellAfter then return word(b.crop) end
end

-- Ask how it's doing. Returns their words, or nil if there's nothing new.
function seedlings.ask(villagerId)
  local b = seedlings.bought[villagerId]
  local stage, after = nil, nil
  if b then stage, after = stageDue(b) end
  if not stage then return nil end
  local pick = b.day + #villagerId       -- (the same answer however often the game is loaded)
  local key = ({ "settled", "growing", "harvest" })[stage]
  if stage == 2 and pick % 2 == 0 then key = "trouble" end
  b.told = stage
  -- winter came before it was ready to pick: that's the end of it
  if day.seasonOf(day.number).frozen and stage < 3 or day.seasonOf(b.day + after[3]).frozen and stage == 3 then
    key, b.told = "frost", #data.tellAfter
  end
  local own = data.people[villagerId]
  if key == "harvest" and own and own.gift then
    table.insert(seedlings.gifts, { id=villagerId, crop=b.crop, arrival=day.number + data.giftDelay })
  end
  local line = own and own[key] or data.lines[key][pick % #data.lines[key] + 1]
  return (line:gsub("{crop}", word(b.crop)))
end

-- Mail arrives on a fixed morning, even if the player checks the box much later.
function seedlings.hasMail()
  for _, gift in ipairs(seedlings.gifts) do
    if not gift.opened and gift.arrival <= day.number then return true end
  end
  return false
end

function seedlings.collectMail()
  for _, gift in ipairs(seedlings.gifts) do
    if not gift.opened and gift.arrival <= day.number then
      local id = gift.crop
      local text = data.people[gift.id].gift:gsub("{crop}", word(id))
      gift.opened = true
      if fresh.label(id, gift.arrival, day.number) == "spoiled" then
        gift.spoiled = true
        bag.add("base.compost", 1)
        text = text .. "\n\n" .. data.giftSpoiled
      else
        fresh.sync(id, bag.count(id), day.number)
        fresh.putBack(id, gift.arrival, 1)
        bag.add(id, 1)
        text = text .. "\n\n" .. crops[id].name .. " x1"
      end
      table.insert(seedlings.letters, { title=data.giftTitle, sender=people[gift.id].name, text=text })
    end
  end
end

-- This is the player's answer, not another friendship-bearing harvest update.
function seedlings.reply(id)
  for i, gift in ipairs(seedlings.gifts) do
    if gift.id == id and gift.opened then
      table.remove(seedlings.gifts, i)
      return gift.spoiled and data.giftReplyLate or data.people[id].reply
    end
  end
end

-- ------------------------------------------------------------- saving
function seedlings.reset()
  seedlings.trays, seedlings.bought, seedlings.gifts, seedlings.letters = {}, {}, {}, {}
end

function seedlings.saveData() return { trays = seedlings.trays, bought = seedlings.bought, gifts = seedlings.gifts } end

-- saved = nil for saves made before seedlings: an empty bench
function seedlings.loadData(saved)
  seedlings.reset()
  for _, gift in ipairs(saved and saved.gifts or {}) do
    if data.people[gift.id] and data.kinds[gift.crop] then table.insert(seedlings.gifts, gift) end
  end
  for i, t in pairs(saved and saved.trays or {}) do
    if data.kinds[t.crop] then seedlings.trays[i] = { crop = t.crop, ready = t.ready } end
  end
  for id, b in pairs(saved and saved.bought or {}) do
    if people[id] and crops[b.crop] then seedlings.bought[id] = { crop = b.crop, day = b.day, told = b.told or 0 } end
  end
end

return seedlings
