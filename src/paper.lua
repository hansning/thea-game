-- src/paper.lua: the watercolour-on-paper finish (data/look.lua).
--
-- Drawn once a frame over the finished world picture, before the HUD, in
-- four cheap layers: a cream veil, a warm tint with paper grain (one tiled
-- picture, multiplied), and misty edges. No shader, so it works the same on
-- the handheld, phones and the browser. The speed test can switch it off
-- (data/perf.lua "no paper look").

local look = require("data.look")
local palette = require("data.palette")
local sprites = require("src.sprites")
local perf = require("data.perf")

local paper = {}

local quad, quadW, quadH   -- the tiled paper quad, remade if the screen size changes

-- Draw over the rectangle (x, y, w, h) in logical pixels.
function paper.draw(x, y, w, h)
  if not look.on or perf.off.paper or not sprites.paperImage then return end
  local g = love.graphics
  local r0, g0, b0, a0 = g.getColor()

  -- 1. cream veil
  if look.wash > 0 then
    g.setColor(palette.get(look.washColour, look.wash))
    g.rectangle("fill", x, y, w, h)
  end

  -- 2 + 3. warm tint and paper grain, multiplied (white = no change)
  local img = sprites.paperImage
  local s = look.paperSize / img:getWidth()
  if quadW ~= w or quadH ~= h then
    quad = g.newQuad(0, 0, w / s, h / s, img:getWidth(), img:getHeight())
    quadW, quadH = w, h
  end
  g.setBlendMode("multiply", "premultiplied")
  g.setColor(look.tint[1], look.tint[2], look.tint[3], 1)
  g.draw(img, quad, x, y, 0, s, s)
  g.setBlendMode("alpha")

  -- 4. misty edges
  if look.edge > 0 and sprites.paperEdgeImage then
    local e = sprites.paperEdgeImage
    -- (on a wide phone screen the mist hugs the middle square's sides too
    -- little to matter, so it simply stretches over the whole view)
    g.setColor(palette.get(look.edgeColour, look.edge))
    g.draw(e, x, y, 0, w / e:getWidth(), h / e:getHeight())
  end

  g.setColor(r0, g0, b0, a0)
end

return paper
