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
  -- Words by ChatGPT (docs/writing/intro.md, 2026-12-13). About 45 seconds;
  -- B skips it. The pause menu can play it again.
  intro = {
    { "black" },
    { "card", "Bramblewick", "Three years after the lights went quiet", 5 },
    -- the old fields, gone back to meadow
    { "look", 26, 24 },
    { "place", 11.5, -4, "down" },
    { "fadeIn", 2, go = true },
    { "pan", 14, 8, 7, go = true },
    { "wait", 1.5 },
    { "say", "The fields have gone wild. Dad would call it a proper rest." },
    { "wait", 1 },
    -- in through the gap in the top fence, down the lane
    { "follow" },
    { "walk", 11.5, 0.5 },
    { "say", "I used to race Dad down this lane. I thought it went on forever." },
    { "walk", 11.5, 3.5 },
    { "say", "Home. I can say the word, at least." },
    { "walk", 13, 6.5 },
    -- a quiet look toward the burnt barn
    { "face", "right" },
    { "wait", 1.2 },
    { "say", "The barn can wait. I'm not ready to look at it." },
    -- round to the farmhouse's front door
    { "walk", 10, 7.6 },
    { "walk", 5.5, 7.6 },
    { "walk", 5.5, 6.6 },
    { "face", "up" },
    { "wait", 0.6 },
    { "say", "The house is still here. So am I. I can start with that." },
    { "wait", 0.5 },
  },
}
