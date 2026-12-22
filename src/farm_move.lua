-- src/farm_move.lua: brings a farm saved before version 7 over to the new
-- layout (Hans, 2026-12-22: the farm laid out like the painting).
--
-- A save remembers each tile by its column and row, but the house, beds and
-- trees now stand somewhere else. So the things Thea worked for are carried
-- to the new beds: crops first, then raked beds, then loosened ground. Her
-- scarecrows, beehive and bee hotel are set down near the crops they stood
-- by. Everything that belongs to the old ground (tall grass, chopped trees,
-- holes and mounds) starts fresh, and taps come back to the bag.
--
-- It only changes the table that was read from the save file, before the
-- rest of the game loads it.

local farm = require("src.farm")
local farming = require("data.farming")
local map = require("src.map")
local clutter = require("src.clutter")
local plantData = require("data.plants")

local farmMove = { VERSION = 7 }

local MIDDLE = { col = 31, row = 29 }        -- the middle of the beds: spare crops go near here
local HOUSE_MOVED = { col = 19, row = 12 }   -- how far the house moved
local WILD = { grass = true, fallow = true, meadow = true }

local function far(a, b) return (a.col - b.col) ^ 2 + (a.row - b.row) ^ 2 end

-- How much a saved tile matters: 1 = a crop, 2 = a raked bed, 3 = loosened
-- (nil = nothing of Thea's is there)
local function worth(p)
  if p.crop then return 1 elseif p.soil == "bed" then return 2 elseif p.soil == "loose" then return 3 end
end

-- Changes data to suit the new layout. Returns true if it did anything.
function farmMove.update(data)
  if data.version >= farmMove.VERSION then return false end
  farm.setup()                               -- the new layout, untouched

  -- tiles something can move to: the beds in order, then open grass, nearest first
  local open = {}
  for _, p in ipairs(farm.plots) do
    if p.height >= 0 and not map.repairAt(p.col, p.row) and not clutter.startedAt(p.col, p.row) then
      open[#open + 1] = p
    end
  end
  table.sort(open, function(a, b)
    if a.field ~= b.field then return a.field end
    if a.field then return a.id < b.id end
    local da, db = far(a, MIDDLE), far(b, MIDDLE)
    return da < db or (da == db and a.id < b.id)
  end)
  local taken = {}

  -- the crops and worked ground
  local carry = {}
  for i, p in pairs(data.farm.plots or {}) do
    if worth(p) then carry[#carry + 1] = { p = p, order = i } end
  end
  table.sort(carry, function(a, b)
    local wa, wb = worth(a.p), worth(b.p)
    return wa < wb or (wa == wb and a.order < b.order)
  end)
  local plots = {}
  for i, c in ipairs(carry) do
    local to, p = open[i], c.p
    if not to then break end
    taken[to] = true
    c.to = to
    plots[i] = { col = to.col, row = to.row, field = true, height = 0, mowed = true,
                 soil = WILD[p.soil] and "loose" or p.soil, wet = p.wet, crop = p.crop, growth = p.growth,
                 mulched = p.mulched, picks = p.picks, gaveStone = p.gaveStone }
                 -- (no vines: a squash sends out new ones where it is now)
  end
  data.farm.plots = plots
  data.farm.trees = {}
  data.pickups = {}

  -- a scarecrow, hive or bee hotel: beside the crop it stood by, or in the
  -- same spot seen from the house. Never on a bed.
  local function settle(thing)
    local near, best = nil, 64
    for _, c in ipairs(carry) do
      if c.to and c.p.col and far(c.p, thing) <= best then near, best = c.to, far(c.p, thing) end
    end
    near = near or { col = thing.col + HOUSE_MOVED.col, row = thing.row + HOUSE_MOVED.row }
    local spot
    for _, p in ipairs(open) do
      if not p.field and not taken[p] and (not spot or far(p, near) < far(spot, near)) then spot = p end
    end
    taken[spot] = true
    thing.col, thing.row = spot.col, spot.row
  end
  for _, d in ipairs(data.deterrents or {}) do settle(d) end
  if data.beeHotel then settle(data.beeHotel) end
  if data.bees and data.bees.hive then settle(data.bees.hive) end

  -- taps (and any sap in the pails) back in the bag; the shrubs are new
  local items = data.bag.items or {}
  data.bag.items = items
  local function give(id, n) items[id] = (items[id] or 0) + n end
  for _, t in pairs(data.plants and data.plants.taps or {}) do
    if plantData.taps[t.tree] then
      give("base.sap_tap", 1)
      if (t.sap or 0) > 0 then give(plantData.taps[t.tree].item, t.sap) end
    end
  end
  data.plants = nil

  -- a field she'd booked was marked on the old ground: her money back
  if data.plough then
    if data.market then
      data.market.money = (data.market.money or 0) + farming.ploughCost(data.plough.w * data.plough.h)
    end
    data.plough = false
  end
  return true
end

return farmMove
