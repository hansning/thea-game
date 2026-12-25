-- data/covers.lua: covers for beds. Under glass or plastic frost does no harm, and spring and autumn are as
-- good as summer (src/farm.lua, farm.underCover).
--   bed = true     a frame with its own bed inside: it can go on any open
--                  ground, and has to be empty before it's moved
--   dry = true     rain can't get in, so what's under it always needs the can
--   w, h           a building that covers this many tiles (columns, rows), with
--                  a doorway at both ends. Thea walks in and works the ground
--                  inside. The others cover one tile each.
--   winter = 0.3   cool-season crops keep growing in winter, at this speed,
--                  and the ground inside doesn't freeze
-- Crafted in data/recipes.lua (same IDs). Icons are stand-ins for now.

return {
  ["base.cold_frame"] = {
    name = "Cold frame", short = "cold frame", icon = 120, bed = true,
    about = "A bed under a glass lid. Goes on any open ground.",
    placed = "There! A cosy little bed, safe from frost. Mum would have it full of seedlings by now. (shovel moves it)",
  },
  ["base.insect_net"] = {
    name="Insect netting", short="netting", icon="base.insect_net", blocksCaterpillars=true, mesh=true,
    about="Stops new cabbage caterpillars. Rain, frost, aphids, weeds, rabbits and raccoons still get through.",
    placed="I'll check for caterpillars already inside. The shovel lifts the net.",
  },
  ["base.tunnel"] = {
    name = "Low tunnel", short = "low tunnel", icon = 121, dry = true,
    about = "One section each. Set them end to end over a bed.",
    placed = "One more section up. No frost in there, but no rain either: I'll have to water it. (shovel moves it)",
  },
  ["base.poly_tunnel"] = {
    name = "Poly tunnel", short = "poly tunnel", icon = 122, dry = true, w = 7, h = 5, winter = 0.3,
    about = "A walk-in tunnel, 7 steps by 5. Needs flat, open ground.",
    placed = "My own poly tunnel! Hardy greens might even make it through winter in here. (shovel, from outside, takes it down)",
  },
}
