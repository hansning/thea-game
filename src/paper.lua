-- src/paper.lua: the watercolour-on-paper finish (data/look.lua).
--
-- Drawn once a frame over the finished world picture, before the HUD, in
-- three cheap layers: a warm cream veil, paper grain (one tiled, mostly
-- see-through picture) and misty edges. No shader, so it works the same on
-- the handheld, phones and the browser. The speed test can switch it off
-- (data/perf.lua "no paper look").

local look = require("data.look")
local palette = require("data.palette")
local sprites = require("src.sprites")
local perf = require("data.perf")

local paper = {}

local quad, quadW, quadH   -- the tiled paper quad, remade if the screen size changes

-- Draw over the rectangle (x, y, w, h) in logical pixels. cave = underground:
-- hardly any pale veil and no misty edges, so the dark stays dark.
-- haze = a place's own share of the veil and mist (1 or nil = the usual).
function paper.draw(x, y, w, h, cave, haze)
  if not look.on or perf.off.paper or not sprites.paperImage then return end
  local g = love.graphics
  local r0, g0, b0, a0 = g.getColor()

  -- 1 + 2. cream veil, warmed a little toward gold (data/look.lua tint)
  if look.wash > 0 then
    local r, gg, b = palette.get(look.washColour)
    g.setColor(r * look.tint[1], gg * look.tint[2], b * look.tint[3], look.wash * (cave and 0.35 or haze or 1))
    g.rectangle("fill", x, y, w, h)
  end

  -- 3. paper grain and blotches: a see-through warm brown, tiled. Drawn the
  -- ordinary way (no "multiply"), so it needs no blend switch.
  local img = sprites.paperImage
  local s = look.paperSize / img:getWidth()
  if quadW ~= w or quadH ~= h then
    quad = g.newQuad(0, 0, w / s, h / s, img:getWidth(), img:getHeight())
    quadW, quadH = w, h
  end
  g.setColor(1, 1, 1, look.grain)
  g.draw(img, quad, x, y, 0, s, s)

  -- 4. misty edges
  if look.edge > 0 and not cave and sprites.paperEdgeImage then
    local e = sprites.paperEdgeImage
    -- (on a wide phone screen the mist hugs the middle square's sides too
    -- little to matter, so it simply stretches over the whole view)
    g.setColor(palette.get(look.edgeColour, look.edge * (haze or 1)))
    g.draw(e, x, y, 0, w / e:getWidth(), h / e:getHeight())
  end

  g.setColor(r0, g0, b0, a0)
end

return paper
