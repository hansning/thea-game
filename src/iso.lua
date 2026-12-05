-- src/iso.lua: turns flat farm positions into the isometric (2.5D) view.
--
-- The game still thinks of the farm as a flat grid seen from above: every
-- rule, every save and every "world" position (in pixels, 24 per tile) stays
-- the same. Only drawing changes. Each 24x24 square tile is drawn as a
-- diamond 32 pixels wide and 16 tall, as if we're looking at the farm from
-- a corner, a little above it:
--
--      world x grows toward the bottom right of the screen
--      world y grows toward the bottom left of the screen
--
-- Three kinds of position, kept apart:
--   grid:   column and row of a tile (1, 2, 3...)
--   world:  pixels on the flat farm (column 1 = 0 to 24)
--   screen: where it's drawn. Only drawing code asks iso for these.

local iso = {}

local K_X = 16 / 24   -- half a diamond's width, per world pixel
local K_Y = 8 / 24    -- half a diamond's height, per world pixel

-- Where a world point lands on screen (before the camera moves it)
function iso.point(x, y)
  return (x - y) * K_X, (x + y) * K_Y
end

-- The way back: which world point is under a screen point
function iso.toWorld(sx, sy)
  local a, b = sx / K_X, sy / K_Y     -- a = x - y, b = x + y
  return (a + b) / 2, (b - a) / 2
end

-- How far "in front" a world point is. Things further in front are drawn
-- later, on top of things behind them.
function iso.depth(x, y)
  return x + y
end

-- Draw something flat on the ground (wet patches, the cursor...) with the
-- usual world-position code: this squashes and turns it into the diamond view.
local flat   -- made the first time it's needed
function iso.flat(fn)
  if not flat then
    flat = love.math.newTransform()
    flat:setMatrix(K_X, -K_X, 0, 0,
                   K_Y,  K_Y, 0, 0,
                   0,    0,   1, 0,
                   0,    0,   0, 1)
  end
  love.graphics.push()
  love.graphics.applyTransform(flat)
  fn()
  love.graphics.pop()
end

-- How many screen pixels the ground is lifted at a world point (raised
-- ground). src/world_draw.lua fills this in; it's 0 until then.
function iso.liftAt(x, y) return 0 end

-- Draw something that stands up (Thea, a tree, the well). drawFn draws it
-- the old way, with its feet at (footX, footY). It's moved so those feet
-- stand on world point (worldX, worldY), which defaults to the feet.
function iso.standAt(footX, footY, drawFn, worldX, worldY)
  local wx, wy = worldX or footX, worldY or footY
  local sx, sy = iso.point(wx, wy)
  sy = sy - iso.liftAt(wx, wy)      -- standing on raised ground
  love.graphics.push()
  love.graphics.translate(math.floor(sx - footX + 0.5), math.floor(sy - footY + 0.5))
  drawFn()
  love.graphics.pop()
end

return iso
