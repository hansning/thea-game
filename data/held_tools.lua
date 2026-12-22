-- data/held_tools.lua: how each job looks in an outfit with its own pictures
-- (data/outfits.lua "sheet"). Those outfits have just two work poses, "work"
-- (standing, hands out in front) and "reach" (crouched, a hand at the ground).
-- The tool is a separate picture turned about her hands, so one pair of poses
-- does every job, and a new tool needs no new pictures of Thea.
--
--   pose    "work" or "reach"
--   sheet, icon   the tool's picture in data/painted.lua (none = empty hands)
--   grip    the point on that picture that sits in her hands (pixels)
--   head    the point at the business end; grip to head is the way it "points"
--   size    how big it's drawn beside her
--   from, to   which way it points as the job starts and ends, in degrees, with
--              her facing right: 0 = ahead, 90 = down, -90 = up, -120 = back over
--              her shoulder
--   hit     how far through the job it gets to "to" (nil = 1, right at the end)
--   push    pixels it slides out and back, twice (the rake)
local ICONS, CRAFT = "base.tool_icons", "base.craft_icons"
local can = { pose = "work", sheet = ICONS, icon = "can", grip = { 26, 22 }, head = { 60, 34 }, size = 0.65,
              from = 10, to = 55, hit = 0.3 }
return {
  mow    = { pose = "work", sheet = CRAFT, icon = "scythe", grip = { 38, 50 }, head = { 50, 33 }, size = 1.7,
             from = -110, to = 50 },
  loosen = { pose = "work", sheet = ICONS, icon = "broadfork", grip = { 38, 24 }, head = { 26, 54 }, size = 1.05,
             from = 40, to = 80, hit = 0.6 },
  rake   = { pose = "work", sheet = CRAFT, icon = "rake", grip = { 20, 20 }, head = { 40, 50 }, size = 1.2,
             from = 45, to = 45, push = 7 },
  dig    = { pose = "work", sheet = ICONS, icon = "shovel", grip = { 49, 24 }, head = { 35, 55 }, size = 1.05,
             from = 75, to = 5 },
  pile   = { pose = "work", sheet = ICONS, icon = "shovel", grip = { 49, 24 }, head = { 35, 55 }, size = 1.05,
             from = 0, to = 65 },
  chop   = { pose = "work", sheet = CRAFT, icon = "axe", grip = { 32, 48 }, head = { 26, 10 }, size = 0.9,
             from = -125, to = 25, hit = 0.55 },     -- the hit lands at 0.55, as in player.lua
  sweep  = { pose = "work", sheet = CRAFT, icon = "net", grip = { 34, 56 }, head = { 47, 38 }, size = 1.4,
             from = -90, to = 45 },
  water  = can,
  fill   = can,
  shoo   = { pose = "work" },
  plant  = { pose = "reach" },
  mulch  = { pose = "reach" },
  pick   = { pose = "reach" },
}
