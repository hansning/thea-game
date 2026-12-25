-- data/farm_finds.lua: two quiet things on a new farm for the hero to come across
-- (Hans, 2026-12-24): the stones the townsfolk put up for Mum and Dad, and
-- Mum's cellar, lost under the brambles. Neither is a task, and nothing points
-- at them but a passing thought (data/farm_memories.lua). How they work: src/farm_finds.lua.
-- Rows count from the top of the farm. {name} is the hero's name.

return {
  stones = {
    spots = { { 35, 16 }, { 36, 16 } },      -- on the grass between the lane and the field
    look = "Look",
    -- how they died is never said, here or anywhere
    read = "Two fieldstones, side by side. Somebody scratched a line across them both: THEY FED THE WICK.\n"
      .. "The grass is cut short all around. Somebody has been keeping it.",
    leave = "Leave wildflowers",
    left = "A few wildflowers from the field edge. Mum would have asked their names. Dad would have made them up.",
    leaveWinter = "Leave a cedar sprig",
    leftWinter = "A sprig of cedar. It keeps its green all winter. So did they, more or less.",
    already = "I'll bring some more another day.",
    lastDays = 5,                            -- how long the flowers stay
  },
  cellar = {
    -- dug into the south side of the mound behind the house (the hill at 30, 14.5 in
    -- data/maps/farm.tmx), its door facing down-left on screen (Hans, 2026-12-24)
    spot = { 31, 17 },
    also = { { 30, 17 }, { 30, 16 }, { 31, 16 } },   -- the rest of its 2 x 2 tiles
    tool = "base.scythe",
    cost = "repair",                         -- energy (data/farming.lua)
    label = "Cut back the brambles",
    look = "Brambles, taller than me. There are old boards somewhere under there. Dad's scythe would get through.",
    note = "Dad's scythe would get through",
    -- what Mum left on the shelf
    gives = { { "base.honey", 2 }, { "base.snow_pea_seeds", 6 } },
    found = "Two old doors under the brambles. Mum's cellar! I'd forgotten how cool it is down there. "
      .. "On the shelf: two jars of honey, and a packet of snow peas in her writing. \"Save for {name}.\"",
    -- if there's already a cellar on the farm, the old one is past using
    foundSecond = "Two old doors, and steps that have fallen in. Mum's first cellar. "
      .. "I can still reach the shelf: two jars of honey, and a packet of snow peas in her writing. \"Save for {name}.\"",
  },

  -- More to do on the first day (Hans, 2026-12-24), all of it optional.
  -- Dad's tools come out of the shed rusty. A rusty one works from
  -- the start, only with a slower swing (Hans); one press each at the workbench cleans
  -- it for good.
  rust = {
    slow = 1.5,          -- times as long per swing
    { tool = "base.scythe", action = "mow", label = "Scrub the scythe",
      said = "The blade comes up bright. Dad's thumb wore a dent in the handle, and mine fits it. (it swings faster now)" },
    { tool = "base.rake", action = "rake", label = "Scrub the rake",
      said = "One tooth is newer than the rest. Dad's mending: left-handed, a little crooked. (it pulls faster now)" },
    { tool = "base.axe", action = "chop", label = "Scrub the axe",
      said = "Still a good edge under all that rust. Mum split the kindling, Dad stacked it. (it bites faster now)" },
  },
  -- Mum's seed tins: a small bed's worth in each, and all of them can go in
  -- the ground in early spring
  tins = {
    label = "Open the tin",
    { id = "bok_choy", spot = { 24, 8 }, seeds = "base.bok_choy", count = 4,
      said = "A seed tin, under the clothesline. Bok choy! Mum's writing: \"Cool feet, lots of water.\" (+4 seeds)" },
    { id = "cilantro", spot = { 20, 36 }, seeds = "base.cilantro", count = 4,
      said = "A seed tin in the grass by the greenhouse. Cilantro. Dad said it tasted like soap, and ate it anyway. (+4 seeds)" },
    { id = "gai_lan", spot = { 50, 14 }, seeds = "base.gai_lan", count = 4,
      said = "A seed tin, way out here? Gai lan. Mum must have set it down to pat the horse. (+4 seeds)" },
    { id = "daisy", spot = { 33, 83 }, seeds = "base.shasta_daisy", count = 4,
      said = "A seed tin with a good view of the lake. Daisies. \"Not everything has to be supper,\" Mum used to say. (+4 seeds)" },
  },
  -- Mum's green onions, up again on their own. True to life: bunching onions
  -- (Allium fistulosum) are perennial, live through an Ontario winter in the
  -- ground and are among the first things up in spring.
  -- Mum's garden, overgrown in a new game: first column and row, last column and row
  garden = { 14, 27, 18, 31 },
  onions = { crop = "base.green_onion", spots = { { 16, 28 }, { 16, 29 }, { 16, 30 } } },
}
