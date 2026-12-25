-- src/farm_finds.lua: the two fieldstones, Mum's hidden cellar (words, places
-- and numbers in data/farm_finds.lua) and the memories round the farm.
--
-- farm.finds is what has happened to them, saved with the farm:
--   { read = true, flowers = day they were last left, open = true once the
--     brambles are cut, thought = { barn = true, ... } the memories that
--     have come back to her (data/farm_memories.lua) }
--   rusty = { [tool ID] = true }, tins = { [tin id] = true }: what's still to
--     clean or find (set by finds.newFarm, for real new games only)
-- A farm saved before they existed has no farm.finds, and gets neither: its
-- player may have beds growing on those tiles.

local data = require("data.farm_finds")
local memories = require("data.farm_memories")
local map = require("src.map")
local day = require("src.day")

local finds = {}

local function onTile(spot, col, row)
  return col == spot[1] and row == map.regions.farm.first + spot[2] - 1
end

-- A new game (main.lua resetFarm): rust on Dad's tools, Mum's seed tins in the
-- grass, her walking onions up again, and Dad's sunchokes
function finds.newFarm(farm)
  local f = { rusty = {}, tins = {} }
  farm.finds = f
  for _, r in ipairs(data.rust) do f.rusty[r.tool] = true end
  for _, t in ipairs(data.tins) do f.tins[t.id] = true end
  local crops = require("data.crops")
  -- Mum's walking onions in her garden, and Dad's sunchokes by the lane
  for _, patch in ipairs({ data.onions, data.sunchokes }) do
    for _, s in ipairs(patch.spots) do
      local p = farm.plotAt(s[1], map.regions.farm.first + s[2] - 1)
      p.soil, p.mowed, p.wild = "bed", true, 0
      p.crop, p.growth = patch.crop, crops[patch.crop].growTime
    end
  end
  finds.overgrow(farm)
  farm.version = farm.version + 1
end

-- Mum's garden has gone to weeds: she pulls them by hand (farm.apply "pull"), and the soil
-- under them is ready to rake (Hans, 2026-12-25). Once for each farm; only ground nobody
-- has worked. Called for a new farm, and for one saved before its first bed was planted.
function finds.overgrow(farm)
  if not farm.finds or farm.finds.garden then return end
  farm.finds.garden = true
  local g = data.garden
  for row = g[2], g[4] do for col = g[1], g[3] do
    local p = farm.plotAt(col, map.regions.farm.first + row - 1)
    if p and p.field and not p.crop and p.soil == "hard" and not p.blocked and not p.cover then
      p.soil, p.wild, p.overgrown = "fallow", 0, true
    end
  end end
  farm.version = farm.version + 1
end

-- How many of those onions and sunchokes still stand (they aren't the player's own planting)
function finds.onions(farm)
  local n = 0
  if not (farm.finds and farm.finds.tins) then return n end
  for _, patch in ipairs({ data.onions, data.sunchokes }) do
    for _, s in ipairs(patch.spots) do
      local p = farm.plotAt(s[1], map.regions.farm.first + s[2] - 1)
      if p.crop == patch.crop then n = n + 1 end
    end
  end
  return n
end

-- The next tool to clean, or nil
function finds.rusty(farm)
  local left = farm.finds and farm.finds.rusty
  for _, r in ipairs(data.rust) do if left and left[r.tool] then return r end end
end

-- The name of a tool's picture: Dad's tools have a rusty one until they're cleaned
function finds.look(name)
  local f = require("src.farm").finds
  return f and f.rusty and f.rusty["base." .. name] and name .. "_rusty" or name
end

