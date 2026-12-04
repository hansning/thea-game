-- data/animals.lua: every wild animal, as plain numbers you can tweak.
-- Distances are in game pixels. The game world is 360x360 pixels, drawn 2x bigger.
-- One tile is 24x24 pixels.

return {
  ["base.raccoon"] = {
    name = "Raccoon",
    sprite = "assets/sprites/raccoon.png",  -- faces left; flipped to face right
    walkSpeed = 45,        -- pixels per second while sneaking toward the crop
    runSpeed = 135,         -- pixels per second when startled
    -- Raccoons are nocturnal: it comes at most once a night, only after dark,
    -- and only if something is growing. Each night it sets out between these
    -- many hours after sunset (sunset changes with the season), but never
    -- later than latestVisit (9:30 PM). Shooed or swept, it goes home until
    -- the next night. If Thea is asleep before it comes, it helps itself to
    -- one crop overnight.
    visitAfterSunset = { 0.5, 1.5 },
    latestVisit = 21.5,
    -- Raccoons don't truly hibernate, but they stay in their dens through
    -- cold snaps and snowy nights.
    staysHomeIn = { ["base.snow"] = true, ["base.frost"] = true },
    eatTime = 5,           -- seconds it must stay at the crop to eat it
    reach = 48,            -- how close Thea's feet must be to shoo (A) or sweep (B) it, about 2 tiles
  },
}
