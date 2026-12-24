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
    spot = { 29, 18 },                       -- on the grass east of the house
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
    stays = "Mum's cellar was dug into the ground here. It isn't going anywhere.",
  },
}
