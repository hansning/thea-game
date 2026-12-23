-- src/town_things.lua: draws the barrels, crates, planters and café tables
-- that stand around the village (data/town_things.lua). src/map.lua makes
-- them solid; here each one gets its spot on the ground and its picture.
local iso = require("src.iso")
local map = require("src.map")
local sprites = require("src.sprites")
local data = require("data.town_things")

local things = {}

-- add = world_draw's list of still things: add(world x, world y, draw, still)
-- seen(sx, sy) = is that point on screen?
function things.add(add, seen)
  for _, t in ipairs(map.townThings) do
    local fx, fy = iso.point(t.x2, t.y2)               -- its front corner, on screen
    fy = fy - iso.liftAt(t.x, t.y)
    if seen(fx, fy) then
      add(t.x, t.y, function()
        love.graphics.setColor(1, 1, 1)
        sprites.drawPainted(t.kind.sheet, t.kind.pose, 0, fx, fy + 1, t.flip)
      end, true)
    end
  end
end

return things
