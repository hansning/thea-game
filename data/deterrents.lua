-- data/deterrents.lua: organic ways to keep the raccoon off the crops.
--
-- Real raccoons are clever. Something new in the garden scares them, but
-- after a few nights of nothing bad happening they get used to it (this is
-- called "habituation"). Farmers move scarecrows around and swap methods
-- for this reason. In the game, a deterrent works every night at first,
-- then works less and less often. Moving it to a new spot makes it new again.
--
--   radius      = how many tiles around it are guarded (a square)
--   freshNights = nights it always works after being set down
--   fadeNights  = nights after that over which it stops working
--   icon        = which 16x16 picture in assets/sprites/tools.png
-- Each one is also a bag item and a crafting recipe (data/recipes.lua).

return {
  ["base.scarecrow"] = {
    name = "Scarecrow", icon = 18, radius = 3, freshNights = 3, fadeNights = 4,
    about = "Keeps the raccoon off crops nearby. It gets used to it after a few nights: move it now and then.",
  },
}
