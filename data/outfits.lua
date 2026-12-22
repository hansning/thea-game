-- data/outfits.lua: clothes to buy at the general store (village building 1).
--
-- For now an outfit is a new colour for the shirt: the game recolours the
-- hero's painted pictures when it's put on (src/wardrobe.lua), so every pose
-- (walking, watering, each tool) works in every colour with no new art.
--
-- An outfit with a new shape (a coat, a dress) has its own ten pictures instead:
-- standing, two steps and two work poses, seen from the front and the back
-- (tools/pack_outfit.py, data/held_tools.lua). To add one: paint and pack the
-- sheet, copy "base.thea_raincoat" in data/painted.lua, and add a line below.
--
--   id     stable ID (saved), never reuse or rename
--   name   shown in the shop
--   hue    the shirt's new colour, degrees round the colour wheel
--          (0 red, 30 orange, 60 yellow, 120 green, 210 blue, 280 purple);
--          nil = the shirt as painted
--   sat    how much stronger the colour is than the painted pale blue (1 = same)
--   swatch palette colour for the little square in the shop
--   sheet  its own pictures, one sheet per hero ID (data/painted.lua). A hero
--          without one can't buy it. nil = a recoloured shirt.
--   price  dollars (prices aren't balanced yet; change freely)
-- The first one is what the hero arrives in, and is always owned.
return {
  { id = "base.shirt_sky",   name = "Sky-blue shirt", swatch = "lake_light", price = 0 },
  { id = "base.shirt_sage",  name = "Sage shirt",     hue = 100, sat = 1.0, swatch = "leaf", price = 40 },
  { id = "base.shirt_rust",  name = "Rust shirt",     hue = 12,  sat = 1.6, swatch = "barn_red", price = 40 },
  { id = "base.shirt_plum",  name = "Plum shirt",     hue = 300, sat = 1.2, swatch = "grape", price = 45 },
  { id = "base.shirt_wheat", name = "Wheat shirt",    hue = 42,  sat = 1.7, swatch = "wheat", price = 45 },
  { id = "base.raincoat_yellow", name = "Yellow raincoat", swatch = "wheat", price = 90,
    sheet = { thea = "base.thea_raincoat" } },
}
