-- tools/tables.lua: turns the game's data files and the research files into plain
-- tables (one per group), so Hans can see and edit them in a spreadsheet.
-- Run from the repo folder:  lua tools/tables.lua
-- It writes build/tables/tables.json. Then tools/tables.py turns that into a
-- spreadsheet file (.xlsx), and compares an edited spreadsheet with the files.
--
-- The Lua files stay the real source: the game never reads the spreadsheet.
-- Edits in the spreadsheet come back into the files by hand (Claude reads the
-- sheet, runs tools/tables.py diff, and changes the matching fields).

package.path = "./?.lua;" .. package.path

-- Which groups, in the order of the spreadsheet's tabs. "first" lists the
-- columns to show first (most useful); every other field follows after them,
-- sorted by name. "hide" lists fields that are only for the code or the art.
local GROUPS = {
  { id = "game_crops", title = "Game crops", file = "data.crops",
    first = { "name", "unit", "per", "sell", "worth", "packet", "seeds", "realDays", "growHours", "harvest", "picks",
              "regrowHours", "yield", "likes", "frost", "water", "habit", "pests", "friends" },
    hide = { "row", "stages", "growTime", "flower" } },
  { id = "game_animals", title = "Game animals", file = "data.animals",
    first = { "name", "size", "hours", "walkSpeed", "runSpeed", "stamina", "trustNeeded",
              "petEnergy", "job", "about" },
    hide = { "sprite", "sheet", "frame" } },
  { id = "game_insects", title = "Game insects", file = "data.insects",
    first = { "name", "size", "seasons", "from", "to", "count", "about" },
    hide = { "frames", "flight", "one" } },
  { id = "crops", title = "Crops research", file = "research.crops",
    first = { "status", "name", "latin", "season", "frost", "water", "sowing", "daysToHarvest",
              "harvest", "yieldPerPlant", "priceCAD", "spacingCm", "heightCm" } },
  { id = "wildlife", title = "Wildlife research", file = "research.wildlife",
    first = { "status", "name", "latin", "lengthCm", "weightKg", "active", "diet", "eatsCrops" } },
  { id = "farm_animals", title = "Farm animals research", file = "research.farm_animals",
    first = { "status", "name", "heightCm", "weightKg", "feed", "housing", "temperament" } },
  { id = "birds", title = "Birds research", file = "research.birds",
    first = { "status", "name", "latin", "lengthCm", "weightG", "seasons", "active", "diet" } },
  { id = "fish", title = "Fish research", file = "research.fish",
    first = { "status", "name", "latin", "lengthCm", "weightKg", "recordKg", "waters", "seasons" } },
  { id = "insects", title = "Insects research", file = "research.insects",
    first = { "status", "name", "latin", "role", "lengthMm", "sizeOf", "seasons", "active",
              "eats", "eatsCrops" } },
  { id = "trees", title = "Trees research", file = "research.trees",
    first = { "status", "name", "latin", "kind", "heightM", "diameterCm", "lifespanYears" } },
  { id = "mushrooms", title = "Mushrooms research", file = "research.mushrooms",
    first = { "status", "name", "latin", "edible", "seasons", "grows", "sizeCm", "lookalike" } },
}

-- Every ID's name, so "base.raccoon" shows as "Raccoon" in other tables
local names = {}
local loaded = {}
for _, g in ipairs(GROUPS) do
  loaded[g.id] = require(g.file)
  for id, e in pairs(loaded[g.id]) do
    if type(e) == "table" and type(e.name) == "string" and not names[id] then names[id] = e.name end
  end
end
-- The game crops get their stand price and seed packet from data/market.lua
local market = require("data.market")
for id, c in pairs(loaded.game_crops) do
  local m = market.crops[id]
  if m then c.unit, c.per, c.sell, c.worth, c.packet, c.seeds = m.unit, m.per, m.sell, m.worth, m.packet, m.seeds end
end

-- One value as text a person can read and type back.
--   12          -> 12          (numbers stay numbers)
--   {15, 20}    -> "15 to 20"  (a range)
--   {"a", "b"}  -> "a, b"
--   {spring = true, autumn = {1, 6}} -> "autumn 1 to 6, spring"
local show
local function idName(s)
  if names[s] then return names[s] end
  return (s:gsub("^base%.", ""):gsub("_", " "))
