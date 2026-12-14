-- data/cutscenes.lua: little scenes that play in the game itself, with the
-- real farm and the real Thea (src/cutscene.lua plays them).
--
-- A scene is a list of steps, done one after another. Places are counted in
-- tiles from the farm's top-left corner (col 1, row 1), like the Tiled map;
-- rows above 1 are the lane outside the gap in the top fence.
--
--   { "black" }                      the screen starts dark
--   { "card", "Big words", "small words", seconds }   words on the dark screen
--   { "look", col, row }             the camera jumps there
--   { "fadeIn", seconds }            the dark lifts
--   { "fadeOut", seconds }           and comes back
--   { "pan", col, row, seconds }     the camera glides there (eased)
--   { "follow" }                     the camera follows Thea again
--   { "place", col, row, facing }    Thea stands there
--   { "walk", col, row }             Thea walks there at her normal speed
--   { "face", "up" / "down" / "left" / "right" }
--   { "say", "words" }               a speech box (A hurries it on)
--   { "wait", seconds }
--
-- Add  go = true  to a step to start the next one at the same time (the
-- camera can pan while a line of words is showing).
-- {name} in the words becomes the hero's name (Thea or Theo).

return {
  -- The intro (Hans, 2026-12-14): a new game opens with Thea coming home.
  -- About 45 seconds; B skips it. The pause menu can play it again.
  intro = {
    { "black" },
    { "card", "Harrowmere", "Three springs after the lights went out", 4 },
    -- the old fields, gone back to meadow
    { "look", 26, 24 },
    { "place", 11.5, -4, "down" },
    { "fadeIn", 2, go = true },
    { "pan", 14, 8, 7, go = true },
    { "wait", 1.5 },
    { "say", "Nobody's mowed in three years. Dad's fields have gone right back to meadow." },
    { "wait", 1.5 },
    -- in through the gap in the top fence, down the lane
    { "follow" },
    { "walk", 11.5, 3.5 },
    { "say", "Mum and Dad's farm. I'm home." },
    { "walk", 13, 6.5 },
    { "face", "right" },
    { "wait", 0.8 },
    { "say", "The old barn..." },
    { "say", "I'm not ready to look at that yet." },
    -- round to the farmhouse's front door
    { "walk", 10, 7.6 },
    { "walk", 5.5, 7.6 },
    { "walk", 5.5, 6.6 },
    { "face", "up" },
    { "wait", 0.6 },
    { "say", "One small thing at a time. Let's see what's inside." },
    { "wait", 0.5 },
  },
}
