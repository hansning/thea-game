-- data/shy_animals.lua: small wild animals to find and watch in the wild places
-- (Hans, 2026-12-23). They can't be caught or fought. Walk up softly and press A to
-- watch; run, or crowd them, and they dash to their next spot. Rules: src/shy_animals.lua.
--   place  = which place (data/places.lua)
--   pose   = its pictures in data/painted.lua "base.shy_animals": sitting, and with _go moving
--   spots  = { col, row } in that place it moves between, in order. Nothing solid may
--            stand on the straight line from one to the next (tests/shy_animals.lua checks).
--   each   = true: one animal on every spot instead of one moving round them
--   flies  = true: it flutters round and comes back instead of running off
--   up     = pixels above the ground it hangs
--   hours  = { from, to }: only out then (to may be past midnight: 30 = 6 AM)
--   speed  = pixels a second as it runs
--   watch  = what Thea thinks as she watches, one after another
return {
  { id = "base.brown_bat", name = "Little brown bat", place = "base.sea_cave", pose = "bat", each = true, flies = true, up = 26, speed = 70,
    spots = { { 10, 3 }, { 21, 7 }, { 7, 13 } },
    watch = { "Fast asleep, upside down, wrapped up in its own wings.",
              "It weighs about as much as two loonies, and eats bugs all summer night.",
              "Sleep well. I'll keep my voice down." } },
  { id = "base.mink", name = "Mink", place = "base.ironwood", pose = "mink", speed = 120,
    spots = { { 24, 21 }, { 33, 21 }, { 35, 16 }, { 20, 18 }, { 14, 21 }, { 16, 16 } },
    watch = { "A mink, sleek as a wet stone. Those were its footprints.",
              "It dives for minnows and crayfish, then dries off on the warm rock.",
              "It looked right at me. I don't think I passed." } },
  { id = "base.porcupine", name = "Porcupine", place = "base.lookout_ridge", pose = "porcupine", speed = 40,
    spots = { { 38, 34 }, { 43, 31 }, { 36, 30 }, { 30, 34 } },
    watch = { "A porcupine, in no hurry at all. When you're that prickly, why rush?",
              "It can't throw its quills, whatever the boys at school said. You have to touch one.",
              "It's humming to itself. So am I, now." } },
  { id = "base.deer_mouse", name = "Deer mouse", place = "base.whistling_dunes", pose = "mouse", speed = 110, hours = { 17, 30 },
    spots = { { 12, 10 }, { 19, 11 }, { 25, 11 }, { 24, 17 }, { 17, 14 } },
    watch = { "There you are! Big eyes, white socks, and a seed in both hands.",
              "It hides seeds in the sand and forgets half of them. That's how the grass gets planted.",
              "Drum, drum, drum. It taps its feet when it's nervous. I'll sit still." } },
}
