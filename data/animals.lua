-- data/animals.lua: every wild animal, as plain numbers you can tweak.
-- Distances are in game pixels. The game world is 240x240 pixels, drawn 3x bigger.

return {
  ["base.raccoon"] = {
    name = "Raccoon",
    colour = { 0.55, 0.55, 0.60 },  -- grey square for now
    size = 12,             -- width and height in game pixels
    walkSpeed = 22,        -- pixels per second while sneaking toward the crop
    runSpeed = 90,         -- pixels per second when startled
    firstVisitDelay = 8,   -- seconds after planting before it first shows up
    returnDelay = 20,      -- seconds after being shooed before it comes back
    eatTime = 5,           -- seconds it must stay at the crop to eat it
    startleDistance = 28,  -- how close Thea must be to shoo it with A
  },
}