-- How much longer a swing takes with a rusty tool (1 = as usual). tool = its ID
-- (the push mower mows too, and it isn't rusty)
function finds.rustSlow(farm, action, tool)
  local left = farm.finds and farm.finds.rusty
  if not left then return 1 end
  for _, r in ipairs(data.rust) do if r.action == action and left[r.tool] and (not tool or tool == r.tool) then return data.rust.slow end end
  return 1
end

function finds.tinAt(farm, col, row)
  local left = farm.finds and farm.finds.tins
  if not left then return nil end
  for _, t in ipairs(data.tins) do if left[t.id] and onTile(t.spot, col, row) then return t end end
end

-- Is this one of the four tiles of Mum's cellar (or the brambles over it)?
function finds.onCellar(col, row)
  if onTile(data.cellar.spot, col, row) then return true end
  for _, s in ipairs(data.cellar.also) do if onTile(s, col, row) then return true end end
  return false
end

-- Does Mum's cellar stand there now? (Farms from before 2026-12-24 have it on one tile, by the house.)
function finds.dugIn(farm)
  local c = farm.cellar
  return c ~= nil and c.family == true and onTile(data.cellar.spot, c.col, c.row)
end

-- What stands on this tile: "stones", "brambles", "tin" or nil
function finds.at(farm, col, row)
  if not farm.finds then return nil end
  for _, s in ipairs(data.stones.spots) do if onTile(s, col, row) then return "stones" end end
  if not farm.finds.open and finds.onCellar(col, row) then return "brambles" end
  if finds.tinAt(farm, col, row) then return "tin" end
end

-- Are there fresh flowers by the stones?
function finds.flowers(farm)
  local d = farm.finds and farm.finds.flowers
  return d ~= nil and day.number - d < data.stones.lastDays
end

-- Nobody walks through the stones, the brambles or the cellar (called by farm.setTiles)
function finds.setTiles(farm)
  local first = map.regions.farm.first - 1
  for _, s in ipairs(data.stones.spots) do
    map.setPart(s[1], first + s[2], farm.finds and { { 5, 7, 19, 17 } } or nil)
  end
  local solid = farm.finds and (not farm.finds.open or finds.dugIn(farm))
  local function part(s) map.setPart(s[1], first + s[2], solid and { { 0, 0, 24, 22 } } or nil) end
  part(data.cellar.spot)
  for _, s in ipairs(data.cellar.also) do part(s) end
end

-- What A does when the hero faces one. carries(tool ID), energy, cost(name)
function finds.target(farm, col, row, carries, energy, cost)
  local what = finds.at(farm, col, row)
  if not what then return nil end
  local t = { kind = "find", find = what, col = col, row = row }
  if what == "stones" then
    if not farm.finds.read then t.label = data.stones.look
    elseif farm.finds.flowers == day.number then t.note = data.stones.already
    else t.label = day.season().frozen and data.stones.leaveWinter or data.stones.leave end
  elseif what == "tin" then t.label, t.tin = data.tins.label, finds.tinAt(farm, col, row)
  elseif not carries(data.cellar.tool) then t.label, t.look = "Look", true
  elseif energy < cost(data.cellar.cost) then t.note = "I'm too tired. I need a rest in bed"
  else t.label = data.cellar.label end
  return t
end

-- The farm changes (farm.apply): "readStones", "leaveFlowers", "cutBrambles",
-- "openTin" (id) and "cleanTool" (id)
local ACTIONS = { readStones = true, leaveFlowers = true, cutBrambles = true, openTin = true, cleanTool = true }
function finds.isAction(kind) return ACTIONS[kind] end
function finds.can(farm, action)
  local f = farm.finds
  if not f then return false end
  if action.type == "leaveFlowers" then return f.flowers ~= day.number end
  if action.type == "cutBrambles" then return not f.open end
  if action.type == "openTin" then return f.tins ~= nil and f.tins[action.id] == true end
  if action.type == "cleanTool" then return f.rusty ~= nil and f.rusty[action.id] == true end
  return action.type == "readStones"
end

function finds.apply(farm, action)
  local f = farm.finds
  if action.type == "readStones" then f.read = true
  elseif action.type == "leaveFlowers" then f.flowers = day.number
  elseif action.type == "openTin" then f.tins[action.id] = nil
  elseif action.type == "cleanTool" then f.rusty[action.id] = nil
  else
    f.open = true
    if not farm.cellar then
      local s = data.cellar.spot
      local col, row = s[1], map.regions.farm.first + s[2] - 1
      farm.cellar = { col = col, row = row, stock = {}, family = true }
      farm.plotAt(col, row).blocked = true
      for _, a in ipairs(data.cellar.also) do farm.plotAt(a[1], map.regions.farm.first + a[2] - 1).blocked = true end
      require("src.bag").built["base.cellar"] = true      -- so it isn't built a second time
    end
    finds.setTiles(farm)
  end
end

-- The hero walks about the farm: the first time she comes to a part of it,
-- something comes back to her (data/farm_memories.lua). Returns the words, or
-- nil. quiet = nothing else is being said.
local sinceMemory = 0
function finds.memory(farm, col, row, dt, quiet)
  sinceMemory = sinceMemory + dt
  if not farm.finds or not quiet or sinceMemory < memories.gap then return nil end
  row = row - map.regions.farm.first + 1
  farm.finds.thought = farm.finds.thought or {}
  local had = farm.finds.thought
  for _, m in ipairs(memories.list) do
    local a = m.area
    if not had[m.id] and col >= a[1] and row >= a[2] and col <= a[3] and row <= a[4] then
      had[m.id] = true
      -- (nothing to wonder about once she's read the stones or found the cellar)
      if not (m.id == "stones" and farm.finds.read) and not (m.id == "brambles" and farm.finds.open) then
        sinceMemory = 0
        return m.say
      end
    end
  end
end

return finds
