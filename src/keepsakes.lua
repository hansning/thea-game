-- src/keepsakes.lua: the old things standing around the farm (data/keepsakes.lua):
-- where they are, and that nobody walks through them or digs under them.
local list = require("data.keepsakes")
local map = require("src.map")

local keepsakes = {}

-- Untouched ground: grass, tall grass or meadow, with nothing planted on it
local WILD = { grass = true, fallow = true, meadow = true }
local function free(farm, col, row)
  local p = farm.plotAt(col, row)
  return p and WILD[p.soil] and not p.crop and not p.blocked and not p.decor and not p.cover and (p.height or 0) >= 0
end

-- Is this one there? (not on an older farm where its tiles are in use)
function keepsakes.stands(farm, k)
  if not farm.finds then return false end
  local top = map.regions.farm.first - 1
  for _, t in ipairs(k.tiles) do
    if not free(farm, t[1], top + t[2]) then return false end
  end
  return true
end

local byTile        -- "col,row" -> the thing on it
function keepsakes.at(farm, col, row)
  if not byTile then
    byTile = {}
    for _, k in ipairs(list) do
      for _, t in ipairs(k.tiles) do byTile[t[1] .. "," .. t[2]] = k end
    end
  end
  local k = byTile[col .. "," .. (row - map.regions.farm.first + 1)]
  return k and keepsakes.stands(farm, k) and k or nil
end

-- Which parts of their tiles she can't walk through (called by farm.setTiles)
function keepsakes.setTiles(farm)
  local top = map.regions.farm.first - 1
  for _, k in ipairs(list) do
    if k.solid and keepsakes.stands(farm, k) then
      for i, t in ipairs(k.tiles) do
        if k.solid[i] then map.setPart(t[1], top + t[2], { k.solid[i] }) end
      end
    end
  end
end

-- put(name, col, row) is src/yard_draw.lua's
function keepsakes.draw(farm, put)
  local top = map.regions.farm.first - 1
  for _, k in ipairs(list) do
    if keepsakes.stands(farm, k) then put(k.pose, k.tiles[1][1], top + k.tiles[1][2]) end
  end
end

return keepsakes
