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

local farmMove = {}

local MIDDLE = { col = 31, row = 29 }        -- the middle of the beds: spare crops go near here
local HOUSE_MOVED = { col = 19, row = 12 }   -- how far the house moved
local WILD = { grass = true, fallow = true, meadow = true }

local function far(a, b) return (a.col - b.col) ^ 2 + (a.row - b.row) ^ 2 end

-- How much a saved tile matters: 1 = a crop, 2 = a raked bed, 3 = loosened
-- (nil = nothing of Thea's is there)
local function worth(p)
  if p.crop then return 1 elseif p.soil == "bed" then return 2 elseif p.soil == "loose" then return 3 end
end

-- Before version 8 the greenhouse stood west of the house, and the fenced corn
-- bed stood where the greenhouse is now. The bed moves 8 rows down with all
-- its crops, and the shed closer to the house. Whatever stood on a new
-- spot moves to the nearest free ground, and a poly tunnel reaching onto one
-- comes down, back into the bag.
local BED = { c1 = 21, c2 = 25, r1 = 27, r2 = 31, down = 8 }
local NEW_BED = { c1 = 20, c2 = 26, r1 = 34, r2 = 40 }      -- with its fence
local function inside(box, col, row)
  return col and col >= box.c1 and col <= box.c2 and row >= box.r1 and row <= box.r2
end
-- Where the garden lean-to, its tool rack and the mailbox stand now (Hans,
-- 2026-12-22: out from behind the greenhouse). See farmMove.clearYard.
local YARD = {}
for _, tile in ipairs({ "24,23", "25,23", "24,24", "25,24", "25,20", "26,20" }) do YARD[tile] = true end
local function onYard(col, row) return YARD[col .. "," .. row] or false end
local NEW_SHRUB = { c1 = 18, c2 = 18, r1 = 36, r2 = 36 }    -- a serviceberry
-- (no plot there = a path or a tree on the new map)
local function cleared(col, row)
  return inside(NEW_BED, col, row) or onYard(col, row) or inside(NEW_SHRUB, col, row) or not farm.plotAt(col, row)
end
-- Takes down every tunnel reaching onto a tile that must be free, back into the bag
local function takeDownCovers(data, byTile, mustGo)
  for _, corner in pairs(byTile) do
    local id = corner.coverCorner and corner.cover
    local def = id and farm.coverDefs[id]
    if def and def.w then
      local under, hit = {}, false
      for c = corner.col, corner.col + def.w - 1 do
        for r = corner.row, corner.row + def.h - 1 do
          under[#under + 1] = byTile[c .. "," .. r]
          hit = hit or mustGo(c, r)
        end
      end
      if hit then
        for _, p in ipairs(under) do p.cover, p.coverCorner = nil, nil end
        data.bag.items = data.bag.items or {}
        data.bag.items[id] = (data.bag.items[id] or 0) + 1
      end
    end
  end
end
local function moveFencedBed(data)
  farm.setup()                             -- the new layout, untouched
  local plots, byTile = data.farm.plots or {}, {}
  for _, p in pairs(plots) do if p.col then byTile[p.col .. "," .. p.row] = p end end
  takeDownCovers(data, byTile, cleared)

  -- sort out who moves: the bed's own things go straight across, the rest wait
  local things = {}
  for _, p in pairs(plots) do if p.col then things[#things + 1] = p end end
  local bedStart = #things
  for _, d in ipairs(data.deterrents or {}) do things[#things + 1] = d end
  if data.beeHotel then things[#things + 1] = data.beeHotel end
  if data.bees and data.bees.hive then things[#things + 1] = data.bees.hive end
  local taken, homeless, movedTo, dropped = {}, {}, {}, {}
  for i, t in ipairs(things) do
    if inside(BED, t.col, t.row) then
      local from = t.col .. "," .. t.row
      t.row = t.row + BED.down
      if i <= bedStart then movedTo[from] = t.col .. "," .. t.row end
    elseif cleared(t.col, t.row) then
      homeless[#homeless + 1] = { thing = t, plot = i <= bedStart }
    end
    -- (a save lists every tile, so wild ground doesn't count as taken)
    if not (i <= bedStart) or worth(t) or t.vineOf or t.cover or (t.height or 0) ~= 0 then
      taken[t.col .. "," .. t.row] = true
    end
  end
  for _, h in ipairs(homeless) do
    local t, spot = h.thing, nil
    if not h.plot or worth(t) or t.cover then
      for _, p in ipairs(farm.plots) do
        if not p.field and p.height >= 0 and not cleared(p.col, p.row) and not taken[p.col .. "," .. p.row]
          and not map.repairAt(p.col, p.row) and not clutter.startedAt(p.col, p.row)
          and (not spot or far(p, t) < far(spot, t)) then spot = p end
      end
    end
    if spot then
      if h.plot then movedTo[t.col .. "," .. t.row] = spot.col .. "," .. spot.row end
      if h.plot then                       -- it takes the place of the wild tile there
        local wild = byTile[spot.col .. "," .. spot.row]
        if wild then dropped[wild] = true end
      end
      t.col, t.row = spot.col, spot.row
      taken[t.col .. "," .. t.row] = true
    else
      dropped[t] = true                    -- (only wild ground: grass, holes)
    end
  end
  local kept = {}
  for _, t in ipairs(things) do
    if t.vineOf and movedTo[t.vineOf] then t.vineOf = movedTo[t.vineOf] end
  end
  for i = 1, bedStart do if not dropped[things[i]] then kept[#kept + 1] = things[i] end end
  data.farm.plots = kept
  if data.plants and data.plants.picked then data.plants.picked["22,35"] = nil end   -- a shrub stood there
  data.pickups = {}                        -- (fallen branches: new ones tomorrow)
end

-- The lean-to, tool rack and mailbox were moved on the map (YARD above), onto
-- ground Thea could have used. Anything of hers standing there is set down on
-- the nearest free ground. It goes by what is on those tiles, not by the
-- save's version, so it's safe on every farm. Returns true if it moved anything.
function farmMove.clearYard(data)
  local plots, byTile, movers = data.farm.plots or {}, {}, {}
  for _, p in pairs(plots) do if p.col then byTile[p.col .. "," .. p.row] = p end end
  local things = {}
  for _, d in ipairs(data.deterrents or {}) do things[#things + 1] = d end
  for _, t in ipairs({ data.beeHotel or false, data.bees and data.bees.hive or false,
                       data.farm.bin or false, data.farm.cellar or false, data.hens and data.hens.coop or false }) do
    if t then things[#things + 1] = t end
  end
  local taken = {}
  for _, t in ipairs(things) do
    if t.col then
      taken[t.col .. "," .. t.row] = true
      if onYard(t.col, t.row) then movers[#movers + 1] = t end
    end
  end
  takeDownCovers(data, byTile, onYard)
  for tile in pairs(YARD) do
    local p = byTile[tile]
    if p and (worth(p) or p.cover or p.trellis) then movers[#movers + 1] = p end
  end
  if #movers == 0 then return false end
  table.sort(movers, function(a, b) return a.row < b.row or (a.row == b.row and a.col < b.col) end)

  farm.setup()                             -- the new layout, untouched
  local gone, movedTo = {}, {}
  for _, t in ipairs(movers) do
    local from, spot = t.col .. "," .. t.row, nil
    for _, p in ipairs(farm.plots) do
      local key = p.col .. "," .. p.row
      local there = byTile[key]
      local used = there and (worth(there) or there.vineOf or there.cover or there.trellis or (there.height or 0) ~= 0)
      if not p.field and p.height >= 0 and not onYard(p.col, p.row) and not taken[key] and not used
        and not map.repairAt(p.col, p.row) and not clutter.startedAt(p.col, p.row)
        and (not spot or far(p, t) < far(spot, t)) then spot = p end
    end
    if spot then
      local key = spot.col .. "," .. spot.row
      if byTile[from] == t then            -- a crop takes the place of the wild tile there
        if byTile[key] then gone[byTile[key]] = true end
        movedTo[from] = key
      end
      taken[key] = true
      t.col, t.row = spot.col, spot.row
    end
  end
  local kept = {}
  for _, p in pairs(plots) do
    if p.vineOf and movedTo[p.vineOf] then p.vineOf = movedTo[p.vineOf] end
    if not gone[p] and not onYard(p.col, p.row) then kept[#kept + 1] = p end
  end
  data.farm.plots = kept
  return true
end

-- Changes data to suit the new layout. Returns true if it did anything.
function farmMove.update(data)
  if data.version == 7 then moveFencedBed(data); return true end
  if data.version > 7 then return farmMove.clearYard(data) end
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
