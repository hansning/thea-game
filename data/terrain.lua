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
    -- the pond below the lane, where the farm painting has its duck pond (2026-12-22)
    { 39, 27, -1 }, { 40, 27, -1 }, { 41, 27, -1 },
    { 38, 28, -1 }, { 39, 28, -1 }, { 40, 28, -1 }, { 41, 28, -1 }, { 42, 28, -1 },
    { 38, 29, -1 }, { 39, 29, -1 }, { 40, 29, -1 }, { 41, 29, -1 }, { 42, 29, -1 },
    { 38, 30, -1 }, { 39, 30, -1 }, { 40, 30, -1 }, { 41, 30, -1 }, { 42, 30, -1 },
    { 39, 31, -1 }, { 40, 31, -1 }, { 41, 31, -1 },
    -- a bigger pond in the south meadow, between the two tracks (2026-12-22)
    { 53, 64, -1 }, { 54, 64, -1 }, { 55, 64, -1 }, { 56, 64, -1 },
    { 52, 65, -1 }, { 53, 65, -1 }, { 54, 65, -1 }, { 55, 65, -1 }, { 56, 65, -1 }, { 57, 65, -1 }, { 58, 65, -1 },
    { 51, 66, -1 }, { 52, 66, -1 }, { 53, 66, -1 }, { 54, 66, -1 }, { 55, 66, -1 }, { 56, 66, -1 }, { 57, 66, -1 }, { 58, 66, -1 },
    { 52, 67, -1 }, { 53, 67, -1 }, { 54, 67, -1 }, { 55, 67, -1 }, { 56, 67, -1 }, { 57, 67, -1 }, { 58, 67, -1 },
    { 53, 68, -1 }, { 54, 68, -1 }, { 55, 68, -1 }, { 56, 68, -1 }, { 57, 68, -1 },
  },

  -- The farm's rolling ground (Hans, 2026-12-08: "lots more height"): round
  -- hills that rise smoothly from their edge to their top (src/map.lua
  -- addHills). Since 2026-12-10 they're circles in the "hills" layer of
  -- data/maps/farm.tmx, drawn in Tiled, each with a "height"; overlapping
  -- hills add up. Keep them clear of the yard, the house and the fences
  -- (those stand on level ground). Digging and piling earth change a plot's
  -- height on top of this.

  -- The river (Hans, 2026-12-11): it runs down through the woods just
  -- outside the east fence and meets the lake at the farm's south-east
  -- corner, where its marshy mouth (sand, reeds, willows) is on the farm's
  -- own map (data/maps/farm.tmx). Points along its middle, counted like the
  -- farm's tiles (columns past 120 are in the woods), and how wide it is
  -- there in tiles. Only drawn: Thea can't go outside the fence yet.
  river = {
    { 130, 30, 2.0 }, { 127, 42, 2.2 }, { 124, 54, 2.4 }, { 125, 66, 2.6 },
    { 123, 78, 2.8 }, { 122, 86, 3.4 }, { 121, 91, 4.5 }, { 120, 96, 6 },
  },

  -- Thick cattail beds along the farm's shore (Hans, 2026-12-23, pinned on a
  -- picture of the farm): the middle tile of each, { column, row, how many
  -- tiles it reaches }. Only drawn, on water near the bank.
  cattails = {
    { 10, 91, 6 },      -- the quiet corner west of the dock
    { 72, 90, 6 },      -- the bay in the middle of the long shore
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