end
function show(v)
  if type(v) == "number" then return v end
  if type(v) == "boolean" then return v and "yes" or "no" end
  if type(v) == "string" then
    if v:match("^base%.[%w_]+$") then return idName(v) end
    return v
  end
  if type(v) ~= "table" then return tostring(v) end
  if #v == 2 and type(v[1]) == "number" and type(v[2]) == "number" then
    return v[1] .. " to " .. v[2]
  end
  local parts = {}
  if #v > 0 then
    for _, x in ipairs(v) do parts[#parts + 1] = tostring(show(x)) end
    return table.concat(parts, ", ")
  end
  local keys = {}
  for k in pairs(v) do keys[#keys + 1] = k end
  table.sort(keys)
  for _, k in ipairs(keys) do
    local x = v[k]
    if x == true then parts[#parts + 1] = idName(k)
    else parts[#parts + 1] = idName(k) .. " " .. tostring(show(x)) end
  end
  return table.concat(parts, ", ")
end

-- A tiny JSON writer (plain Lua has none)
local function json(v)
  if type(v) == "number" then
    if v == math.floor(v) then return string.format("%d", v) end
    return string.format("%.4g", v)
  end
  if type(v) == "string" then
    return '"' .. v:gsub('[%c"\\]', function(c)
      if c == "\n" then return "\\n" end
      if c == '"' or c == "\\" then return "\\" .. c end
      return string.format("\\u%04x", c:byte())
    end) .. '"'
  end
  if v == nil then return "null" end
  local out = {}
  if #v > 0 or next(v) == nil then
    for _, x in ipairs(v) do out[#out + 1] = json(x) end
    return "[" .. table.concat(out, ",") .. "]"
  end
  local keys = {}
  for k in pairs(v) do keys[#keys + 1] = k end
  table.sort(keys)
  for _, k in ipairs(keys) do out[#out + 1] = json(k) .. ":" .. json(v[k]) end
  return "{" .. table.concat(out, ",") .. "}"
end

local result = {}
for _, g in ipairs(GROUPS) do
  local list, hide, fields, seen = loaded[g.id], {}, {}, {}
  for _, f in ipairs(g.hide or {}) do hide[f] = true end
  hide.sources = true
  -- columns: the "first" ones that exist, then the rest by name, sources last
  local all = {}
  for _, e in pairs(list) do
    if type(e) == "table" then for k in pairs(e) do all[k] = true end end
  end
  for _, f in ipairs(g.first) do
    if all[f] and not hide[f] then fields[#fields + 1] = f; seen[f] = true end
  end
  local rest = {}
  for f in pairs(all) do if not seen[f] and not hide[f] then rest[#rest + 1] = f end end
  table.sort(rest)
  for _, f in ipairs(rest) do fields[#fields + 1] = f end
  local hasSources = all.sources
  -- rows, sorted by name
  local ids = {}
  for id, e in pairs(list) do if type(e) == "table" then ids[#ids + 1] = id end end
  table.sort(ids, function(a, b) return (names[a] or a) < (names[b] or b) end)
  local rows = {}
  for _, id in ipairs(ids) do
    local e, row = list[id], {}
    for i, f in ipairs(fields) do
      if e[f] ~= nil then
        -- a nil field gets no entry, so it becomes a blank cell
        row[f] = (f == "name") and e[f] or show(e[f])
      end
    end
    row.id = id
    if hasSources and e.sources then row.sources = table.concat(e.sources, "\n") end
    rows[#rows + 1] = row
  end
  if hasSources then fields[#fields + 1] = "sources" end
  fields[#fields + 1] = "id"
  result[#result + 1] = { id = g.id, title = g.title, file = g.file:gsub("%.", "/") .. ".lua",
                          fields = fields, rows = rows }
end

os.execute("mkdir -p build/tables")
local f = assert(io.open("build/tables/tables.json", "w"))
f:write(json(result), "\n")
f:close()
local n = 0
for _, g in ipairs(result) do n = n + #g.rows end
print(("Wrote build/tables/tables.json: %d tables, %d rows"):format(#result, n))
