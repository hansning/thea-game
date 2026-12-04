-- data/animals.lua: every wild animal, as plain numbers you can tweak.
-- Distances are in game pixels. The game world is 360x360 pixels, drawn 2x bigger.
-- One tile is 24x24 pixels.

return {
  ["base.raccoon"] = {
    name = "Raccoon",
    sprite = "assets/sprites/raccoon.png",  -- faces left; flipped to face right
    walkSpeed = 45,        -- pixels per second while sneaking toward the crop
    runSpeed = 135,         -- pixels per second when startled
    -- It comes at most once a day, only at night, and only if something is growing.
    -- Each night it picks a time between these hours (20.5 = 8:30 PM).
    -- Shooed or swept, it goes home until the next night. If Thea is asleep
    -- before it comes, it helps itself to one crop overnight.
    visitFrom = 20.5,
    visitTo = 21.5,
    eatTime = 5,           -- seconds it must stay at the crop to eat it
    reach = 48,            -- how close Thea's feet must be to shoo (A) or sweep (B) it, about 2 tiles
  },
}
