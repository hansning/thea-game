-- data/terrain.lua: how high or low the ground is.
-- Every plot has a height: 0 is level ground, 1 and 2 are raised (a mound,
-- a small hill), and -1 is dug out below the water line: a pond.
-- Thea can step up or down one level at a time, but not into water.
-- The shovel digs a level down (and gives earth); earth piles a level up.

return {
  lowest = -1,     -- water
  highest = 2,
  -- Where the farm starts out higher or lower: { col, row, height }
  start = {
    -- a pond in the wild grass, bottom left
    { 3, 18, -1 }, { 4, 18, -1 }, { 5, 18, -1 },
    { 3, 19, -1 }, { 4, 19, -1 }, { 5, 19, -1 }, { 6, 19, -1 },
    { 4, 20, -1 }, { 5, 20, -1 }, { 6, 20, -1 },
    -- the bigger farm (2026-12-06): a second pond out in the east meadow...
    { 48, 33, -1 }, { 49, 33, -1 }, { 50, 33, -1 },
    { 47, 34, -1 }, { 48, 34, -1 }, { 49, 34, -1 }, { 50, 34, -1 }, { 51, 34, -1 },
    { 48, 35, -1 }, { 49, 35, -1 }, { 50, 35, -1 },
  },

  -- The farm's rolling ground (Hans, 2026-12-08: "lots more height"): round
  -- hills that rise smoothly from their edge to their top, like the North
  -- Woods' (src/map.lua addHills). { col, row, reach in tiles, height }.
  -- Overlapping hills add up. The ground flattens out toward the lake and
  -- the ponds. Kept clear of the yard, the house and the fences (fences
  -- and the house picture stand on level ground). Digging and piling earth
  -- change a plot's height on top of this.
  hills = {
    { 15, 21, 5, 2 },          -- the old rise in the middle, rounder now
    { 30, 23, 9, 3.5 },        -- the big hill in the middle of the meadow
    { 41, 16, 7, 2.5 },        -- a knoll beyond the old field
    { 51, 7, 6, 2 },           -- the north-east corner
    { 22, 33, 8, 3 },          -- a long hill toward the lake
    { 27, 37, 6, 1.5 },
    { 10, 31, 6, 2 },          -- west of the old pond
    { 53, 25, 6, 2.5 },        -- the east side
    { 40, 29, 6, 2 },
    { 45, 40, 5, 1.5 },        -- a bluff above the beach
  },
  -- Hills are drawn this many times taller than their level (the walking
  -- rules still count plain levels), so the rolling ground shows
  lift = 2.4,
  -- how strongly slopes are shaded (light on slopes facing the sun, shade on
  -- the far side): stronger than the North Woods (1.3), because a meadow of
  -- even grass shows its shape only by its light
  shade = 1.7,

  -- Heights that were in "start" before the hills came (a square rise and a
  -- ridge). An older save remembers them in its plots; a plot still at
  -- exactly that height is set back to 0, so the round hill shows instead.
  retired = {
    { 13, 19, 1 }, { 14, 19, 1 }, { 15, 19, 1 }, { 16, 19, 1 }, { 17, 19, 1 },
    { 13, 20, 1 }, { 14, 20, 2 }, { 15, 20, 2 }, { 16, 20, 2 }, { 17, 20, 1 },
    { 13, 21, 1 }, { 14, 21, 2 }, { 15, 21, 2 }, { 16, 21, 2 }, { 17, 21, 1 },
    { 13, 22, 1 }, { 14, 22, 1 }, { 15, 22, 1 }, { 16, 22, 1 }, { 17, 22, 1 },
    { 20, 40, 1 }, { 21, 40, 1 }, { 22, 40, 1 }, { 23, 40, 1 }, { 24, 40, 1 }, { 25, 40, 1 },
    { 21, 41, 1 }, { 22, 41, 1 }, { 23, 41, 1 }, { 24, 41, 1 },
  },
}
