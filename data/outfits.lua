-- data/outfits.lua: clothes to buy at the general store (village building 1).
--
-- For now an outfit is a new colour for the shirt: the game recolours the
-- hero's painted pictures when it's put on (src/wardrobe.lua), so every pose
-- (walking, watering, each tool) works in every colour with no new art.
--
-- An outfit with a new shape (a coat, a dress) has its own pictures instead, for
-- every walk, run and tool pose (tools/pack_hero_looks.py, data/painted.lua).
-- To add one: pack its two paintings, then add a line below.
--
--   id     stable ID (saved), never reuse or rename
--   name   shown in the shop
--   hue    the shirt's new colour, degrees round the colour wheel
--          (0 red, 30 orange, 60 yellow, 120 green, 210 blue, 280 purple);
--          nil = the shirt as painted
--   sat    how much stronger the colour is than the painted pale blue (1 = same)
--   swatch palette colour for the little square in the shop
--   say    how a sentence names it, if not the name in small letters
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
  -- Hans's outfits, painted with Gemini (2026-12-22)
  { id = "base.tunic", name = "Work tunic", swatch = "lake_light", price = 45,
    sheet = { thea = "base.look_thea_tunic", theo = "base.look_theo_tunic" } },
  { id = "base.tank_jeans", name = "Tank top and jeans", swatch = "lake", price = 40,
    sheet = { thea = "base.look_thea_tank", theo = "base.look_theo_tank" } },
  { id = "base.overalls", name = "Overalls", swatch = "lake_dark", price = 60,
    sheet = { thea = "base.look_thea_overalls", theo = "base.look_theo_overalls" } },
  { id = "base.plaid_overalls", name = "Plaid shirt and overalls", swatch = "apple", price = 70,
    sheet = { thea = "base.look_thea_plaid", theo = "base.look_theo_plaid" } },
  { id = "base.coveralls", name = "Coveralls", swatch = "leaf", price = 75,
    sheet = { thea = "base.look_thea_coveralls", theo = "base.look_theo_coveralls" } },
  { id = "base.plaid_dress", name = "Plaid dress", swatch = "lake", price = 60,
    sheet = { thea = "base.look_thea_dress", theo = "base.look_theo_dress" } },
  { id = "base.raincoat_yellow", name = "Yellow raincoat", swatch = "wheat", price = 90,
    sheet = { thea = "base.look_thea_raincoat", theo = "base.look_theo_raincoat" } },
  { id = "base.winter_coat", name = "Winter coat", swatch = "barn_red", price = 110,
    sheet = { thea = "base.look_thea_winter", theo = "base.look_theo_winter" } },
  { id = "base.pyjamas", name = "Pyjamas", swatch = "cream", price = 35,
    sheet = { thea = "base.look_thea_pyjamas", theo = "base.look_theo_pyjamas" } },
  { id = "base.summer_date", name = "Summer date clothes", swatch = "rosecoat", price = 80,
    sheet = { thea = "base.look_thea_summer_date", theo = "base.look_theo_summer_date" } },
  { id = "base.spring_date", name = "Spring and fall date clothes", swatch = "carrot_dark", price = 90,
    sheet = { thea = "base.look_thea_spring_date", theo = "base.look_theo_spring_date" } },
  { id = "base.winter_date", name = "Winter date clothes", swatch = "thea_dark", price = 120,
    sheet = { thea = "base.look_thea_winter_date", theo = "base.look_theo_winter_date" } },
  { id = "base.hmong", name = "Hmong clothes", say = "Hmong clothes", swatch = "grape", price = 140,
    sheet = { thea = "base.look_thea_hmong", theo = "base.look_theo_hmong" } },
  { id = "base.qipao", name = "Jade qipao", swatch = "leaf_dark", price = 140,
    sheet = { thea = "base.look_thea_qipao" } },
  { id = "base.changshan", name = "Slate changshan", swatch = "lake_dark", price = 140,
    sheet = { theo = "base.look_theo_changshan" } },
  { id = "base.hanfu", name = "Hanfu", swatch = "rosecoat", price = 140,
    sheet = { thea = "base.look_thea_hanfu", theo = "base.look_theo_hanfu" } },
  { id = "base.bikini", name = "Two-piece swimsuit", swatch = "lake", price = 35,
    sheet = { thea = "base.look_thea_bikini" } },
  { id = "base.swimsuit", name = "One-piece swimsuit", swatch = "lake", price = 35,
    sheet = { thea = "base.look_thea_swimsuit" } },
  { id = "base.swim_trunks", name = "Swim trunks", swatch = "lake", price = 30,
    sheet = { theo = "base.look_theo_trunks" } },
  { id = "base.towel", name = "Bath towel", swatch = "cream", price = 10,
    sheet = { thea = "base.look_thea_towel", theo = "base.look_theo_towel" } },
  { id = "base.underthings", name = "Plain underthings", swatch = "cream", price = 15,
    sheet = { thea = "base.look_thea_underthings", theo = "base.look_theo_underthings" } },
}
