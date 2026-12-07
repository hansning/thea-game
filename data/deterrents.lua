-- data/deterrents.lua: organic ways to keep hungry wildlife off the crops.
--
-- Real raccoons (and rabbits, deer...) are clever. Something new in the
-- garden scares them, but after a few nights of nothing bad happening they
-- get used to it (this is called "habituation"). Farmers move scarecrows
-- around and swap between kinds of deterrent for this reason.
--
-- The game copies that in two ways:
--   1. Each deterrent wears off in its spot: it works every night at first,
--      then less and less often. Moving it makes it new again.
--   2. Each animal slowly gets used to a whole KIND of deterrent (anything it
--      sees, anything it hears...). How fast is set per animal in
--      data/animals.lua ("pest"). Using another kind for a while lets it forget.
--
--   kind        = "sight" (looks like a person), "sound" (clatters, rattles);
--                 later perhaps "scent" (hot pepper) or "barrier" (fencing)
--   radius      = how many tiles around it are guarded (a square)
--   freshNights = nights it always works after being set down
--   fadeNights  = nights after that over which it stops working
--   windyFresh  = true: on windy days it's as good as new (it only makes
--                 noise when the wind blows it about)
--   icon        = which 16x16 picture in assets/sprites/tools.png
-- Each one is also a bag item (data/items.lua) and a crafting recipe
-- (data/recipes.lua).

return {
  ["base.scarecrow"] = {
    name = "Scarecrow", icon = 18, kind = "sight", radius = 3, freshNights = 3, fadeNights = 4,
    about = "Keeps the raccoon off crops nearby. It gets used to it after a few nights: move it now and then.",
  },
  -- Hollow wood tubes on a post that knock together in the breeze. Noise
  -- startles raccoons, but only while it's new: they soon learn it's harmless.
  ["base.wind_chime"] = {
    name = "Wind chime", icon = 19, kind = "sound", radius = 2, freshNights = 2, fadeNights = 3,
    windyFresh = true,
    about = "Clatters in the breeze and startles the raccoon. Best on windy days. Swap it with the scarecrow now and then.",
  },
}
