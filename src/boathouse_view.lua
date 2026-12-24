-- The boathouse seen from outside (Hans 2026-12-23: "the real canoe isn't
-- shown, so we'll need to fix that, along with posts"). The painting has its
-- own little boat painted in the big doorway; when the canoe is home in its
-- slip, that's painted over with dark water and the real canoe is drawn in
-- the doorway instead, cut to the doorway's shape. And it gets stilts, like
-- its room (world_draw: the room floor).
local map = require("src.map")
local iso = require("src.iso")
local palette = require("data.palette")

local view = {}
local T = map.TILE

-- In the painting's own pixels (assets/sprites/painted/buildings/g_boathouse.png,
-- before it's mirrored): the doorway's inside
local DOORWAY = { 300, 205, 376, 325 }
-- where the canoe floats in it: the middle of the doorway, on the water
local MOORING = { 342, 300 }

local function isBoathouse(name) return name and name:find("^g_boathouse") ~= nil end

-- the canoe, if it's at home in the boathouse (not out on the bay or rowed)
local function canoeAtHome()
  local boat = require("src.boat")
  if boat.aboard or not boat.x then return nil end
  local region = map.regionAt(map.tileOf(boat.x, boat.y))
  if region ~= "in_boathouse" then return nil end
  return boat, region
end

-- Stilts under the painting, in its own pixels: where each post meets the
-- wooden sill along the bottom of the walls (tools/fix_boathouse.py draws the
-- sill): two under the long side, one under the front corner, one under the
-- doorway's far post
local STILTS = { { 150, 292 }, { 205, 317 }, { 270, 347 }, { 386, 298 } }
local LEG = 24                  -- from the sill down to the water
local function stilts(transform)
  love.graphics.push()
  love.graphics.applyTransform(transform)
  for _, p in ipairs(STILTS) do
    local x, y = p[1], p[2]
    -- its reflection, then the round post: dark on its shaded side, a pale
    -- stripe where the light catches it, an ink outline
    love.graphics.setColor(palette.get("ink", 0.25))
    love.graphics.rectangle("fill", x - 5, y + LEG, 10, 10)
    love.graphics.setColor(palette.get("fence_dark"))
    love.graphics.rectangle("fill", x - 5, y - 10, 10, LEG + 10)   -- (its top tucked under the sill)
    love.graphics.setColor(palette.get("driftwood"))
    love.graphics.rectangle("fill", x - 2, y - 10, 3, LEG + 10)
    love.graphics.setColor(palette.get("ink", 0.8))
    love.graphics.setLineWidth(1.5)
    love.graphics.line(x - 5, y - 10, x - 5, y + LEG)
    love.graphics.line(x + 5, y - 10, x + 5, y + LEG)
    love.graphics.setColor(palette.get("cream", 0.6))   -- a ring where it meets the water
    love.graphics.ellipse("line", x, y + LEG, 9, 3)
    love.graphics.setLineWidth(1)
  end
  love.graphics.pop()
end

-- Before the painting: its stilts, so the wall covers their tops
function view.before(name, transform)
  if not isBoathouse(name) then return end
  local stills = require("src.stills")
  if stills.listening then stills.refuse() end
  stilts(transform)
  love.graphics.setColor(1, 1, 1)
end

-- Where the room's stilts stand, in the room's world points (shared with the
-- room's own floor drawing, so inside and outside match)
function view.posts(h)
  local list, fy, row = {}, (h.last - 1) * T + 6, h.last
  list[1] = { 21, fy - 6 }                          -- (the left wall's front end)
  for col = 2, h.cols do
    if map.letter(col, row) == "W" then
      list[#list + 1] = { (col - 1) * T, fy }
      if map.letter(col + 1, row) ~= "W" then list[#list + 1] = { col * T, fy } end
    end
  end
  return list
end

-- After the painting: the real canoe in the doorway
function view.after(name, image, transform)
  if not isBoathouse(name) then return end
  local stills = require("src.stills")
  if stills.listening then stills.refuse() end
  local boat, region = canoeAtHome()
  if not boat then return end
  -- the doorway, as a box on the canvas (scissors ignore transforms)
  local l, t, rr, b = math.huge, math.huge, -math.huge, -math.huge
  for i = 0, 3 do
    local ax = i % 2 == 0 and DOORWAY[1] or DOORWAY[3]
    local ay = i < 2 and DOORWAY[2] or DOORWAY[4]
    local x, y = love.graphics.transformPoint(transform:transformPoint(ax, ay))
    l, t, rr, b = math.min(l, x), math.min(t, y), math.max(rr, x), math.max(b, y)
  end
  local sx, sy, sw, sh = love.graphics.getScissor()
  love.graphics.intersectScissor(math.floor(l), math.floor(t), math.ceil(rr - l), math.ceil(b - t))
  -- the real canoe, a little in the shade of the roof, moored in the doorway
  local mx, my = transform:transformPoint(MOORING[1], MOORING[2])
  love.graphics.setColor(0.75, 0.75, 0.75)
  love.graphics.push()
  love.graphics.translate(math.floor(mx + 0.5), math.floor(my + 0.5))
  boat.draw(0, 0, boat.facing)
  love.graphics.pop()
  if sx then love.graphics.setScissor(sx, sy, sw, sh) else love.graphics.setScissor() end
  love.graphics.setColor(1, 1, 1)
end

return view
