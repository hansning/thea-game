-- data/clutter.lua: the junk lying about the run-down farm in a new game.
-- src/clutter.lua scatters it over the wild grass, in the same spots every
-- time. Each piece is cleared with A, for good. Kind names are part of the
-- saved IDs ("board_3"): never rename them.
--
--   count = how many there are      label = what the A button says
--   gives = item and how many       money = dollars found instead
--   skill = what it takes (data/stats.lua)
--   solid = Thea has to walk round it

return {
  { kind = "board", count = 25, label = "Pick up the board", gives = { "base.wood", 1 },
    said = "An old board, grey but still sound. +1 wood" },
  { kind = "tin", count = 10, label = "Pick up the tin", money = 1,
    -- (the first one hints at the town's teens and their slingshots. Nobody is named until
    -- year 3: data/quests_year.lua)
    first = "A tin with three round dents, all on the same side. Somebody's been lining these up and knocking them down. +$1",
    said = "A rusty tin... and it rattles! Dad and his hiding spots. +$1" },
  { kind = "rubble", count = 12, label = "Clear the rubble", gives = { "base.stone", 2 },
    skill = "base.clear_rubble", solid = true,
    said = "Heave! One less pile to walk around. +2 stone" },
}
