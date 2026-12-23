-- src/screen.lua: the size of the game's picture, in one place.
--
-- The game always draws as if the screen were 720x720 (the R36 Max). That
-- is the "logical" size, and the HUD and menus use screen.W and screen.H
-- for it. If the real window is a different size (another handheld, a PC
-- window, a phone), screen.begin() scales the picture to fit. On a wide
-- window the picture gets wider and the HUD and menus stay in the middle
-- square; on a tall one there are dark bars above and below
-- ("letterboxing"). On the R36 Max the window is exactly 720x720, so the
-- scale is 1 and nothing changes.

local screen = {
  W = 720,       -- logical width: what the game draws to (wider on a wide screen)
  H = 720,       -- logical height
  scale = 1,     -- logical pixels -> real window pixels
  x = 0, y = 0,  -- where the picture's top-left corner sits in the window
  bars = {},
  area = { x = 0, y = 0, w = 720, h = 720 },   -- the part of the window we may use (the phone's safe area)
}

-- Work out the scale and position for the window's current size.
-- Called at start-up and whenever the window changes size (love.resize).
-- wide = true: on a window wider than it is tall, the picture gets wider too
-- (screen.W grows, screen.H stays 720), so the world fills the whole screen
-- instead of a square with bars beside it. Extra-wide windows stop at
-- MAX_WIDE and get thin bars: the ground pictures (world_draw.lua) can't
-- cover more than about the widest phone.
local MAX_WIDE = 20 / 9     -- widest picture shape, width / height
function screen.fit(windowW, windowH, safeArea, wide)
  windowW = windowW or love.graphics.getWidth()
  windowH = windowH or love.graphics.getHeight()
  screen.area = safeArea or { x = 0, y = 0, w = windowW, h = windowH }
  local area = screen.area
  screen.W = screen.H
  if wide and area.w > area.h then
    screen.W = math.floor(screen.H * math.min(area.w / area.h, MAX_WIDE) + 0.5)
  end
  screen.scale = math.min(area.w / screen.W, area.h / screen.H)
  screen.x = area.x + math.floor((area.w - screen.W * screen.scale) / 2 + 0.5)
  screen.y = area.y + math.floor((area.h - screen.H * screen.scale) / 2 + 0.5)

  local right = screen.x + screen.W * screen.scale
  local bottom = screen.y + screen.H * screen.scale
  screen.bars = {}
  local function addBar(x, y, w, h)
    if w >= 1 and h >= 1 then table.insert(screen.bars, { x = x, y = y, w = w, h = h }) end
  end
  addBar(area.x, area.y, screen.x - area.x, area.h)
  addBar(right, area.y, area.x + area.w - right, area.h)
  addBar(area.x, area.y, area.w, screen.y - area.y)
  addBar(area.x, bottom, area.w, area.y + area.h - bottom)
end

-- Convert a real window point to the 720x720 picture, or nil in a bar.
function screen.toLogical(x, y)
  local logicalX, logicalY = (x - screen.x) / screen.scale, (y - screen.y) / screen.scale
  if logicalX < 0 or logicalY < 0 or logicalX >= screen.W or logicalY >= screen.H then return nil end
  return logicalX, logicalY
end

-- Start drawing the 720x720 picture: everything drawn until screen.finish()
-- uses logical coordinates.
function screen.begin()
  love.graphics.push()
  love.graphics.translate(screen.x, screen.y)
  love.graphics.scale(screen.scale)
end

function screen.finish()
  love.graphics.pop()
end

-- On a wide screen the HUD and menus still draw in a 720x720 square in the
-- middle, exactly as on the R36. Between these two calls screen.W is 720
-- and (0, 0) is that square's top-left corner. On a square screen they do nothing.
local fullW
function screen.beginSquare()
  fullW = screen.W
  love.graphics.push()
  love.graphics.translate(math.floor((fullW - screen.H) / 2), 0)
  screen.W = screen.H
end

function screen.endSquare()
  love.graphics.pop()
  screen.W = fullW
end

-- Where the middle 720x720 square is in the real window: x, and its width
function screen.squareInWindow()
  local w = screen.H * screen.scale
  return screen.x + (screen.W * screen.scale - w) / 2, w
end

-- Only let drawing show inside a box (x, y, w, h in the coordinates being
-- drawn in right now), for lists and pages that scroll. screen.clip() with
-- nothing turns it off again. (LÖVE's scissor works in real window pixels,
-- so the box's corners are turned into window pixels first.)
function screen.clip(x, y, w, h)
  if not x then love.graphics.setScissor() return end
  local x1, y1 = love.graphics.transformPoint(x, y)
  local x2, y2 = love.graphics.transformPoint(x + w, y + h)
  love.graphics.setScissor(math.floor(x1), math.floor(y1),
    math.max(0, math.ceil(x2 - x1)), math.max(0, math.ceil(y2 - y1)))
end

return screen
