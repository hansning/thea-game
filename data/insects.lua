-- data/insects.lua: insects that fly around the farm. Each one follows its
-- real-life cycle in Ontario:
--   seasons = which seasons it's out (true = the whole season, or
--             { from, to } = only those days of the season)
--   from, to = the hours it's active. "sunset" counts from that day's sunset,
--             so fireflies glow at dusk however long the day is.
--   restsIn = weather it hides from
--   frames = which 8x8 pictures in assets/sprites/insects.png it flaps between
--   count = how many fly around at once; flight = how it moves (src/insects.lua)

return {
  ["base.bumblebee"] = {
    size = "tiny", one = "bumblebee",
    caught = "Its fuzzy coat is dusted yellow with pollen.",
    name = "Bumblebees", frames = { 1, 2 }, count = 4, flight = "bee",
    about = "out on warm days from spring to mid-autumn, visiting flowers",
    seasons = { spring = true, summer = true, autumn = { 1, 6 } },
    from = 8, to = 18,
    restsIn = { ["base.rain"] = true, ["base.snow"] = true, ["base.frost"] = true },
  },
  -- honeybees fly only from Thea's own hive (hive = true; src/bees.lua).
  -- Stand-in: the bumblebee's picture until a painted one comes.
  ["base.honeybee"] = {
    size = "tiny", one = "honeybee", hive = true,
    caught = "Slimmer than a bumblebee, with golden stripes. Pollen packed on its back legs like saddlebags.",
    name = "Honeybees", frames = { 1, 2 }, count = 5, flight = "bee",
    about = "from my hive: out on warm, dry days, spring to mid-autumn",
    seasons = { spring = true, summer = true, autumn = { 1, 7 } },
    from = 9, to = 18,
    restsIn = { ["base.rain"] = true, ["base.snow"] = true, ["base.frost"] = true, ["base.cloudy"] = true },
  },
  ["base.monarch"] = {
    size = "tiny", one = "monarch",
    caught = "Orange and black wings: a warning to birds that it tastes bad. Its caterpillars eat only milkweed.",
    name = "Monarch butterflies", frames = { 3, 4 }, count = 2, flight = "flutter",
    about = "here in summer, then they fly south to Mexico in early autumn",
    seasons = { summer = true, autumn = { 1, 4 } },
    from = 9, to = 17,
    restsIn = { ["base.rain"] = true, ["base.cloudy"] = true },
  },
  ["base.firefly"] = {
    size = "tiny", one = "firefly",
    caught = "Not a fly at all: a beetle. Its belly glows to find a mate.",
    name = "Fireflies", frames = { 5, 6 }, count = 8, flight = "drift",
    about = "glow at dusk on summer evenings",
    seasons = { summer = true },
    from = "sunset", fromOffset = -0.5, to = "sunset", toOffset = 1.5,
    restsIn = { ["base.rain"] = true },
  },
}
