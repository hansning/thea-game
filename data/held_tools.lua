-- data/held_tools.lua: how the hero holds each tool, by job (data/tools.lua "action").
--
-- The tool is a separate picture. It's drawn just before the hero, at the hand in
-- each picture (data/painted.lua "hands"), so the fingers cover the handle and the
-- tool is beside her instead of across her front (Hans, 2026-12-22). One pair of
-- poses does every job, so a new outfit or a new tool needs few new pictures.
--
--   pose    "work" (bent, hands together), "reach" (crouched), "out" (hands forward),
--           "grip" (a fist on each of two handles) or
--           "arms" (arms wide). A sheet without the one it's asked for shows "work".
--   swing   true = starts with her hands up behind her, if she has that picture
--   sheet, icon   the tool's picture in data/painted.lua (none = empty hands)
--   grip    the point on that picture that sits in her hand (pixels)
--   head    the point at the business end; grip to head is the way it "points"
--   size    how big it's drawn beside her
--   carry   which way it points while she walks about, in degrees, with her facing
--           right: 0 = ahead, 90 = down, -90 = up. Long tools are held upright beside her.
--   carryGrip   where she holds it then (nil = grip)
--   from, to    which way it points as the job starts and ends
--   hit     how far through the job it gets to "to" (nil = 1, right at the end)
--   push    pixels it slides out and back, twice (the rake)
--   back    { degrees, size } for a push tool seen from behind: it rolls away up the
--           screen, so it looks shorter. Its wheels stay on the ground.
--   ground  { front, back }: it stands in the ground by her feet while she works (instead of
--           from, to). Each is { the pixel across the picture that's at her hand, how far
--           below her feet (less than 0 = above) the head rests }
--   stages  the pictures for going in and all the way in
--   sides   true = has its own pictures from the front and the back
--   flip    true = turn the picture over, so an edge painted on the left cuts downward
--   roll    pixels she walks forward and back with it as she works
--   lean    degrees she and the tool tip back together, about the ground point
--   bag     true = only carried; her hands are empty while she works
--   level   true = tips the same way seen from behind (the can)
local ICONS, CRAFT, DADS = "base.tool_icons", "base.craft_icons", "base.dad_tools"
-- the can hangs level from its top handle; pouring tips the spout down
local can = { pose = "stand", sheet = ICONS, icon = "can", grip = { 31, 21 }, head = { 59, 33 }, size = 0.6,
              carry = 23, from = 23, to = 62, hit = 0.3, level = true }
local shovel = { sheet = ICONS, icon = "shovel", grip = { 48, 26 }, head = { 35, 55 }, size = 1.15,
                 carry = -72, carryGrip = { 53, 16 } }
local PUSH = { pose = "grip", sheet = "base.push_tools", size = 1.12,
               carry = 58, from = 58, to = 58, back = { 24, 0.95 }, roll = 10 }
local function with(base, more)
  local out = {}
  for k, v in pairs(base) do out[k] = v end
  for k, v in pairs(more) do out[k] = v end
  return out
end
local held = {
  mow    = { pose = "work", swing = true, sheet = DADS, icon = "scythe", grip = { 16, 40 }, head = { 39, 8 }, size = 0.9,
             carry = -72, carryGrip = { 11, 50 }, from = -110, to = 50 },
  -- heavy, and up to her shoulder: carried upright by one handle. To work she stands it in
  -- front of her, a hand on each handle and a boot on the crossbar, sinks the tines, then
  -- pulls the handles back toward her
  loosen = { pose = "grip", sheet = "base.broadfork", icon = "carry", stages = { "half", "down" }, sides = true,
             grip = { 32, 26 }, head = { 32, 56 }, size = 1, carry = 90, carryGrip = { 27, 44 },
             ground = { front = { 32, -3 }, back = { 38, -5 } }, lean = 12 },
  rake   = { pose = "work", sheet = DADS, icon = "rake", grip = { 20, 20 }, head = { 40, 50 }, size = 1.05,
             carry = -72, carryGrip = { 15, 12 }, from = 45, to = 45, push = 7 },
  dig    = with(shovel, { pose = "work", from = 75, to = 5 }),
  pile   = with(shovel, { pose = "work", from = 0, to = 65 }),      -- earth is carried with the shovel
  -- carried low, held just behind the head, blade down
  chop   = { pose = "work", swing = true, sheet = DADS, icon = "axe", grip = { 40, 48 }, head = { 34, 10 }, size = 0.9, flip = true,
             carry = 35, carryGrip = { 36, 24 }, from = -125, to = 25, hit = 0.55 },   -- (as in player.lua)
  sweep  = { pose = "work", swing = true, sheet = CRAFT, icon = "net", grip = { 34, 56 }, head = { 47, 38 }, size = 1.4,
             carry = -72, from = -90, to = 45 },
  -- push the garden fork in, then lean back and lift
  fork   = { pose = "work", sheet = "base.push_tools", icon = "garden_fork", grip = { 20, 19 }, head = { 48, 56 }, size = 1,
             carry = -72, carryGrip = { 14, 13 }, from = 80, to = 30 },
  water  = can,
  fill   = can,
  shoo   = { pose = "arms" },
  -- a seed bag and a tied bale, held by the top (put away while she plants or spreads)
  plant  = { pose = "reach", bag = true, sheet = ICONS, icon = "seeds", grip = { 28, 9 }, head = { 30, 55 },
             size = 0.45, carry = 90 },
  mulch  = { pose = "reach", bag = true, sheet = CRAFT, icon = "mulch", grip = { 32, 26 }, head = { 32, 60 },
             size = 0.6, carry = 90 },
  pick   = { pose = "reach" },
  push_mower  = with(PUSH, { icon = "push_mower", grip = { 9, 11 }, head = { 35, 55 } }),
  wheel_hoe   = with(PUSH, { icon = "wheel_hoe", grip = { 7, 12 }, head = { 51, 51 } }),
  push_seeder = with(PUSH, { icon = "push_seeder", grip = { 6, 11 }, head = { 40, 57 } }),
}

-- Shooing an animal (Hans, 2026-12-23): she swings whatever is in her hand, so each tool
-- she could swing also has a "<name>_swing". Seed bags, bales and push tools don't: she waves.
for _, name in ipairs({ "mow", "loosen", "rake", "dig", "chop", "fork", "water" }) do
  local h = held[name]
  held[name .. "_swing"] = { pose = "work", swing = true, sheet = h.sheet, icon = h.icon, sides = h.sides, flip = h.flip,
    grip = h.grip, head = h.head, size = h.size, carry = h.carry, carryGrip = h.carryGrip, from = -90, to = 45 }
end
return held
