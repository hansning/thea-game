-- data/looks.lua: skin tones and hair colours for the hero (New Game, and
-- "Change hero" in the pause menu while testing).
--
-- The game recolours the hero's painted pictures once, when a look is picked
-- (src/wardrobe.lua), so every pose matches with no new art. Which pixels are
-- hair and which are skin comes from the little masks in assets/sprites/masks/
-- (made by tools/make_hero_masks.py).
--
--   id      stable ID (saved), never reuse or rename
--   name    shown when picking
--   colour  the middle tone, red green blue (0 to 1); light and shade come
--           from the painting. nil = as painted. These are painted-sprite
--           colours, so they don't have to be in data/palette.lua.
--   swatch  the dot shown beside the painted one
-- The first of each list is the picture exactly as painted.
return {
  skin = {
    { id = "base.skin_painted",  name = "Peach",     swatch = { 0.95, 0.77, 0.61 } },
    { id = "base.skin_porcelain", name = "Porcelain", colour = { 0.95, 0.80, 0.71 } },
    { id = "base.skin_golden",   name = "Golden",    colour = { 0.89, 0.70, 0.49 } },
    { id = "base.skin_tan",      name = "Tan",       colour = { 0.77, 0.56, 0.40 } },
    { id = "base.skin_brown",    name = "Brown",     colour = { 0.59, 0.40, 0.28 } },
    { id = "base.skin_deep",     name = "Deep brown", colour = { 0.42, 0.28, 0.21 } },
  },
  -- haircuts, by hero: the name each sees (no name = not theirs). file = its pictures
  -- (tools/fit_hair.py); the first is the hair the outfits were painted with.
  style = {
    { id = "base.style_painted",  thea = "High ponytail", theo = "Short and messy" },
    { id = "base.style_low_ponytail", thea = "Low ponytail", file = "low_ponytail" },
    { id = "base.style_braid",    thea = "Braid",      file = "braid" },
    { id = "base.style_bob",      thea = "Bob",        file = "bob" },
    { id = "base.style_pixie",    thea = "Pixie cut",  file = "pixie" },
    { id = "base.style_side_part", theo = "Side part", file = "side_part" },
    { id = "base.style_curls",    theo = "Curls",      file = "curls" },
  },
  hair = {
    { id = "base.hair_painted",  name = "Chestnut",  swatch = { 0.52, 0.29, 0.19 } },
    { id = "base.hair_black",    name = "Black",     colour = { 0.17, 0.16, 0.19 } },
    { id = "base.hair_brown",    name = "Dark brown", colour = { 0.32, 0.22, 0.16 } },
    { id = "base.hair_blonde",   name = "Blonde",    colour = { 0.84, 0.68, 0.40 } },
    { id = "base.hair_red",      name = "Copper",    colour = { 0.64, 0.32, 0.17 } },
    { id = "base.hair_grey",     name = "Silver",    colour = { 0.70, 0.70, 0.72 } },
  },
}
