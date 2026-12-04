-- data/crops.lua: every crop in the game, as plain numbers you can tweak.
-- Each crop has a stable ID (like "base.carrot") so add-on packs can add more later.

return {
  ["base.carrot"] = {
    name = "Carrot",
    growTime = 45,   -- seconds of WET soil from planting until it's ready to pick
    stages = 3,      -- sprout, leafy, ready
    sprite = "assets/sprites/carrot.png",   -- one 24x24 frame per stage
  },
}
