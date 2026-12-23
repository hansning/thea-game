-- src/shore_painting.lua: a place's shore as one big painting (Hans, 2026-12-23:
-- "how do we get it to the point where it looks like the mockups?"). Broad steps
-- of stone, wet edge, clear shallows. Made by tools/paint_shore.py from the
-- place's map letters; places with shorePainting in data/places.lua have one.
-- It's laid over the tiles while the cached ground squares are painted, so it
-- costs nothing per frame. Only the painting of the place Thea is in is kept.
local map = require("src.map")
local iso = require("src.iso")
local sprites = require("src.sprites")
local day = require("src.day")

local painting = {}
local current, pieces, foam      -- the painting that's loaded, and its parts

-- Has this place a shore painting to show now? (Winter has one of its own, with
-- snow and ice; a place without that shows its tiles in winter.)
function painting.has(here)
  if not here.shorePainting then return false end
  local name = here.shorePainting
  if day.season().key == "winter" then
    if not here.shoreWinter then return false end
    name = name .. "_winter"
  end
  if current ~= name then
    current, pieces, foam = name, nil, nil
    local data = require("data.shore_" .. name)
    local images = sprites.shorePieces(name, data.pieces)
    if images then pieces, foam = images, data.foam end
  end
  return pieces ~= nil
end

-- Lay it on the ground. x, y, size = the part of the screen world being painted.
function painting.draw(here, x, y, size)
  if not painting.has(here) then return end
  local ox, oy = iso.point(0, (here.first - 1) * map.TILE)       -- the place's own corner
  love.graphics.setColor(1, 1, 1)
  for _, p in ipairs(pieces) do
    local px, py, w, h = ox + p.x, oy + p.y, p.image:getWidth() / 2, p.image:getHeight() / 2
    if px < x + size and px + w > x and py < y + size and py + h > y then
      love.graphics.draw(p.image, px, py, 0, 0.5, 0.5)           -- (painted at twice the size)
    end
  end
end

-- Where its foam lies: { x, y, dx, dy, east }, counted from the place's corner
function painting.foam() return foam end

return painting
