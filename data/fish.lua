-- data/fish.lua: the shadows of fish under the lake by the farm (Hans, 2026-12-24).
-- Only something to notice for now: there's no rod and no catching yet.
-- How they swim: src/fish_shadows.lua.

return {
  shy = 58,          -- pixels: a fish darts off when the hero is this close (a tile is 24)
  dart = 130,        -- how fast it goes, pixels a second
  away = 6,          -- seconds before it drifts back
  -- where each one circles, counted from the top of the farm: col, row; size =
  -- its length in pixels; turn = seconds for one slow lap
  list = {
    -- off the end of the old dock, seen from its one good plank
    { col = 30, row = 90, size = 17, turn = 19 },
    { col = 31, row = 91, size = 14, turn = 15 },
    { col = 29, row = 92, size = 21, turn = 26 },
    { col = 26, row = 92, size = 15, turn = 17 },
    { col = 24, row = 91, size = 12, turn = 13 },
    -- and the odd one along the shore
    { col = 48, row = 92, size = 18, turn = 22 },
    { col = 72, row = 92, size = 16, turn = 18 },
    { col = 104, row = 92, size = 20, turn = 24 },
  },
}
