-- data/animals.lua: every wild animal, as plain numbers you can tweak.
-- Distances are in game pixels. The game world is 360x360 pixels, drawn 2x bigger.
-- One tile is 24x24 pixels.

return {
  ["base.raccoon"] = {
    name = "Raccoon",
    colour = "fur_grey",    -- name from data/palette.lua
    width = 22,            -- body size in game pixels (a low, wide animal)
    height = 16,
    walkSpeed = 33,        -- pixels per second while sneaking toward the crop
    runSpeed = 135,         -- pixels per second when startled
    firstVisitDelay = 8,   -- seconds after planting before it first shows up
    returnDelay = 20,      -- seconds after being shooed before it comes back
    eatTime = 5,           -- seconds it must stay at the crop to eat it
    startleDistance = 42,  -- how close Thea must be to shoo it with A
  },
}
