-- src/minimap.lua: a small map of the county in the top-left corner (Hans,
-- 2026-12-09: "let's add PIP map on the top left"). It shows the land around
-- Thea as the area map does, turned the same way (a diamond), one dot per
-- square: what she has explored in colour, the rest dark fog. She's always
-- in the middle. Outdoors only (not in the house, barn or greenhouse).
-- Off until the player turns it on (data/controls.lua "minimap": click the
-- right stick, or N on a keyboard; Hans, 2026-12-09).
-- Drawn in the HUD's logical 720x720 space, measured from the top-left.
--
-- The picture is worked out again only when Thea steps onto another square
-- of the county or explores more (a few times a second at most), then just
-- drawn: reading 4,096 squares every frame would be too slow for the handheld.

local palette = require("data.palette")
local overworldData = require("data.overworld")
local chunks = require("src.chunks")
local map = require("src.map")

local minimap = {}

local SIZE = 64          -- squares across the little map
local SCALE = 2.2        -- screen pixels per square (before the diamond turn)
local X, Y = 12, 66      -- where its top-left corner sits on screen, under the money
local REFRESH = 0.5      -- seconds between checks for newly explored land

-- the colour of each kind of land, from the palette
local COLOURS = {
  ["~"] = "lake", b = "sand_light", g = "grass", t = "leaf_dark", f = "soil", h = "wheat",
  ["="] = "driftwood", m = "limestone", r = "sprout", k = "fur_grey", w = "cream", N = "leaf_dark",
}
local PLACE = "barn_red"  -- farms, towns and wild areas: a little red mark
local rgb = {}
local function colourOf(ch)
  local c = rgb[ch]
  if not c then
    local r, g, b = palette.get(COLOURS[ch] or PLACE)
    c = { r, g, b }
    rgb[ch] = c
  end
  return c
end

local data, image, built = nil, nil, {}

-- The county square Thea is on: on the area map, where she stands; in a
-- place, the middle of that place's block (the farm, the town...)
local function whereIs(state, overworld, player)
  if state.scene == "overworld" then
    return math.floor(overworld.x / 24) + 1, math.floor(overworld.y / 24) + 1
  end
  local region = map.regionAt(player.feetTile())
  if not region or (map.regions[region] and map.regions[region].indoors) then return nil end
  for id, p in pairs(overworldData.places) do
    if p.region == region or (id == "base.farm" and region == "farm") then
      return p.block.col + math.floor(p.block.w / 2), p.block.row + math.floor(p.block.h / 2)
    end
  end
  return nil
end

local function rebuild(cc, cr)
  if not data then
    data = love.image.newImageData(SIZE, SIZE)
    image = nil
  end
  local half = SIZE / 2
  for y = 0, SIZE - 1 do
    for x = 0, SIZE - 1 do
      local col, row = cc - half + x, cr - half + y
      if chunks.isSeen(col, row) then
        local c = colourOf(chunks.letter(col, row))
        data:setPixel(x, y, c[1], c[2], c[3], 1)
      else
        data:setPixel(x, y, 0, 0, 0, 0)         -- fog: the pale backing shows
      end
    end
  end
  if image then image:replacePixels(data) else
    image = love.graphics.newImage(data)
    image:setFilter("linear", "linear")
  end
end

function minimap.draw(state, overworld, player)
  if not state.showMinimap or state.scene == "title" or state.menu then return end
  local cc, cr = whereIs(state, overworld, player)
  if not cc then return end
  local now = love.timer.getTime()
  if cc ~= built.col or cr ~= built.row or now - (built.at or 0) > REFRESH and chunks.seenCount() ~= built.seen then
    rebuild(cc, cr)
    built.col, built.row, built.at, built.seen = cc, cr, now, chunks.seenCount()
  end
  -- the diamond: SIZE squares turned 45 degrees and squashed to half height,
  -- like the area map
  local side = SIZE * SCALE
  local w = side * math.sqrt(2)
  local cx, cy = X + w / 2, Y + w / 4
  love.graphics.push()
  love.graphics.translate(cx, cy)
  love.graphics.scale(1, 0.5)
  love.graphics.rotate(math.pi / 4)
  -- the fog: a pale cloudy backing, a little bigger than the map, with a thin dark rim so it shows over snow
  love.graphics.setColor(palette.get("bark", 0.8))
  love.graphics.rectangle("fill", -side / 2 - 5, -side / 2 - 5, side + 10, side + 10, 7, 7)
  local fr, fg, fb = require("src.fog").colour()
  love.graphics.setColor(fr, fg, fb)
  love.graphics.rectangle("fill", -side / 2 - 3, -side / 2 - 3, side + 6, side + 6, 6, 6)
  love.graphics.setColor(1, 1, 1, 0.95)
  love.graphics.draw(image, 0, 0, 0, SCALE, SCALE, SIZE / 2, SIZE / 2)
  love.graphics.pop()
  -- Thea, in the middle
  love.graphics.setColor(palette.get("ink"))
  love.graphics.circle("fill", cx, cy, 4)
  love.graphics.setColor(palette.get("cream"))
  love.graphics.circle("fill", cx, cy, 2.5)
end

return minimap
