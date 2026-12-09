-- src/screen.lua: the size of the game's picture, in one place.
--
-- The game always draws as if the screen were 720x720 (the R36 Max). That
-- is the "logical" size, and the HUD and menus use screen.W and screen.H
-- for it. If the real window is a different size or shape (a PC window
-- someone resized, a phone one day), screen.begin() scales that 720x720
-- picture to fit and centres it, with dark bars on the spare sides
-- ("letterboxing"). On the R36 Max the window is exactly 720x720, so the
-- scale is 1 and nothing changes.

local screen = {
  W = 720,       -- logical width: what the game draws to
  H = 720,       -- logical height
  scale = 1,     -- logical pixels -> real window pixels
  x = 0, y = 0,  -- where the picture's top-left corner sits in the window
  bars = {},
  area = { x = 0, y = 0, w = 720, h = 720 },   -- the part of the window we may use (the phone's safe area)
}

-- Work out the scale and position for the window's current size.
-- Called at start-up and whenever the window changes size (love.resize).
function screen.fit(windowW, windowH, safeArea)
  windowW = windowW or love.graphics.getWidth()
  windowH = windowH or love.graphics.getHeight()
  screen.area = safeArea or { x = 0, y = 0, w = windowW, h = windowH }
  local area = screen.area
  screen.scale = math.min(area.w / screen.W, area.h / screen.H)
  screen.x = area.x + math.floor((area.w - screen.W * screen.scale) / 2 + 0.5)
  screen.y = area.y + math.floor((area.h - screen.H * screen.scale) / 2 + 0.5)

  local right = screen.x + screen.W * screen.scale
  local bottom = screen.y + screen.H * screen.scale
  screen.bars = {}
  local function addBar(x, y, w, h)
    if w > 0 and h > 0 then table.insert(screen.bars, { x = x, y = y, w = w, h = h }) end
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

return screen
