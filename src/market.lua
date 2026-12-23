-- src/market.lua: money, the farm stand and seed orders by mail.
--
-- The farm stand (by the house) is an honour-box stand: Thea puts produce
-- out, and overnight passers-by buy it and leave money in the box. For now
-- everything on the stand sells each night.
-- The mailbox takes seed orders from a catalogue; the packets arrive the
-- next morning, and Thea collects them from the mailbox.
-- Prices live in data/market.lua. Seeds are bag items named after their
-- crop: "base.tomato" seeds are "base.tomato_seeds" (market.seedItem).

local prices = require("data.market")
local bag = require("src.bag")
local seedlings = require("src.seedlings")      -- who bought one, and when people want them
local stats = require("src.stats")      -- the shops' prices (Haggler)
local freshness = require("src.freshness")

local market = {
  money = 0,
  stand = {},        -- crop id -> how many are out on the stand
  standBatches = {}, -- crop id -> list of { day, n, cold }, oldest first
  ordered = {},      -- crop id -> packets ordered today (they come tomorrow)
  mail = {},         -- crop id -> packets waiting in the mailbox
}

local function copyBatches(src)
  local out = {}
  for id, list in pairs(src or {}) do
    if #list > 0 then
      local copy = {}
      for _, b in ipairs(list) do copy[#copy + 1] = { day = b.day, n = b.n, cold = b.cold } end
      out[id] = copy
    end
  end
  return out
end

function market.seedItem(cropId) return cropId .. "_seeds" end
function market.seeds(cropId) return bag.count(market.seedItem(cropId)) end
function market.price(cropId) return prices.crops[cropId] end
-- Money as text: "$12" or "$12.75" (prices can be quarters)
market.dollars = prices.dollars
-- How it's sold, as text after the price: "each", "a bunch", "a quart (2 picked)"
market.unitText = prices.unitText

-- A new farm: starting money and a few carrot seeds
-- Testing mode (data/testing.lua): keep plenty of money to try things with
local function topUp()
  local testing = require("data.testing")
  if testing.on then market.money = math.max(market.money, testing.money) end
end

market.sold = 0     -- bunches sold at the stand, all time (the market task waits for 30)

function market.reset()
  market.money, market.stand, market.standBatches, market.ordered, market.mail = prices.startMoney, {}, {}, {}, {}
  market.sold = 0
  for id, n in pairs(prices.startSeeds) do bag.add(market.seedItem(id), n) end
  topUp()
end

-- Put n of a crop out on the stand (the caller takes them from the bag,
-- and passes their picking-day batches from freshness.take).
function market.putOut(cropId, n, parts)
  if n <= 0 then return end
  market.stand[cropId] = (market.stand[cropId] or 0) + n
  if parts and #parts > 0 then
    local list = market.standBatches[cropId] or {}
    market.standBatches[cropId] = list
    for _, b in ipairs(parts) do freshness.insert(list, b.day, b.n, b.cold) end
  end
end

-- Take back up to n (default: one bunch, or one pot for seedlings) from
-- the stand. Returns how many came back, and their picking-day batches.
function market.takeBack(cropId, n)
  local have = market.stand[cropId] or 0
  if have <= 0 then return 0, {} end
  local want = n or market.price(cropId).per
  if want <= 0 then return 0, {} end
  local take = math.min(have, want)
  local left = have - take
  market.stand[cropId] = left > 0 and left or nil
  local parts, list = {}, market.standBatches[cropId]
  if list then
    parts = freshness.split(list, take)
    if #list == 0 then market.standBatches[cropId] = nil end
  end
  return take, parts
end

-- Produce sells bunched (data/market.lua): n picked crops make this many
-- bunches, pints or quarts, with some left over
function market.bunches(cropId, n)
  local per = market.price(cropId).per
  return math.floor(n / per), n % per
end

-- How many bunches are on the stand, and what they'll fetch tonight
function market.standTotal()
  local count, value = 0, 0
  for id, n in pairs(market.stand) do
    local b = seedlings.wanted(id) and market.bunches(id, n) or 0
    count = count + b
    value = value + b * market.price(id).sell
  end
  return count, value
end

-- Order one packet, if there's money for it. Returns true if it worked.
function market.order(cropId)
  local p = market.price(cropId)
  if market.money < p.packet then return false end
  market.money = market.money - p.packet
  market.ordered[cropId] = (market.ordered[cropId] or 0) + 1
  return true
end

-- Buy a packet at the general store: into the bag right away. Returns true if it worked.
function market.buy(cropId)
  local p = market.price(cropId)
  local cost = stats.shopPrice(p.packet)
  if market.money < cost then return false end
  market.money = market.money - cost
  bag.add(market.seedItem(cropId), p.seeds)
  return true
end

-- Buy one row from the hardware store's shelf (data/hardware.lua stock):
-- a material, or something ready-made instead of crafting it.
-- Returns true, or false and why ("money", or "have" for a one-off she owns).
function market.buyStock(row)
  local r = row.recipe
  if r and r.once and bag.built[r.id] then return false, "have" end
  local cost = stats.shopPrice(row.price)
  if market.money < cost then return false, "money" end
  market.money = market.money - cost
  if row.item then
    bag.add(row.item, 1)
  else
    if r.makes then bag.add(r.makes[1], r.makes[2]) end
    if r.once then bag.built[r.id] = true end
  end
  return true
end

function market.orderedCount(cropId) return market.ordered[cropId] or 0 end

-- Each morning: the stand's takings go in the money box, and yesterday's
-- orders arrive in the mailbox. Odd ones that don't make a full bunch stay
-- on the stand for next time, and so do seedlings out of season. Returns the
-- money earned overnight, and which villagers took a seedling home.
function market.overnight()
  local count, earned = market.standTotal()
  market.money = market.money + earned
  market.sold = market.sold + count
  local left, leftBatches, pots = {}, {}, {}
  for id, n in pairs(market.stand) do
    local _, rest = market.bunches(id, n)
    if not seedlings.wanted(id) then rest = n
    elseif seedlings.cropOf(id) then pots[id] = n end
    if rest > 0 then
      left[id] = rest
      local list = market.standBatches[id]
      if list and #list > 0 then
        local soldN = n - rest
        if soldN > 0 then freshness.split(list, soldN) end
        if #list > 0 then leftBatches[id] = list end
      end
    end
  end
  market.stand = left
  market.standBatches = leftBatches
  for id, n in pairs(market.ordered) do market.mail[id] = (market.mail[id] or 0) + n end
  market.ordered = {}
  topUp()
  return earned, seedlings.soldAtStand(pots)
end

function market.hasMail() return next(market.mail) ~= nil or seedlings.hasMail() end

-- Open the mailbox: the seed packets go into the bag. Returns how many packets.
function market.collectMail()
  seedlings.collectMail()
  local packets = 0
  for id, n in pairs(market.mail) do
    bag.add(market.seedItem(id), n * market.price(id).seeds)
    packets = packets + n
  end
  market.mail = {}
  return packets
end

function market.saveData()
  return { money = market.money, stand = market.stand, standBatches = copyBatches(market.standBatches),
           ordered = market.ordered, mail = market.mail, sold = market.sold }
end

-- data is nil for saves made before selling and buying (version 3 and older):
-- they get the starting money and seeds, like a new farm
function market.loadData(data)
  if not data then market.reset(); return end
  market.money = data.money or 0
  market.stand, market.ordered, market.mail = data.stand or {}, data.ordered or {}, data.mail or {}
  market.standBatches = copyBatches(data.standBatches)
  market.sold = data.sold or 0    -- (older saves: counting starts now)
  topUp()
end

return market
