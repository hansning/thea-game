-- src/farmers_market.lua: the Fivesday farmers market in Bramblewick.
-- The numbers are in data/farmers_market.lua.
--
-- How a market morning goes:
--   1. On the farm, Thea loads produce into her wheelbarrow (at the farm
--      stand). A load is one sale unit: a bunch, a head, a quart... (as many
--      picked crops as data/market.lua "per" says). Without a wheelbarrow
--      she brings an armful straight from her bag when she sets up.
--   2. On Fivesday, from 7 AM, she faces her market table and sets up.
--      Her four crates on the table are filled from the barrow.
--   3. From 8 AM customers come and line up. The first in line asks for
--      a thing or two; Thea hands it over (A) if it's in a crate, and they pay.
--      Crates empty as she sells: she fills them again from the barrow (B).
--   4. Fresh produce and full crates build her reputation; a wilted bunch
--      or a long wait costs a little. Higher reputation brings more people.
--   5. At 1 PM everyone packs up; what's left goes back in her bag.
-- Nobody gets cross: a customer who waits too long just says they'll come
-- back later.
--
-- This file only keeps the rules. main.lua gives it the bag (hooks) and
-- asks what A and B do; src/hud.lua draws the crates; src/world_draw.lua
-- draws the customers.

local data = require("data.farmers_market")
local day = require("src.day")
local crops = require("data.crops")
local prices = require("data.market")
local freshness = require("src.freshness")
local seedlings = require("src.seedlings")
local villagers = require("src.villagers")
local map = require("src.map")

local fm = {
  reputation = data.reputation.start,
  barrow = {},      -- what's in the wheelbarrow: a list of { crop = id, day = picked }, one per sale unit
  stall = nil,      -- while the stall is up: { crates = { { crop = id, units = { sale unit, ... } }, ... }, ... }
  customers = {},   -- people coming to, waiting at or leaving the stall
  lastMarket = 0,   -- the day of the last market Thea packed up (one a day)
  money = 0,        -- (main.lua copies takings into market.money)
}
-- main.lua fills these in:
--   count(id)        how many of a picked crop Thea has
--   take(id, n)      take them out of her bag
--   give(id, n)      put them back
--   pay(dollars)     money into her money box
fm.hooks = {}

local T = map.TILE

-- -------------------------------------------------------------- the calendar
function fm.isMarketDay(dayNumber)
  return day.weekday(dayNumber) == data.marketDay and not data.closedSeasons[day.seasonOf(dayNumber).key]
end

function fm.open(dayNumber, hour)
  return fm.isMarketDay(dayNumber) and hour >= data.opens and hour < data.closes
end

-- ------------------------------------------------------------------- words
local function cropWord(id)
  local young = seedlings.cropOf(id)
  if young then return crops[young].name:lower() .. " seedlings" end
  return data.say[id] or crops[id].name:lower()
end

-- "a bunch of carrots", "2 quarts of tomatoes", "a squash"
function fm.phrase(id, n)
  local unit = prices.crops[id].unit
  if unit == "each" then return (n == 1 and "a " or n .. " ") .. cropWord(id) end
  local units = n == 1 and ("a " .. unit) or (n .. " " .. (data.plural[unit] or unit .. "s"))
  return units .. " of " .. cropWord(id)
end

