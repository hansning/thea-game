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
    -- a gentle rise in the bottom middle: a ring at 1, a top at 2
    { 13, 19, 1 }, { 14, 19, 1 }, { 15, 19, 1 }, { 16, 19, 1 }, { 17, 19, 1 },
    { 13, 20, 1 }, { 14, 20, 2 }, { 15, 20, 2 }, { 16, 20, 2 }, { 17, 20, 1 },
    { 13, 21, 1 }, { 14, 21, 2 }, { 15, 21, 2 }, { 16, 21, 2 }, { 17, 21, 1 },
    { 13, 22, 1 }, { 14, 22, 1 }, { 15, 22, 1 }, { 16, 22, 1 }, { 17, 22, 1 },
    -- the bigger farm (2026-12-06): a second pond out in the east meadow...
    { 48, 33, -1 }, { 49, 33, -1 }, { 50, 33, -1 },
    { 47, 34, -1 }, { 48, 34, -1 }, { 49, 34, -1 }, { 50, 34, -1 }, { 51, 34, -1 },
    { 48, 35, -1 }, { 49, 35, -1 }, { 50, 35, -1 },
    -- ...and a low ridge along the south
    { 20, 40, 1 }, { 21, 40, 1 }, { 22, 40, 1 }, { 23, 40, 1 }, { 24, 40, 1 }, { 25, 40, 1 },
    { 21, 41, 1 }, { 22, 41, 1 }, { 23, 41, 1 }, { 24, 41, 1 },
  },
}
