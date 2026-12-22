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

-- Which way to walk on the grid so she goes the way the D-pad points on
-- screen (Hans, 2026-12-22: "down is down, and up is up"). It's an eighth of
-- a turn: Up walks straight up the screen, across the corners of the tiles,
-- and Up + Right walks along a row of tiles.
local TURN = math.sqrt(0.5)
local ALONG_ROW = 0.2      -- a stick pushed nearly along a row goes exactly along it
function iso.walkDirection(sx, sy)
  local x, y = (sx + sy) * TURN, (sy - sx) * TURN
  if math.abs(x) < math.abs(y) * ALONG_ROW then x = 0
  elseif math.abs(y) < math.abs(x) * ALONG_ROW then y = 0 end
  return x, y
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

-- Canvas pixels per world unit (main.lua sets it: 2 since the painted world).
-- Moving things are placed to the nearest canvas pixel, not the nearest
-- whole unit: whole units are two pixels, and stepping two at a time made
-- Thea and the scrolling ground judder against each other (Hans, 2026-12-09).
iso.res = 1
function iso.snap(v) return math.floor(v * iso.res + 0.5) / iso.res end

-- Like standAt, for something that moves smoothly (Thea): drawFn draws it
-- with its feet at the exact world point (footX, footY), unrounded; it lands
-- on the nearest canvas pixel to where that point is on screen.
function iso.standSmooth(footX, footY, drawFn)
  local sx, sy = iso.point(footX, footY)
  sy = sy - iso.liftAt(footX, footY)
  love.graphics.push()
  love.graphics.translate(iso.snap(sx) - footX, iso.snap(sy) - footY)
  drawFn()
  love.graphics.pop()
end

return iso
