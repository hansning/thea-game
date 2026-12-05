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
}

-- Work out the scale and position for the window's current size.
-- Called at start-up and whenever the window changes size (love.resize).
function screen.fit(windowW, windowH)
  windowW = windowW or love.graphics.getWidth()
  windowH = windowH or love.graphics.getHeight()
  screen.scale = math.min(windowW / screen.W, windowH / screen.H)
  screen.x = math.floor((windowW - screen.W * screen.scale) / 2 + 0.5)
  screen.y = math.floor((windowH - screen.H * screen.scale) / 2 + 0.5)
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
