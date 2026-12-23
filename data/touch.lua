-- data/touch.lua: the on-screen buttons for phones and tablets.
--
-- Only used when the game runs on a touch screen (src/touch.lua). The R36
-- Max never shows them.
--
-- Each button sits in one of four corner groups of the window:
--   corner = "leftBottom", "rightBottom", "leftTop" or "rightTop"
-- and a spot in that group's little grid:
--   col = 0 is the cell nearest the window's side edge, counting inward
--   row = 0 is the cell nearest the top or bottom edge, counting toward the middle
-- On a phone held sideways the square game sits in the middle and the
-- groups go in the spare bars on its left and right, so the busy buttons
-- (bottom corners) are under the thumbs.
-- big = true makes a button a bit larger (the A button).

local buttons = {
  buttonSize = 60,     -- in window pixels (on a phone: about the size of a thumb tip)
  bigSize = 76,
  gap = 8,             -- space between buttons
  margin = 12,         -- space from the window's edge

  holdTime = 0.3,      -- seconds a finger stays down before a tap becomes a hold
  -- Holding: how far the finger is from Thea (in 720x720 picture pixels) and how
  -- long it stays down decide how fast she goes (touch.runFor).
  walkWithin = 90,     -- closer than this she always walks
  runBeyond = 270,     -- further than this she runs flat out at once
  runBuildTime = 1.5,  -- between the two, seconds of holding until the run is fully built up...
  runBuild = 3,        -- ...by this much (3 = four times the run it started with, at most flat out)
  flashTime = 0.45,    -- how long the tapped spot glows

  game = {
    -- right thumb: the two main buttons
    { label = "A", job = "use", corner = "rightBottom", col = 0, row = 0, big = true },
    { label = "B", job = "sweep", corner = "rightBottom", col = 1, row = 0 },
    { label = "Bag", job = "menu", corner = "rightBottom", col = 0, row = 1 },
    -- left thumb: tools
    { label = "Tool <", job = "prevTool", corner = "leftBottom", col = 0, row = 0 },
    { label = "Tool >", job = "nextTool", corner = "leftBottom", col = 1, row = 0 },
    -- used less often: out of the way at the top
    { label = "Journal", job = "journal", corner = "leftTop", col = 0, row = 0 },
    { label = "Pause", job = "pause", corner = "leftTop", col = 1, row = 0 },
    { label = "Speed", job = "speed", corner = "rightTop", col = 0, row = 0 },
    { label = "Zoom", job = "zoom", corner = "rightTop", col = 0, row = 1 },
  },
  menu = {
    -- left thumb: a cross of arrows
    { label = "Up", job = "up", corner = "leftBottom", col = 1, row = 2 },
    { label = "Left", job = "left", corner = "leftBottom", col = 0, row = 1 },
    { label = "Right", job = "right", corner = "leftBottom", col = 2, row = 1 },
    { label = "Down", job = "down", corner = "leftBottom", col = 1, row = 0 },
    -- right thumb: A and B, with the page buttons above them
    { label = "A", job = "confirm", corner = "rightBottom", col = 0, row = 0, big = true },
    { label = "B", job = "back", corner = "rightBottom", col = 1, row = 0 },
    { label = "R", job = "nextPage", corner = "rightBottom", col = 0, row = 1 },
    { label = "L", job = "prevPage", corner = "rightBottom", col = 1, row = 1 },
  },
}

-- Testing mode (data/testing.lua): a button that steps through the speed
-- tests (data/perf.lua), beside Speed at the top right. (The sprite browser
-- is in the pause menu.)
if require("data.testing").on then
  table.insert(buttons.game, { label = "Test", job = "fps", corner = "rightTop", col = 1, row = 0 })
end

return buttons
