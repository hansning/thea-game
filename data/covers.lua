-- data/covers.lua: glass and plastic Thea can set over the ground, one tile at
-- a time. Under any of them frost does no harm, and spring and autumn are as
-- good as summer (src/farm.lua, farm.underCover).
--   bed = true     a frame with its own bed inside: it can go on any open
--                  ground, and has to be empty before it's moved
--   dry = true     rain can't get in, so what's under it always needs the can
-- Crafted in data/recipes.lua (same IDs). Icons are stand-ins for now.

return {
  ["base.cold_frame"] = {
    name = "Cold frame", short = "cold frame", icon = 8, bed = true,
    about = "A bed under a glass lid. Goes on any open ground.",
    placed = "There! A cosy little bed, safe from frost. Mum would have it full of seedlings by now. (shovel moves it)",
  },
  ["base.tunnel"] = {
    name = "Caterpillar tunnel", short = "tunnel", icon = 10, dry = true,
    about = "One section each. Set them end to end over a bed.",
    placed = "One more section up. No frost in there, but no rain either: I'll have to water it. (shovel moves it)",
  },
}
