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

-- Since version 21 the house, lean-to and greenhouse stand on one line with
-- six tiles between them (Hans, 2026-12-22), and the barn is further up the
-- lane. The fenced bed moves west with all its crops. It stood in one place
-- before version 8 and another from 8 to 20 (right, down = how far it goes).
-- Whatever else stood on a new spot moves to the nearest free ground, and a
-- poly tunnel reaching onto one comes down, back into the bag.
local BED_7 = { c1 = 21, c2 = 25, r1 = 27, r2 = 31, right = -7, down = 0 }
local BED_20 = { c1 = 21, c2 = 25, r1 = 35, r2 = 39, right = -7, down = -8 }
local NEW_BED = { c1 = 13, c2 = 19, r1 = 26, r2 = 32 }      -- with its fence
local function inside(box, col, row)
  return col and col >= box.c1 and col <= box.c2 and row >= box.r1 and row <= box.r2
end
-- (no plot there = a path or a tree on the new map)
local function cleared(col, row)
  return inside(NEW_BED, col, row) or not farm.plotAt(col, row)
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
local function moveFencedBed(data, BED)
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
  if data.farm.bin then things[#things + 1] = data.farm.bin end
  if data.farm.cellar then things[#things + 1] = data.farm.cellar end
  if data.hens and data.hens.coop then things[#things + 1] = data.hens.coop end
  local taken, homeless, movedTo, dropped = {}, {}, {}, {}
  for i, t in ipairs(things) do
    if inside(BED, t.col, t.row) then
      local from = t.col .. "," .. t.row
      t.col, t.row = t.col + BED.right, t.row + BED.down
      if i <= bedStart then movedTo[from] = t.col .. "," .. t.row end
    elseif cleared(t.col, t.row) then
      homeless[#homeless + 1] = { thing = t, plot = i <= bedStart }
    end
    -- (a save lists every tile, so wild ground doesn't count as taken)
    if not (i <= bedStart) or worth(t) or t.vineOf or t.cover or t.trellis or (t.height or 0) ~= 0 then
      taken[t.col .. "," .. t.row] = true
    end
  end
  for _, h in ipairs(homeless) do
    local t, spot = h.thing, nil
    if not h.plot or worth(t) or t.cover or t.trellis then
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
  -- nothing can be planted under a scarecrow, hive, coop, bin or cellar: mark
  -- the tiles they stand on now, and free the ones they left
  local at = {}
  for _, p in ipairs(kept) do p.blocked = nil; at[p.col .. "," .. p.row] = p end
  for i = bedStart + 1, #things do
    local t = things[i]
    local p = at[t.col .. "," .. t.row]
    if not p then
      local new = farm.plotAt(t.col, t.row)
      p = { col = t.col, row = t.row, soil = new.soil, field = new.field, wet = 0, height = 0 }
      kept[#kept + 1] = p; at[t.col .. "," .. t.row] = p
    end
    p.blocked = true
  end
  data.farm.plots = kept
  -- (shrubs that stood where the bed and the greenhouse went)
  for _, spot in ipairs({ "22,35", "18,27", "18,30" }) do
    if data.plants and data.plants.picked then data.plants.picked[spot] = nil end
  end
  data.pickups = {}                        -- (fallen branches: new ones tomorrow)
end

-- Since version 31 the garden shed is an open workshop, 3 x 4 tiles (Hans,
-- 2026-12-24; it was 2 x 2). Whatever stood on the ground it now covers moves
-- to the nearest open grass, and a poly tunnel reaching onto it comes down.
local WORKSHOP = { c1 = 24, c2 = 26, r1 = 26, r2 = 29 }
-- Version 32 (Hans, 2026-12-25): the barn and its pen moved into the field east
-- of the gate (beyond the open ground kept for greenhouses), with a path to the lane; the farm stand and mailbox stand by the
-- gate; Mum and Dad's stones are in the far top corner; Mum's cellar is up and
-- left of the house (moveFamilyCellar); her fenced garden is straight down from
-- the front door (swapGarden).
local MOVED_32 = {
  { c1 = 55, c2 = 64, r1 = 8, r2 = 16 },     -- the barn's pen
  { c1 = 59, c2 = 60, r1 = 17, r2 = 20 },    -- its path down to the track...
  { c1 = 41, c2 = 58, r1 = 20, r2 = 20 },    -- ...and along to the lane
  { c1 = 38, c2 = 38, r1 = 2, r2 = 2 },      -- the farm stand
  { c1 = 41, c2 = 41, r1 = 2, r2 = 2 },      -- the mailbox
  { c1 = 6, c2 = 7, r1 = 6, r2 = 6 },        -- the stones
  { c1 = 16, c2 = 17, r1 = 16, r2 = 17 },    -- Mum's cellar
  -- Mum's fenced garden, now straight down from the front door (swapGarden
  -- swaps its beds first): its fence, the old open rows' leftover edges, and
  -- the path up to the house
  { c1 = 29, c2 = 35, r1 = 25, r2 = 25 }, { c1 = 29, c2 = 35, r1 = 31, r2 = 31 },
  { c1 = 29, c2 = 29, r1 = 26, r2 = 30 }, { c1 = 35, c2 = 35, r1 = 26, r2 = 30 },
  { c1 = 28, c2 = 28, r1 = 26, r2 = 32 }, { c1 = 29, c2 = 34, r1 = 32, r2 = 32 },
  { c1 = 32, c2 = 32, r1 = 22, r2 = 24 },
}
-- Mum's garden beds (cols 14-18, rows 27-31) and the five by five beds now
-- inside her new fence (cols 30-34, rows 26-30) change places, with whatever
-- grows or stands on them: her garden goes under the house, and the open rows
-- that were there go where her garden was (Hans, 2026-12-25).
local OLD_GARDEN, NEW_GARDEN = { c1 = 14, c2 = 18, r1 = 27, r2 = 31 }, { c1 = 30, c2 = 34, r1 = 26, r2 = 30 }
local function swapGarden(data)
  local dc, dr = NEW_GARDEN.c1 - OLD_GARDEN.c1, NEW_GARDEN.r1 - OLD_GARDEN.r1
  local things = {}
  for _, p in pairs(data.farm.plots or {}) do if p.col then things[#things + 1] = p end end
  for _, d in ipairs(data.deterrents or {}) do things[#things + 1] = d end
  for _, t in pairs({ data.beeHotel or false, data.bees and data.bees.hive or false, data.farm.bin or false,
                      data.farm.cellar or false, data.farm.toadHouse or false, data.hens and data.hens.coop or false }) do
    if t then things[#things + 1] = t end
  end
  local movedTo = {}
  for _, t in ipairs(things) do
    local from = t.col .. "," .. t.row
    if inside(OLD_GARDEN, t.col, t.row) then t.col, t.row = t.col + dc, t.row + dr
    elseif inside(NEW_GARDEN, t.col, t.row) then t.col, t.row = t.col - dc, t.row - dr end
    if from ~= t.col .. "," .. t.row then movedTo[from] = t.col .. "," .. t.row end
  end
  for _, t in ipairs(things) do
    if t.vineOf and movedTo[t.vineOf] then t.vineOf = movedTo[t.vineOf] end
  end
end
-- Mum's cellar, if she'd already found it: from the mound behind the house
-- (its door tile was 31, 17) to its new spot (data/farm_finds.lua cellar)
local function moveFamilyCellar(data)
  local c = data.farm.cellar
  local first = map.regions.farm.first
  if not (c and c.family and c.col == 31 and c.row == first + 16) then return end
  data.farm.plots = data.farm.plots or {}
  local spot = require("data.farm_finds").cellar
  local old = { { 31, 17 }, { 30, 17 }, { 30, 16 }, { 31, 16 } }
  local new = { spot.spot }
  for _, a in ipairs(spot.also) do new[#new + 1] = a end
  local byTile = {}
  for _, p in pairs(data.farm.plots or {}) do if p.col then byTile[p.col .. "," .. p.row] = p end end
  for _, t in ipairs(old) do
    local p = byTile[t[1] .. "," .. (first + t[2] - 1)]
    if p then p.blocked = nil end
  end
  for _, t in ipairs(new) do
    local key = t[1] .. "," .. (first + t[2] - 1)
    local p = byTile[key]
    if not p then
      p = { soil = "grass", wet = 0, height = 0, col = t[1], row = first + t[2] - 1 }
      data.farm.plots[#data.farm.plots + 1] = p
    end
    p.blocked = true
  end
  c.col, c.row = spot.spot[1], first + spot.spot[2] - 1
end
local function makeRoom(data, areas)
  farm.setup()                             -- the new layout, untouched
  local plots, byTile = data.farm.plots or {}, {}
  for _, p in pairs(plots) do if p.col then byTile[p.col .. "," .. p.row] = p end end
  local function mustGo(col, row)
    for _, a in ipairs(areas) do if inside(a, col, row) then return true end end
    return false
  end
  takeDownCovers(data, byTile, mustGo)

  -- what can stand on a tile and isn't part of it
  local things = { data.beeHotel or nil }
  for _, d in ipairs(data.deterrents or {}) do things[#things + 1] = d end
  for _, t in pairs({ data.bees and data.bees.hive or false, data.farm.bin or false, data.farm.cellar or false,
                      data.farm.toadHouse or false, data.hens and data.hens.coop or false }) do
    if t then things[#things + 1] = t end
  end
  local standing = {}
  for _, t in ipairs(things) do if t.col then standing[t.col .. "," .. t.row] = t end end

  local function busy(p)
    return worth(p) or p.vineOf or p.cover or p.trellis or p.decor or p.blocked or (p.height or 0) ~= 0
  end
  local finds = require("src.farm_finds")
  local function openGrass(col, row)
    local new, old, key = farm.plotAt(col, row), byTile[col .. "," .. row], col .. "," .. row
    return new and not new.field and new.height >= 0 and not standing[key] and not (old and busy(old))
      and not map.repairAt(col, row) and not clutter.startedAt(col, row) and not finds.at(data.farm, col, row)
  end
  local movedTo, gone = {}, {}
  for _, area in ipairs(areas) do
  for row = area.r1, area.r2 do
    for col = area.c1, area.c2 do
      local key = col .. "," .. row
      local p, thing = byTile[key], standing[key]
      if thing or (p and busy(p) and not p.vineOf and (worth(p) or p.cover or p.trellis or p.decor)) then
        local spot
        for _, q in ipairs(farm.plots) do
          if openGrass(q.col, q.row) and (not spot or far(q, { col = col, row = row }) < far(spot, { col = col, row = row })) then
            spot = q
          end
        end
        local to = spot.col .. "," .. spot.row
        p = p or { soil = "grass", wet = 0, height = 0 }
        if byTile[to] then gone[byTile[to]] = true end     -- (only wild grass)
        p.col, p.row = spot.col, spot.row
        if thing then thing.col, thing.row = spot.col, spot.row; standing[to] = thing; p.blocked = true end
        byTile[to], movedTo[key] = p, to
        plots[#plots + 1] = p
      elseif p then
        gone[p] = true                     -- wild ground, a hole, or a vine's end
      end
    end
  end
  end
  local kept, seen = {}, {}
  for _, p in pairs(plots) do
    if not gone[p] and not seen[p] then
      seen[p] = true
      if p.vineOf and movedTo[p.vineOf] then p.vineOf = movedTo[p.vineOf] end
      kept[#kept + 1] = p
    end
  end
  data.farm.plots = kept
  local function clearOf(list)
    for k = #(list or {}), 1, -1 do
      if list[k].col and mustGo(list[k].col, list[k].row) then table.remove(list, k) end
    end
  end
  clearOf(data.pickups); clearOf(data.farm.leaves); clearOf(data.farm.puddles); clearOf(data.farm.chores)
end

-- Changes data to suit the new layout. Returns true if it did anything.
function farmMove.update(data)
  if data.version >= 32 then return false end
  if data.version >= 31 then swapGarden(data); makeRoom(data, MOVED_32); moveFamilyCellar(data); return true end
  if data.version >= 21 then
    local areas = { WORKSHOP }
    for _, a in ipairs(MOVED_32) do areas[#areas + 1] = a end
    swapGarden(data); makeRoom(data, areas); moveFamilyCellar(data); return true
  end
  if data.version >= 7 then
    moveFencedBed(data, data.version == 7 and BED_7 or BED_20)
    swapGarden(data); makeRoom(data, MOVED_32); moveFamilyCellar(data)
    return true
  end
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
