-- data/repairs.lua: broken things on Thea's farm at the start (Hans,
-- 2026-12-09: "fencing should start broken", "broken dock at home needed at
-- start"). Each has a stable ID (saves use it) and tiles counted from the
-- farm's top-left corner (map.regions.farm.first is row 1 here).
--
-- Broken until mended: farm.rebuilt[id] (the same saved list as the barn
-- and the garden shed). Saves from before 2026-12-09 have the fence and dock
-- whole. The rules for mending are in src/repairs.lua; "kinds" below says what
-- each kind takes (skill: data/stats.lua, cost: items from the bag).
--
-- kind "fence_gap": a fence span that has fallen down. Its tiles can be
--   walked through, which lets animals in too.
-- kind "dock": the old wooden dock on the lake. Only its first plank can be
--   stood on until it's mended.
-- kind "pump": an old hand pump. Mended, it fills the can like the well.
-- kind "cold_frame": a wooden frame with a glass lid over one tile. Mended,
--   it's a raked bed that frost and cool weather can't hurt.

return {
  -- the top fence (row 1), behind the pasture and east of the lane
  { id = "base.fence_gap_1", kind = "fence_gap", tiles = { { 28, 1 }, { 29, 1 } } },
  { id = "base.fence_gap_2", kind = "fence_gap", tiles = { { 33, 1 } } },
  { id = "base.fence_gap_3", kind = "fence_gap", tiles = { { 46, 1 }, { 47, 1 } } },
  -- the west fence (column 1)
  { id = "base.fence_gap_4", kind = "fence_gap", tiles = { { 1, 22 }, { 1, 23 } } },
  { id = "base.fence_gap_5", kind = "fence_gap", tiles = { { 1, 35 } } },
  -- the east fence (column 60)
  { id = "base.fence_gap_6", kind = "fence_gap", tiles = { { 120, 14 } } },
  { id = "base.fence_gap_7", kind = "fence_gap", tiles = { { 120, 40 } } },
  { id = "base.fence_gap_8", kind = "fence_gap", tiles = { { 120, 66 }, { 120, 67 } } },
  -- the dock: from the little beach south of the field, out over the lake
  -- (its tiles are "=" in src/map.lua FARM)
  { id = "base.home_dock", kind = "dock", tiles = { { 27, 87 }, { 27, 88 }, { 27, 89 } } },
  -- an old hand pump by the lane, nearer the beds than the well is
  { id = "base.old_pump", kind = "pump", tiles = { { 38, 19 } } },
  -- Mum's cold frames, along the front of the barn's pen
  { id = "base.cold_frame_1", kind = "cold_frame", tiles = { { 28, 20 } } },
  { id = "base.cold_frame_2", kind = "cold_frame", tiles = { { 29, 20 } } },
  { id = "base.cold_frame_3", kind = "cold_frame", tiles = { { 30, 20 } } },

  -- What each kind takes, what it's called on the fix-it list, what Thea
  -- thinks when she looks at a broken one, and what she says once it's mended.
  -- year = not before this year of the farm (notYet = what she thinks till then;
  -- it isn't on Dad's list till then either)
  kinds = {
    fence_gap = { name = "Fence gaps", skill = "base.clear_rubble", cost = { { "base.wood", 2 } },
      keepsOut = 0.06,       -- each one mended keeps the raccoon out this much of the time (all 8: about half)
      look = "This bit of fence has fallen down. Animals can wander right in.",
      done = "Post up, rails on. That should keep the raccoon guessing." },
    dock = { name = "The old dock", skill = "base.tinkerer", cost = { { "base.wood", 6 } },
      look = "The old dock. Most of its planks have rotted through. Mum and Dad used to swim from the end of it.",
      done = "New planks, all the way out. I can almost hear Mum and Dad splashing." },
    pump = { name = "The old pump", skill = "base.tinkerer", cost = { { "base.stone", 3 }, { "base.wood", 2 } },
      look = "Dad's old hand pump. Rusted solid.",
      done = "Creak... gurgle... water! Dad would be pleased. I can fill the can here now." },
    cold_frame = { name = "Cold frames", skill = "base.tinkerer", year = 2, cost = { { "base.wood", 3 }, { "base.fibre", 1 } },
      look = "One of Mum's cold frames, all weeds and smashed glass. I don't think that was the weather.",
      notYet = "They can wait. Plain beds first",
      done = "Good as new. Mum started her tomatoes in here while there was still frost about." },
  },
  -- the order they're written on Dad's list
  listOrder = { "fence_gap", "pump", "cold_frame", "dock" },
}
