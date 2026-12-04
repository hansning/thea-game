-- data/animals.lua: every wild animal, as plain numbers you can tweak.
-- Distances are in game pixels. The game world is 360x360 pixels, drawn 2x bigger.
-- One tile is 24x24 pixels.

return {
  ["base.raccoon"] = {
    name = "Raccoon",
    sprite = "assets/sprites/raccoon.png",  -- faces left; flipped to face right
    walkSpeed = 33,        -- pixels per second while sneaking toward the crop
    runSpeed = 135,         -- pixels per second when startled
    firstVisitDelay = 8,   -- seconds after planting before it first shows up
    returnDelay = 20,      -- seconds after being shooed (A) before it comes back
    returnDelayAfterBroom = 35,  -- seconds after a broom sweep (B): stays away longer
    eatTime = 5,           -- seconds it must stay at the crop to eat it
    reach = 48,            -- how close Thea's feet must be to shoo (A) or sweep (B) it, about 2 tiles
  },
}
