-- src/clutter.lua: the junk lying about a new farm (data/clutter.lua): where
-- each piece is. Which ones are gone is kept in farm.cleared (src/farm.lua),
-- because clearing one changes the farm.

local kinds = require("data.clutter")
local map = require("src.map")

local clutter = { list = {}, byId = {} }
local byTile = {}
local function key(col, row) return row * 4096 + col end

-- Nothing else within a tile, so junk never makes a wall
local function roomy(col, row)
  for r = row - 1, row + 1 do
    for c = col - 1, col + 1 do
      if byTile[key(c, r)] or map.repairAt(c, r) then return false end
    end
  end
  return true
end

-- Scatter it over the wild grass. The spots come from a fixed sum, not a
-- random roll, so every new farm (and both players) gets the same ones.
function clutter.scatter(plotAt)
  clutter.list, clutter.byId, byTile = {}, {}, {}
  local farm = map.regions.farm
  local n = 7
  local function nextNumber(limit)
    n = (n * 1103 + 12347) % 1000003
    return n % limit
  end
  for _, def in ipairs(kinds) do
    for i = 1, def.count do
      for _ = 1, 200 do
        -- (round the old yard only: columns 3 to 57, rows 3 to 42. The numbers must
        -- stay the same, or the junk on farms already saved would jump about)
        local col, row = 3 + nextNumber(55), farm.first + 2 + nextNumber(40)
        local plot = plotAt(col, row)
        if plot and not plot.field and plot.height >= 0 and roomy(col, row)
           -- (rubble only out in the tall grass, never in the way on the lawn)
           and not (def.solid and map.letter(col, row) ~= "m") then
          local c = { id = def.kind .. "_" .. i, def = def, col = col, row = row }
          clutter.list[#clutter.list + 1] = c
          clutter.byId[c.id], byTile[key(col, row)] = c, c
          break
        end
      end
    end
  end
end

-- The piece that started on this tile, cleared or not (farm.clutterAt knows)
function clutter.startedAt(col, row) return byTile[key(col, row)] end

return clutter
