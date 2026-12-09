-- data/building_base.lua: where each of Gemini's building paintings meets the
-- ground, measured by hand (Claude, 2026-12-08) in the packed pictures'
-- own pixels: the left, front and right corners of the walls' base (porches,
-- eaves and docks stick out past them, as they should).
--   base = { left x, left y, front x, front y, right x, right y }
--   mirrored = true: the painting faces the other way from its summer
--     version (the snowy general store), so it's drawn flipped to match
-- Gemini didn't draw every building at the game's exact angle (the general
-- store and the barn have a flatter left wall). src/world_draw.lua
-- drawBuildingArt stretches and shears each picture (walls stay upright) so
-- its base corners land on the building's footprint diamond.
-- The best footprint for each (columns x rows, so the picture isn't
-- squeezed) is in the "shape" note: left-wall length : right-wall length.
return {
  farmhouse            = { base = { 85, 210, 260, 297, 382, 236 } },   -- shape 7 x 5
  farmhouse_winter     = { base = { 85, 199, 260, 286, 387, 223 } },
  general_store        = { base = { 86, 270, 252, 301, 387, 232 } },   -- shape 6 x 5
  general_store_winter = { base = { 86, 265, 220, 300, 375, 237 }, mirrored = true },
  bakery_cottage       = { base = { 90, 243, 199, 292, 374, 207 } },   -- shape 4 x 6
  barn                 = { base = { 64, 264, 242, 307, 387, 227 } },   -- shape 7 x 6
  barn_winter          = { base = { 50, 262, 222, 320, 398, 245 } },
  boathouse            = { base = { 92, 217, 217, 277, 385, 195 } },   -- shape 4 x 5
  greenhouse           = { base = { 52, 250, 182, 305, 397, 207 } },   -- shape 4 x 7
  lighthouse           = { base = { 145, 576, 233, 620, 322, 576 } },  -- shape 2 x 2 (the round tower)
}
