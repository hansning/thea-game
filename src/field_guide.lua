-- src/field_guide.lua: Thea's field guide, the encyclopedia part of her
-- journal (Hans, 2026-12-10: "an encyclopedia of sorts of all the veg and
-- creatures and tools"). Pages in src/journal.lua show every entry; one she
-- hasn't come across yet shows as "? ? ?" until she does.
--
-- Kept apart, as docs/design.md asks: what's known about each thing lives in
-- data/ (crops, trees, plants, tools), what Thea has found is here (saved as
-- "guide": a list of IDs), and the journal only draws them.
--
-- How things are found:
--   trees and shrubs: Thea faces one (main.lua calls guide.see)
--   crops, tools, animals, insects: guide.scan(ctx) looks at what she has
--     grown, carries, owns, has met or netted (each time the journal opens
--     and each morning), so nothing needs reporting from all over the game.

local crops = require("data.crops")
local neighbours = require("data.good_neighbours")
local trees = require("data.trees")
local plantData = require("data.plants")
local tools = require("data.tools")

local guide = { found = {} }

-- The made things that count as tools in the guide (data/recipes.lua)
local GEAR = { "base.bug_net", "base.crate", "base.sap_tap", "base.scarecrow", "base.wind_chime", "base.wheelbarrow", "base.beehive" }

function guide.see(id)
  if id then guide.found[id] = true end
end
function guide.has(id) return guide.found[id] == true end

-- ctx (main.lua): cropKnown(id), toolOwned(tool), hasGear(id), animals = critters list,
-- bugs = catching.bugs
function guide.scan(ctx)
  for id in pairs(crops) do
    if ctx.cropKnown(id) then guide.see(id) end
  end
  for _, t in ipairs(tools) do
    if ctx.toolOwned(t) then guide.see(t.id) end
  end
  for _, id in ipairs(GEAR) do
    if ctx.hasGear(id) then guide.see(id) end
  end
  for _, a in ipairs(ctx.animals or {}) do
    if a.tame or a.resident or (a.trust or 0) > 0 then guide.see(a.def.id) end
  end
  for id, n in pairs(ctx.bugs or {}) do
    if n > 0 then guide.see(id) end
  end
end

-- ------------------------------------------------------------ the entries
-- Each chapter is a list of { id, name, lines = { ... } }, in a fixed order.

-- "early autumn" for { "autumn", 2 }, "late summer" for { "summer", 9 }
local function when(at)
  return (at[2] <= 3 and "early " or (at[2] >= 7 and "late " or "")) .. at[1]
end
local function window(w)
  local a, b = when(w.from), when(w.to)
  return a == b and a or (a .. " to " .. b)
end

local function cap(s) return s:sub(1, 1):upper() .. s:sub(2) end

function guide.pests()
  local visitors = require("data.pests")
  return { visitors.caterpillar, visitors.aphids }
end

function guide.dampGarden()
  local visitors = require("data.pests")
  return { visitors.slug, visitors.toad }
end

function guide.garden()
  local list = {}
  local skilled = require("src.stats").has("base.good_neighbours")
  for id, c in pairs(crops) do
    local lines = {}
    lines[1] = (c.flower and "A cut flower: pick it in bloom and sell it in bunches."
      or c.likes == "warm" and "Warm-season: loves summer, killed by frost."
      or "Cool-season: happiest in spring and autumn.")
      .. " About " .. c.realDays .. " days from seed to harvest."
    lines[#lines+1] = "Family: " .. c.family
    local h = c.habit or {}
    if h.spreads then lines[#lines + 1] = "Its vines spread into the ground beside it." end
    if h.tall then lines[#lines + 1] = "Grows tall: plant it in a block." end
    if h.trellis then
      lines[#lines+1] = id=="base.tomato"
        and "Vining tomatoes sprawl without support. Up on a trellis, the fruit stays cleaner and is less likely to rot."
        or "Many peas need something to climb. I put up a trellis while the shoots are small."
    end
    if h.needsBees then lines[#lines + 1] = "Needs bees to carry its pollen: a hive or bee hotel close by gives more." end
    if c.harvest == "repeat" then lines[#lines + 1] = "Keeps giving: pick it again and again." end
    if c.seedNote then lines[#lines+1] = "Saving seed · "..c.seedNote end
    local pair = neighbours.pairs[id]
    if skilled and pair and guide.has(id) and guide.has(pair.helper) then
      lines[#lines+1] = "Good neighbour · "..crops[pair.helper].name.."\n"..pair.reason
    end
    if c.guide then table.insert(lines, 1, c.guide) end
    list[#list + 1] = { id = id, name = c.name, lines = lines, order = c.row or 0 }
  end
  table.sort(list, function(a, b) return a.order < b.order end)
  return list
end

-- The farm's trees (data/trees.lua) and the trees and shrubs of data/plants.lua
function guide.plants()
  local items = require("data.items")
  local list = {}
  for _, t in pairs(trees) do
    local lines = { t.guide or "" }
    local tap = plantData.taps[t.id]
    if tap then lines[#lines + 1] = "Tap it for sap: " .. window(tap) .. "." end
    list[#list + 1] = { id = t.id, name = cap(t.name), lines = lines, kind = "tree" }
  end
  for id, p in pairs(plantData.kinds) do
    local lines = { p.guide }
    if p.gives then
      lines[#lines + 1] = items[p.gives.item].name .. ": " .. window(p.gives) .. "."
    end
    if p.native == false then lines[#lines + 1] = "Not native to Harrowmere." end
    list[#list + 1] = { id = id, name = cap(p.name), lines = lines, kind = p.form }
  end
  -- trees first, then shrubs, each by name
  table.sort(list, function(a, b)
    if (a.kind == "shrub") ~= (b.kind == "shrub") then return b.kind == "shrub" end
    return a.name < b.name
  end)
  return list
end

function guide.tools()
  local list = {}
  for _, t in ipairs(tools) do
    list[#list + 1] = { id = t.id, name = t.name, lines = { t.about or "" }, icon = t.icon }
  end
  for _, id in ipairs(GEAR) do
    for _, r in ipairs(require("data.recipes")) do
      if r.id == id then list[#list + 1] = { id = id, name = r.name, lines = { r.about or "" }, icon = r.icon } end
    end
  end
  return list
end

-- ------------------------------------------------------------ saving
function guide.saveData()
  local out = {}
  for id in pairs(guide.found) do out[#out + 1] = id end
  table.sort(out)
  return out
end

-- data = saveData's list, or nil (a new farm, or an older save: the next
-- scan finds what Thea already has)
function guide.loadData(data)
  guide.found = {}
  for _, id in ipairs(data or {}) do guide.found[id] = true end
end

return guide
