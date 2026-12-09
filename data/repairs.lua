-- data/repairs.lua: broken things on Thea's farm at the start (Hans,
-- 2026-12-09: "fencing should start broken", "broken dock at home needed at
-- start"). Each has a stable ID (saves use it) and tiles counted from the
-- farm's top-left corner (map.regions.farm.first is row 1 here).
--
-- Broken until mended: farm.rebuilt[id] (the same saved list as the barn
-- and the garden shed). How each is mended (skills, materials) comes with
-- the stats and skills (docs/copilot/05_stats_and_repairs.md). For now
-- testing mode mends one at once with A; older saves start with them mended.
--
-- kind "fence_gap": a fence span that has fallen down. Its tiles can be
--   walked through, which lets animals in too.
-- kind "dock": the old wooden dock on the lake. Only its first plank can be
--   stood on until it's mended.

return {
  -- the top fence (row 1), east of the barn
  { id = "base.fence_gap_1", kind = "fence_gap", tiles = { { 28, 1 }, { 29, 1 } } },
  { id = "base.fence_gap_2", kind = "fence_gap", tiles = { { 33, 1 } } },
  { id = "base.fence_gap_3", kind = "fence_gap", tiles = { { 46, 1 }, { 47, 1 } } },
  -- the west fence (column 1)
  { id = "base.fence_gap_4", kind = "fence_gap", tiles = { { 1, 22 }, { 1, 23 } } },
  { id = "base.fence_gap_5", kind = "fence_gap", tiles = { { 1, 35 } } },
  -- the east fence (column 60)
  { id = "base.fence_gap_6", kind = "fence_gap", tiles = { { 60, 9 } } },
  { id = "base.fence_gap_7", kind = "fence_gap", tiles = { { 60, 18 } } },
  { id = "base.fence_gap_8", kind = "fence_gap", tiles = { { 60, 30 }, { 60, 31 } } },
  -- the dock: from the little beach south of the field, out over the lake
  -- (its tiles are "=" in src/map.lua FARM)
  { id = "base.home_dock", kind = "dock", tiles = { { 25, 44 }, { 25, 45 }, { 25, 46 } },
    text = "The old dock. Most of its planks have rotted through. Mum and Dad used to swim from the end of it." },
}
