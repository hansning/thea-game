-- src/plants.lua: picking from the trees and shrubs of data/plants.lua, and
-- tapping maples and birches for sap.
--
-- What's remembered (saved as "plants"):
--   picked["col,row"] = the day Thea last picked that plant
--   taps["col,row"]   = { tree = tree ID, sap = pails in its bucket }
-- Everything else (where they stand, what's in season) comes from the data
-- and the day number, so both players in a two-player game agree.

local plantData = require("data.plants")
local calendar = require("data.calendar")
local testing = require("data.testing")

-- version goes up whenever something is picked or loaded (drawing caches by it)
local plants = { picked = {}, taps = {}, version = 0 }

local function key(col, row) return col .. "," .. row end
local YEAR = calendar.daysPerSeason * #calendar.seasons

-- Which day of the year day n is (1 = Spring 1 ... 40 = the last of winter)
function plants.dayOfYear(n) return (n - 1) % YEAR + 1 end

-- Is day n inside a window { from = { season, day }, to = { season, day } }?
-- (A window can run over the new year: winter into spring.)
function plants.inWindow(w, n)
  if testing.on and testing.allSeasons then return true end   -- testing: always in season
  local d, a, b = plants.dayOfYear(n), plantData.yearDay(w.from), plantData.yearDay(w.to)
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
function plants.saveData()
  return { picked = plants.picked, taps = plants.taps }
end

-- data = saveData's table, or nil for older saves (nothing picked or tapped)
function plants.loadData(data)
  data = data or {}
  plants.picked = data.picked or {}
  plants.version = plants.version + 1
  plants.taps = {}
  for k, t in pairs(data.taps or {}) do
    if plantData.taps[t.tree] then plants.taps[k] = { tree = t.tree, sap = t.sap or 0 } end
  end
end

return plants
