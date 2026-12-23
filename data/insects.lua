-- data/insects.lua: insects that fly around the farm. Each one follows its
-- real-life cycle in Ontario:
--   seasons = which seasons it's out (true = the whole season, or
--             { from, to } = only those parts of it, out of ten: data/calendar.lua)
--   from, to = the hours it's active. "sunset" counts from that day's sunset,
--             so fireflies glow at dusk however long the day is.
--   restsIn = weather it hides from
--   row = its row in the painted sheet (data/painted.lua base.insects)
--   frames = the old 8x8 pictures (assets/sprites/insects.png), if the painted sheet is missing
--   count = how many fly around at once; flight = how it moves (src/insects.lua)

return {
  ["base.bumblebee"] = {
    size = "tiny", one = "bumblebee",
    caught = "A fuzzy visitor left the flower wearing gold. Pollen sticks to a bumblebee's hairs as it feeds.",
    name = "Bumblebees", frames = { 1, 2 }, row = 1, count = 4, flight = "bee",
    about = "out on warm days from spring to mid-autumn, visiting flowers",
    seasons = { spring = true, summer = true, autumn = { 1, 6 } },
    from = 8, to = 18,
    restsIn = { ["base.rain"] = true, ["base.snow"] = true, ["base.frost"] = true },
  },
  -- honeybees fly only from Thea's own hive (hive = true; src/bees.lua).
  ["base.honeybee"] = {
    size = "tiny", one = "honeybee", hive = true,
    caught = "I spotted yellow parcels on a worker's hind legs. She carries pollen home in little baskets there.",
    name = "Honeybees", frames = { 1, 2 }, row = 2, count = 5, flight = "bee",
    about = "from my hive: out on warm, dry days, spring to mid-autumn",
    seasons = { spring = true, summer = true, autumn = { 1, 7 } },
    from = 9, to = 18,
    restsIn = { ["base.rain"] = true, ["base.snow"] = true, ["base.frost"] = true, ["base.cloudy"] = true },
  },
  ["base.monarch"] = {
    size = "tiny", one = "monarch",
    caught = "I look under milkweed leaves for tiny eggs. Monarch caterpillars eat milkweed as they grow.",
    name = "Monarch butterflies", frames = { 3, 4 }, row = 3, count = 2, flight = "flutter",
    about = "here from late spring, then they fly south to Mexico in early autumn",
    seasons = { spring = { 8, 10 }, summer = true, autumn = { 1, 4 } },
    from = 9, to = 17,
    restsIn = { ["base.rain"] = true, ["base.cloudy"] = true },
  },
  ["base.firefly"] = {
    size = "tiny", one = "firefly",
    caught = "A little light blinked above the grass. Fireflies are beetles that flash to signal to one another.",
    name = "Fireflies", frames = { 5, 6 }, row = 4, count = 8, flight = "drift",
    about = "glow at dusk from late spring to the end of summer",
    seasons = { spring = { 8, 10 }, summer = true },   -- (a little early, so the Spring Supper fits in spring)
    from = "sunset", fromOffset = -0.5, to = "sunset", toOffset = 1.5,
    restsIn = { ["base.rain"] = true },
  },
}
