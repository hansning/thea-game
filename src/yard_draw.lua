-- src/yard_draw.lua: the run-down farm's junk, old pump and cold frames.
-- Simple boxes until there are paintings (like the bee hotel). Each kind is
-- baked into one picture at tile (0, 0) and shown wherever it's needed, so a
-- piece costs one drawing call.
-- add, box, bake and vis come from src/world_draw.lua.

local farm = require("src.farm")
local map = require("src.map")
local iso = require("src.iso")
local clutter = require("src.clutter")
local T = map.TILE

local shapes        -- made once, the first time the farm is drawn
local function makeShapes(box)
  shapes = {
    board = function()
      box(3, 14, 21, 17, 2, 0, "driftwood", "fence", "fence_dark")
      box(6, 6, 9, 20, 2, 1, "fence_light", "fence", "fence_dark")
    end,
    tin = function()
      box(9, 9, 15, 15, 7, 0, "driftwood", "carrot_dark", "bark")
      box(10, 10, 14, 14, 1, 6, "bark", "bark", "ink")
    end,
    rubble = function()
      box(4, 5, 13, 12, 8, 0, "limestone", "driftwood", "bark")
      box(12, 8, 20, 17, 6, 0, "sand_light", "limestone", "driftwood")
      box(5, 13, 13, 20, 5, 0, "limestone", "driftwood", "bark")
      box(9, 9, 15, 14, 5, 7, "sand_light", "limestone", "driftwood")
    end,
    pump_broken = function()
      box(6, 6, 18, 18, 3, 0, "limestone", "driftwood", "bark")
      box(10, 10, 14, 14, 18, 3, "carrot_dark", "carrot_dark", "soil_dark")
      box(8, 14, 16, 16, 2, 3, "carrot_dark", "soil", "soil_dark")               -- its handle, fallen off
    end,
    pump_mended = function()
      box(6, 6, 18, 18, 3, 0, "sand_light", "limestone", "driftwood")
      box(10, 10, 14, 14, 18, 3, "leaf", "leaf", "leaf_dark")
      box(14, 11, 18, 13, 2, 14, "leaf", "leaf", "leaf_dark")                    -- the spout
      box(11, 14, 13, 21, 2, 19, "fence_light", "fence", "fence_dark")           -- the handle
      box(9, 9, 15, 15, 2, 21, "leaf", "leaf", "leaf_dark")
    end,
    -- a low wooden rim round the tile; the crop stands inside
    cold_frame_broken = function()
      box(1, 1, 23, 3, 6, 0, "driftwood", "bark", "ink")
      box(1, 3, 3, 23, 5, 0, "driftwood", "bark", "ink")
      box(6, 9, 20, 11, 1, 0, "driftwood", "bark", "ink")
      box(8, 14, 13, 18, 1, 0, "lake_light", "lake", "lake_dark")                -- a pane in the weeds
      box(21, 8, 23, 23, 3, 0, "driftwood", "bark", "ink")
    end,
    cold_frame_mended = function()
      box(1, 1, 23, 2, 14, 0, "sky", "lake_light", "lake")                       -- the glass lid, propped open
      box(1, 1, 23, 3, 7, 0, "fence_light", "fence", "fence_dark")
      box(1, 3, 3, 23, 6, 0, "fence_light", "fence", "fence_dark")
      box(21, 3, 23, 23, 6, 0, "fence_light", "fence", "fence_dark")
      box(3, 21, 21, 23, 4, 0, "fence_light", "fence", "fence_dark")
    end,
  }

end

return function(add, box, bake, vis, liftOf)
  if not shapes then makeShapes(box) end
  -- behind = sorted at the tile's back corner, so a crop on it is drawn on top
  local function put(name, col, row, behind)
    local across, down = (col - row) * 16, (col + row - 1) * 8       -- its middle on screen
    if across < vis.x0 or across > vis.x1 or down < vis.y0 or down > vis.y1 then return end
    local wx, wy = (col - 0.5) * T, (row - 0.5) * T
    if behind then wx, wy = wx - 6, wy - 6 end
    add(wx, wy, function()
      local sx, sy = iso.point((col - 1) * T, (row - 1) * T)
      love.graphics.push()
      love.graphics.translate(math.floor(sx + 0.5), math.floor(sy - liftOf(col, row) + 0.5))
      bake("yard:" .. name, 1, 0, 0, T, T, 26, 1, shapes[name])
      love.graphics.pop()
    end)
  end

  for _, c in ipairs(clutter.list) do
    if not farm.cleared[c.id] then put(c.def.kind, c.col, c.row) end
  end
  for _, rep in ipairs(map.repairs) do
    if rep.kind == "pump" or rep.kind == "cold_frame" then
      put(rep.kind .. (map.isMended(rep.id) and "_mended" or "_broken"), rep.tiles[1][1],
        map.regions.farm.first + rep.tiles[1][2] - 1, rep.kind == "cold_frame")
    end
  end
end
