-- src/plants.lua: picking from the trees and shrubs of data/plants.lua, and
-- tapping maples and birches for sap.
--
-- What's remembered (saved as "plants"):
--   picked["col,row"] = the day Thea last picked that plant
--   taps["col,row"]   = { tree = tree ID, sap = pails in its bucket }
-- Everything else (where they stand, what's in season) comes from the data
-- and the day number, so both players in a two-player game agree.

local plantData = require("data.plants")
local day = require("src.day")
local testing = require("data.testing")

-- version goes up whenever something is picked or loaded (drawing caches by it)
local plants = { picked = {}, taps = {}, version = 0 }

local function key(col, row) return col .. "," .. row end

-- Is day n inside a window { from = { season, part }, to = { season, part } }?
-- (A window can run over the new year: winter into spring.)
function plants.inWindow(w, n)
  if testing.on and testing.allSeasons then return true end   -- testing: always in season
  local d, a, b = day.dayOfYear(n), plantData.firstDay(w.from), plantData.lastDay(w.to)
  if a <= b then return d >= a and d <= b end
  return d >= a or d <= b
end

-- What a plant gives today, or nil: its "gives" table, if in season
function plants.inSeason(p, n)
  local g = p.def.gives
  if g and plants.inWindow(g, n) then return g end
end

-- Can Thea pick from this plant today? true, or false and why not
function plants.canPick(p, n)
  local g = plants.inSeason(p, n)
  if not g then return false, "out of season" end
  local last = plants.picked[key(p.col, p.row)]
  if last and n - last < (g.every or 1) then return false, "picked" end
  return true
end

-- Pick it: returns the item and how many
function plants.pick(p, n)
  local g = p.def.gives
  plants.picked[key(p.col, p.row)] = n
  plants.version = plants.version + 1
  return g.item, g.n
end

-- The words for when a plant gives something ("early autumn", "late spring")
function plants.whenText(w)
  local function part(at)
    local third = at[2] <= 3 and "early " or (at[2] >= 7 and "late " or "")
    return third .. at[1]
  end
  local a, b = part(w.from), part(w.to)
  return a == b and a or (a .. " to " .. b)
end

-- ------------------------------------------------------------------ sap
-- Can this tree (by tree ID) be tapped, and is its sap running on day n?
function plants.tapDef(treeId) return plantData.taps[treeId] end
function plants.sapRunning(treeId, n)
  local t = plantData.taps[treeId]
  return t ~= nil and plants.inWindow(t, n)
end
function plants.tapAt(col, row) return plants.taps[key(col, row)] end

-- Put a tap and pail on a tree
function plants.setTap(col, row, treeId)
  plants.taps[key(col, row)] = { tree = treeId, sap = 0 }
end

-- Take the tap back off (the pail is emptied first: see collect)
function plants.removeTap(col, row) plants.taps[key(col, row)] = nil end

-- Empty the pail: returns the sap's item and how many pails
function plants.collect(col, row)
  local t = plants.taps[key(col, row)]
  if not t or t.sap <= 0 then return nil, 0 end
  local n = t.sap
  t.sap = 0
  return plantData.taps[t.tree].item, n
end

-- Each morning: sap drips into every pail on a tree whose sap is running.
-- A snowy day stays frozen, so less runs; a full pail spills the rest.
function plants.newDay(n, weatherToday)
  for _, t in pairs(plants.taps) do
    local def = plantData.taps[t.tree]
    if def and plants.inWindow(def, n) then
      local flow = def.perDay
      if weatherToday and weatherToday.snow then flow = math.floor(flow / 2) end
      t.sap = math.min(plantData.pailHolds, t.sap + flow)
    end
  end
end

-- ------------------------------------------------------------ saving
-- "starts" = the top row of each place then, because a place that grows moves
-- every place below it in the grid (src/map.lua PLACE_ORDER).
function plants.saveData()
  local starts = {}
  for region in pairs(plantData.places) do starts[region] = require("src.map").regions[region].first end
  return { picked = plants.picked, taps = plants.taps, starts = starts }
end

-- Where the places started in saves from before version 22, which don't say
-- (the farm and the village haven't moved since)
local STARTS_20 = { north_woods = 446 }  -- before the home farm gained 48 rows
local STARTS_21 = { north_woods = 494 }

-- A saved "col,row", moved along with its place
local function moved(k, starts)
  local map = require("src.map")
  local col, row = k:match("^(%d+),(%d+)$")
  col, row = tonumber(col), tonumber(row)
  if not col then return k end
  for region, first in pairs(starts) do
    local r = map.regions[region]
    if r and row >= first and row <= first + (r.last - r.first) then return key(col, row - first + r.first) end
  end
  return k
end

-- data = saveData's table, or nil for older saves (nothing picked or tapped)
function plants.loadData(data, version)
  data = data or {}
  local starts = data.starts or (version and version < 21 and STARTS_20 or STARTS_21)
  plants.picked = {}
  for k, n in pairs(data.picked or {}) do plants.picked[moved(k, starts)] = n end
  plants.version = plants.version + 1
  plants.taps = {}
  for k, t in pairs(data.taps or {}) do
    if plantData.taps[t.tree] then plants.taps[moved(k, starts)] = { tree = t.tree, sap = t.sap or 0 } end
  end
end

return plants