local function pick(list) return list[math.random(#list)] end
local function capital(s) return s:sub(1, 1):upper() .. s:sub(2) end

-- What one sale unit fetches at the market: the stand price plus a quarter
function fm.price(id)
  return math.floor(prices.crops[id].sell * data.priceUp + 0.5)
end

-- --------------------------------------------------------- the wheelbarrow
-- Room in the barrow (or in her arms, without one)
function fm.capacity(hasBarrow) return hasBarrow and data.barrowHolds or data.armful end

-- How many sale units of a crop are in the barrow
function fm.inBarrow(id)
  local n = 0
  for _, u in ipairs(fm.barrow) do if not id or u.crop == id then n = n + 1 end end
  return n
end

-- Load one sale unit of a crop from the bag. Returns true, or false and why
-- ("full", or "short" when there aren't enough picked to make one).
function fm.load(id, hasBarrow, today)
  if #fm.barrow >= fm.capacity(hasBarrow) then return false, "full" end
  local per = prices.crops[id].per
  if fm.hooks.count(id) < per then return false, "short" end
  if today then freshness.sync(id, fm.hooks.count(id), today) end
  local picked = freshness.take(id, per)
  fm.hooks.take(id, per)
  -- a bunch is as fresh as the oldest thing in it
  local oldest = math.huge
  for _, b in ipairs(picked) do oldest = math.min(oldest, b.day) end
  if oldest == math.huge then oldest = today or 0 end   -- (not in the notebook yet: just picked)
  table.insert(fm.barrow, { crop = id, day = oldest, parts = #picked > 0 and picked or nil })
  return true
end

-- Everything in the barrow goes back in the bag, still with its picking day
function fm.unloadAll()
  for _, u in ipairs(fm.barrow) do
    local per = prices.crops[u.crop].per
    if u.parts then
      for _, b in ipairs(u.parts) do freshness.putBack(u.crop, b.day, b.n, b.cold) end
    else
      freshness.putBack(u.crop, u.day, per)   -- old saves
    end
    fm.hooks.give(u.crop, per)
  end
  fm.barrow = {}
end

-- Without a wheelbarrow: an armful from the bag, a bit of everything,
-- whatever there's most of first
local function armful(today)
  local ids = {}
  for id in pairs(prices.crops) do table.insert(ids, id) end
  table.sort(ids)
  local added = true
  while added and #fm.barrow < data.armful do
    added = false
    table.sort(ids, function(a, b)
      local ca, cb = fm.hooks.count(a), fm.hooks.count(b)
      if ca ~= cb then return ca > cb end
      return a < b
    end)
    for _, id in ipairs(ids) do
      if #fm.barrow < data.armful and fm.load(id, false, today) then added = true; break end
    end
  end
end

-- ----------------------------------------------------------------- the stall
-- Fill the crates from the barrow: an empty crate takes the crop there's
-- most of that isn't on the table yet; then every crate is topped up.
-- Returns how many units went onto the table.
function fm.refill()
  local stall = fm.stall
  if not stall then return 0 end
  local moved = 0
  local shown = {}
  for _, c in ipairs(stall.crates) do if c.crop and #c.units > 0 then shown[c.crop] = true end end
  for _, c in ipairs(stall.crates) do
    if #c.units == 0 then
      c.crop = nil
      local best, bestN
      for id in pairs(prices.crops) do
        local n = fm.inBarrow(id)
        if n > 0 and not shown[id] and (not best or n > bestN or (n == bestN and id < best)) then best, bestN = id, n end
      end
      if best then c.crop = best; shown[best] = true end
    end
    if c.crop then
      -- oldest first (the barrow list is in loading order; pick the oldest day)
      while #c.units < data.crateHolds do
        local at
        for i, u in ipairs(fm.barrow) do
          if u.crop == c.crop and (not at or u.day < fm.barrow[at].day) then at = i end
        end
        if not at then break end
        table.insert(c.units, table.remove(fm.barrow, at))
        moved = moved + 1
      end
    end
  end
  return moved
end

-- How full the table looks: 0 (bare) to 1 (every crate heaped)
function fm.fullness()
  if not fm.stall then return 0 end
  local n = 0
  for _, c in ipairs(fm.stall.crates) do n = n + #c.units end
  return n / (data.crates * data.crateHolds)
end

-- Set up the stall. Returns true, or false and why ("empty").
function fm.setUp(today, hasBarrow)
  if not hasBarrow then armful(today) end
  if #fm.barrow == 0 then return false, "empty" end
  fm.stall = { crates = {}, sold = 0, earned = 0, served = 0, wandered = 0, repBefore = fm.reputation,
               nextAt = nil, checkedHour = nil }
  for i = 1, data.crates do fm.stall.crates[i] = { units = {} } end
  fm.customers = {}
  fm.refill()
  return true
end

-- Pack up: crates back into the barrow, then everything back into the bag.
-- Returns a few words about the morning.
function fm.packUp(today)
  local stall = fm.stall
  if not stall then return nil end
  for _, c in ipairs(stall.crates) do
    for _, u in ipairs(c.units) do table.insert(fm.barrow, u) end
  end
  local left = #fm.barrow
  fm.unloadAll()
  fm.stall, fm.customers, fm.lastMarket = nil, {}, today
  local rep = math.floor(fm.reputation + 0.5) - math.floor(stall.repBefore + 0.5)
  local text = "Market's over! I served " .. stall.served .. " customer" .. (stall.served == 1 and "" or "s")
    .. " and took $" .. stall.earned .. "."
  if rep ~= 0 then text = text .. " Reputation " .. (rep > 0 and "+" or "") .. rep .. "." end
  if left > 0 then text = text .. " " .. left .. " left over went back in my bag." end
  return text
end

local function addRep(n) fm.reputation = math.max(0, math.min(100, fm.reputation + n)) end
fm.addRep = addRep     -- (main.lua: a happy seedling owner tells the neighbours)

-- --------------------------------------------------------------- customers
local function tableXY()
  local first = map.regions.village.first
  return data.stall[1], first - 1 + data.stall[2]       -- the table's tile
end
-- Which picture the market stall on this map tile shows (data/painted.lua
-- stallPoses). In town they're stocked only on market mornings, and Thea's
-- stays bare; the farm further out keeps its tables full until winter.
-- season = 1 spring to 4 winter.
function fm.stallPose(col, row, season)
  local top = map.regions.village.first - 1
  local town = map.regionOfRow(row) == "village"
  local name = town and data.tables[col .. "," .. (row - top)]
    or data.farmTables[math.floor(col / 3) % #data.farmTables + 1]
  if season == 4 then return name .. "_snow" end
  if not town then return name end
  local open = villagers.marketDay and day.hour >= data.setUp and day.hour < data.closes
  local mine = col == data.stall[1] and row == top + data.stall[2]
  return (open and not mine) and name or name .. "_closed"
end

-- where the k-th in line stands (world pixels)
local function queueXY(k)
  local c, r = tableXY()
  local q = data.queue[k]
  return (c + q[1] - 0.5) * T, (r + q[2] - 0.5) * T
end
local function fromXY(spot)
  local first = map.regions.village.first
  return (spot[1] - 0.5) * T, (first - 1 + spot[2] - 0.5) * T
end

-- People still in line (not leaving), in order
local function line()
  local out = {}
  for _, p in ipairs(fm.customers) do if p.state ~= "leaving" then table.insert(out, p) end end
  return out
end

-- The customer at the front, if they've arrived and are waiting
function fm.front()
  local first = line()[1]
  if first and first.state == "waiting" then return first end
end

-- What someone wants: one or two different things, mostly from the table
local function makeOrder(regular, today)
  local onTable, all = {}, {}
  for _, c in ipairs(fm.stall.crates) do if c.crop and #c.units > 0 and seedlings.wanted(c.crop, today) then table.insert(onTable, c.crop) end end
  -- (nobody asks for seedlings they can't see)
  for id in pairs(prices.crops) do if not seedlings.cropOf(id) then table.insert(all, id) end end
  table.sort(all)
  local wants, used = {}, {}
  local n = math.random(data.asks[1], data.asks[2])
  for _ = 1, n do
    local id
    if #onTable > 0 and math.random() < data.askOnDisplay then id = pick(onTable) else id = pick(all) end
    if not used[id] then
      used[id] = true
      table.insert(wants, { crop = id, n = regular and 2 or 1 })
    end
  end
  return wants
end

local function wantsText(wants)
  local parts = {}
  for _, w in ipairs(wants) do table.insert(parts, fm.phrase(w.crop, w.n)) end
  return table.concat(parts, " and ")
end
fm.wantsText = wantsText

-- A new customer heads for the end of the line
local function arrive()
  if #line() >= #data.queue then return end
  local x, y = fromXY(pick(data.comeFrom))
  local regular = fm.reputation >= data.regularFrom and math.random() < (fm.reputation - data.regularFrom) / 100 + 0.15
  table.insert(fm.customers, {
    id = "customer" .. math.random(1000), x = x, y = y, home = { x, y },
    def = { painted = pick(data.looks), sheet = data.sheet,     -- (plain box colours if the painting isn't loaded)
            look = { shirt = pick({ "lake", "leaf", "barn_red", "wheat" }), trousers = "bark", skin = "skin", hair = "bark" } },
    state = "coming", patience = data.patience, regular = regular, talking = 0,
  })
end

-- How many customers to expect over the morning
function fm.expected(rainy)
  local lo, hi = data.perMarket[1], data.perMarket[2]
  local n = lo + (hi - lo) * fm.reputation / 100
  if rainy then n = n * data.rainFewer end
  return n
end

-- Each frame while the stall is up. ctx = { day, hour, rainy, say(text) }.
-- dt is real seconds (walking and waiting), like the villagers.
function fm.update(dt, ctx)
  local stall = fm.stall
  if not stall then return end
  if ctx.day ~= nil and (ctx.hour >= data.closes or not fm.isMarketDay(ctx.day)) then
    ctx.say(fm.packUp(ctx.day))
    return
  end
  if ctx.hour >= data.opens then
    -- someone new, now and then: more often with a full-looking table
    local gap = (data.closes - data.opens) / fm.expected(ctx.rainy)
    gap = gap / (1 + (data.fullHelps - 1) * fm.fullness())
    if not stall.nextAt then stall.nextAt = ctx.hour + gap * 0.3 end
    if ctx.hour >= stall.nextAt then
      arrive()
      stall.nextAt = ctx.hour + gap * (0.6 + 0.8 * math.random())
    end
    -- each market hour the table looks full, people notice
    local h = math.floor(ctx.hour)
    if stall.checkedHour ~= h then
      if stall.checkedHour and fm.fullness() >= 0.75 then addRep(data.reputation.fullHour) end
      stall.checkedHour = h
    end
  end
  -- everyone walks: to their place in line, or away
  local queue = line()
  for k, p in ipairs(queue) do
    local tx, ty = queueXY(k)
    p.talking = math.max(0, p.talking - dt)
    if villagers.walkTo(p, tx, ty, dt) then
      p.facingRight = false
      if k == 1 and p.state ~= "waiting" then
        p.state, p.wants = "waiting", makeOrder(p.regular, ctx.day)
        p.talking = 3
        local says = p.regular and data.lines.regular or data.lines.ask
        -- now and then a bit of small talk first: the stall, or the weather
        local talk = ""
        if math.random() < (data.smallTalk or 0) then
          local topic = math.random() < 0.5 and data.lines.praise
            or (ctx.rainy and data.lines.rainy or data.lines.weather)
          talk = pick(topic) .. " "
        end
        ctx.say(talk .. capital(string.format(pick(says), wantsText(p.wants))))
      end
    elseif p.state == "waiting" then
      p.state = "coming"
    end
    if k == 1 and p.state == "waiting" then
      p.patience = p.patience - dt
      if p.patience <= 0 then
        p.state = "leaving"
        stall.wandered = stall.wandered + 1
        addRep(data.reputation.wandered)
        ctx.say(pick(data.lines.wander))
      end
    end
  end
  for i = #fm.customers, 1, -1 do
    local p = fm.customers[i]
    if p.state == "leaving" and villagers.walkTo(p, p.home[1], p.home[2], dt) then table.remove(fm.customers, i) end
  end
end

-- Serve the first in line: hand over what they asked for, if it's on the
-- table. Returns what they say.
function fm.serve(today)
  local p = fm.front()
  if not p then return nil end
  local paid, got, tired, pots = 0, 0, false, 0
  for _, w in ipairs(p.wants) do
    for _, c in ipairs(fm.stall.crates) do
      while c.crop == w.crop and #c.units > 0 and w.n > 0 do
        local picked = table.remove(c.units, 1)
        local label = freshness.unitLabel(picked, today)
        addRep(({ ["just picked"] = data.reputation.justPicked, fresh = data.reputation.fresh,
                  tired = data.reputation.tired })[label] or 0)
        if label == "tired" then tired = true end
        local price = fm.price(w.crop)
        paid, got, w.n = paid + price, got + 1, w.n - 1
        if seedlings.cropOf(w.crop) then
          pots = pots + 1
          seedlings.soldAtMarket(w.crop, p.def.painted)      -- they'll remember it
        end
      end
    end
  end
  p.state, p.talking = "leaving", 2
  if got == 0 then
    return capital(string.format(pick(data.lines.noneLeft), cropWord(p.wants[1].crop))), 0
  end
  fm.stall.served = fm.stall.served + 1
  fm.stall.sold = fm.stall.sold + got
  fm.stall.earned = fm.stall.earned + paid
  fm.hooks.pay(paid)
  local words = pots == got and pick(data.lines.seedlingThanks) or tired and pick(data.lines.tiredSold) or pick(data.lines.thanks)
  return words .. " (+$" .. paid .. ")", paid
end

-- ------------------------------------------------------------ the morning
-- Spoiled units in the barrow go on the compost. Returns how many.
function fm.spoil(today)
  local lost = 0
  for i = #fm.barrow, 1, -1 do
    local u = fm.barrow[i]
    if freshness.unitLabel(u, today) == "spoiled" then
      table.remove(fm.barrow, i)
      lost = lost + prices.crops[u.crop].per
    end
  end
  return lost
end

-- ------------------------------------------------------------------- saving
-- Saved: reputation, the barrow (by crop ID and day), the last market day.
-- (Anything still in the crates goes back in the barrow first.)
function fm.saveData()
  local barrow = {}
  for _, u in ipairs(fm.barrow) do table.insert(barrow, { u.crop, u.day, u.parts }) end
  for _, c in ipairs(fm.stall and fm.stall.crates or {}) do
    for _, u in ipairs(c.units) do table.insert(barrow, { u.crop, u.day, u.parts }) end
  end
  return { reputation = fm.reputation, barrow = barrow, lastMarket = fm.lastMarket }
end

-- data = saveData's table, or nil for older saves (a new market-goer)
function fm.loadData(saved)
  saved = saved or {}
  fm.reputation = saved.reputation or data.reputation.start
  fm.lastMarket = saved.lastMarket or 0
  fm.barrow, fm.stall, fm.customers = {}, nil, {}
  for _, u in ipairs(saved.barrow or {}) do
    if prices.crops[u[1]] then table.insert(fm.barrow, { crop = u[1], day = u[2], parts = u[3] }) end
  end
end

return fm
