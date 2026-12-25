-- data/outfits.lua: clothes to buy at the general store (village building 1), and
-- change into at the mirror at home (src/mirror.lua).
--
-- A hero wears a top, a bottom, shoes, a hat and an accessory, in any mix. One-piece
-- clothes (overalls, a dress) take the place of the top and the bottom.
-- Every piece is cut from Hans's Gemini paintings (tools/cut_clothes.py) and they're
-- laid over each other once, when something is put on (src/wardrobe.lua).
--
--   id     stable ID (saved), never reuse or rename
--   slot   top, bottom, full (one piece), shoes, hat or extra (accessories)
--   name   shown in the shop
--   say    how a sentence names it, if not the name in small letters
--   piece  its cut-out per hero ID (data/clothes_art.lua, without the hero's name).
--          A hero without one can't buy it.
--   sheet  instead of piece: whole pictures (data/painted.lua) worn as they are, with
--          their own shoes (or bare feet) and no accessories
--   hat    instead of piece: which hat (tools/fit_hats.py, assets/sprites/painted/hats/)
--   hands  whose hands it has: the outfit it was cut from (data/hero_looks.lua)
--   hue    a new colour for the pale blue shirt, degrees round the colour wheel
--          (0 red, 30 orange, 60 yellow, 120 green, 210 blue, 280 purple)
--   sat    how much stronger the colour is than the painted pale blue (1 = same)
--   dye    true: the whole piece is one plain cloth, so all of it takes the new colour, and
--          sat is the colour's own strength (0 grey, 1 strongest)
--   swatch palette colour for the little square of a recoloured shirt
--   price  dollars (prices aren't balanced yet; change freely)
--   start  the farm clothes: owned and worn in saves from before clothes were saved. New
--          games don't have them: the store sells them
--   city   in a new game's bags: the few city clothes they own on the first day
--   arrive what a new game starts in. The top is picked on the New Game page
--          (outfits.cityTops, below)
--   found  a line for the mirror: not sold, and only owned once it's found in the dresser at home
--   free   always owned, but not worn at first
local function both(piece) return { thea = piece, theo = piece } end

local outfits = {
  -- tops
  { id = "base.shirt_sky",   slot = "top", name = "Sky-blue shirt", piece = both("top_shirt"), hands = "tunic", swatch = "lake_light", price = 40, start = true },
  { id = "base.shirt_sage",  slot = "top", name = "Sage shirt", piece = both("top_shirt"), hands = "tunic", hue = 100, sat = 1.0, swatch = "leaf", price = 40 },
  { id = "base.shirt_rust",  slot = "top", name = "Rust shirt", piece = both("top_shirt"), hands = "tunic", hue = 12,  sat = 1.6, swatch = "barn_red", price = 40 },
  { id = "base.shirt_plum",  slot = "top", name = "Plum shirt", piece = both("top_shirt"), hands = "tunic", hue = 300, sat = 1.2, swatch = "grape", price = 45 },
  { id = "base.shirt_wheat", slot = "top", name = "Wheat shirt", piece = both("top_shirt"), hands = "tunic", hue = 42,  sat = 1.7, swatch = "wheat", price = 45 },
  { id = "base.tunic", slot = "top", name = "Cream tunic", piece = both("top_tunic"), hands = "tunic", price = 45 },
  { id = "base.tank_top", slot = "top", name = "Tank top", piece = both("top_tank"), hands = "tank", price = 20 },
  { id = "base.tee", slot = "top", name = "T-shirt", say = "T-shirt", piece = both("top_tee"), hands = "pyjamas", price = 20, city = true },
  { id = "base.hoodie", slot = "top", name = "Hoodie", piece = both("top_hoodie"), hands = "hoodie", price = 45, city = true },
  { id = "base.hoodie_sage", slot = "top", name = "Sage hoodie", piece = both("top_hoodie"), hands = "hoodie", dye = true, hue = 100, sat = 0.24, swatch = "leaf", price = 45 },
  { id = "base.hoodie_rust", slot = "top", name = "Rust hoodie", piece = both("top_hoodie"), hands = "hoodie", dye = true, hue = 14, sat = 0.48, swatch = "barn_red", price = 45 },
  { id = "base.summer_shirt", slot = "top", name = "Summer shirt", piece = { theo = "top_summer_shirt" }, hands = "summer_date", price = 40 },
  { id = "base.jacket", slot = "top", name = "Fall jacket", piece = both("top_jacket"), hands = "spring_date", price = 70, city = true },
  { id = "base.wool_coat", slot = "top", name = "Wool coat", piece = both("top_wool_coat"), hands = "winter_date", price = 100 },
  { id = "base.winter_coat", slot = "top", name = "Winter coat", piece = both("top_winter_coat"), hands = "winter", price = 90 },
  -- (Thea's running and swinging pictures are the wool coat's, in yellow)
  { id = "base.raincoat_yellow", slot = "top", name = "Yellow raincoat", piece = both("top_raincoat"), hands = "raincoat", price = 75 },
  -- bottoms
  { id = "base.trousers", slot = "bottom", name = "Work trousers", piece = both("bottom_trousers"), price = 35, start = true },
  { id = "base.jeans", slot = "bottom", name = "Jeans", piece = both("bottom_jeans"), price = 35, city = true, arrive = true },
  { id = "base.sweatpants", slot = "bottom", name = "Sweatpants", say = "sweatpants", piece = both("bottom_sweatpants"), price = 30, city = true },
  { id = "base.skirt", slot = "bottom", name = "Green skirt", piece = { thea = "bottom_skirt" }, price = 35 },
  { id = "base.slacks", slot = "bottom", name = "Green slacks", piece = { theo = "bottom_slacks" }, price = 35 },
  { id = "base.pyjama_bottoms", slot = "bottom", name = "Pyjama bottoms", piece = both("bottom_pyjamas"), price = 20 },
  -- one piece: takes the place of a top and a bottom
  { id = "base.overalls", slot = "full", name = "Overalls", piece = both("full_overalls"), hands = "overalls", price = 60 },
  { id = "base.plaid_overalls", slot = "full", name = "Plaid and overalls", piece = both("full_plaid"), hands = "plaid", price = 70 },
  { id = "base.coveralls", slot = "full", name = "Coveralls", piece = both("full_coveralls"), hands = "coveralls", price = 75 },
  { id = "base.plaid_dress", slot = "full", name = "Plaid dress", piece = both("full_dress"), hands = "dress", price = 60 },
  { id = "base.summer_date", slot = "full", name = "Summer dress", piece = { thea = "full_summer_date" }, hands = "summer_date", price = 60 },
  { id = "base.hmong", slot = "full", name = "Hmong clothes", say = "Hmong clothes", sheet = both("hmong"), ownHair = true, price = 140 },
  { id = "base.qipao", slot = "full", name = "Jade qipao", sheet = { thea = "qipao" }, price = 140 },
  { id = "base.changshan", slot = "full", name = "Slate changshan", sheet = { theo = "changshan" }, price = 140 },
  { id = "base.hanfu", slot = "full", name = "Hanfu", sheet = both("hanfu"), price = 140 },
  { id = "base.bikini", slot = "full", name = "Two-piece swimsuit", sheet = { thea = "bikini" }, price = 35 },
  { id = "base.swimsuit", slot = "full", name = "One-piece swimsuit", sheet = { thea = "swimsuit" }, price = 35 },
  { id = "base.swim_trunks", slot = "full", name = "Swim trunks", sheet = { theo = "trunks" }, price = 30 },
  { id = "base.towel", slot = "full", name = "Bath towel", sheet = both("towel"), price = 10 },
  { id = "base.underthings", slot = "full", name = "Underthings", sheet = both("underthings"), price = 15 },
  -- shoes
  { id = "base.boots", slot = "shoes", name = "Work boots", piece = both("shoes_boots"), price = 0, start = true, city = true, arrive = true },
  { id = "base.bare_feet", slot = "shoes", name = "Bare feet", piece = both("shoes_bare"), price = 0, free = true },
  { id = "base.slippers", slot = "shoes", name = "Slippers", piece = both("shoes_slippers"), price = 15 },
  { id = "base.sandals", slot = "shoes", name = "Sandals", piece = { thea = "shoes_sandals" }, price = 25 },
  { id = "base.loafers", slot = "shoes", name = "Loafers", piece = { theo = "shoes_loafers" }, price = 40 },
  -- hats: anyone can wear any of them, with anything
  { id = "base.sun_hat", slot = "hat", name = "Sun hat", hat = "sun", price = 25 },
  { id = "base.felt_hat", slot = "hat", name = "Felt hat", hat = "felt", price = 45 },
  { id = "base.flat_cap", slot = "hat", name = "Flat cap", hat = "flatcap", price = 30 },
  { id = "base.bucket_hat", slot = "hat", name = "Bucket hat", hat = "bucket", price = 20 },
  { id = "base.toque", slot = "hat", name = "Striped toque", hat = "toque", price = 20 },
  { id = "base.trapper_hat", slot = "hat", name = "Trapper hat", hat = "trapper", price = 55 },
  -- accessories (jewellery comes later)
  { id = "base.apron", slot = "extra", name = "Mum's apron", say = "canvas apron", piece = both("extra_apron"), price = 0, start = true,
    found = "Mum's apron, folded in the top drawer. I don't remember her ever gardening without it." },
}

-- the kinds, in the order the store and the mirror show them
outfits.slots = {
  { id = "top", name = "Tops" }, { id = "bottom", name = "Bottoms" }, { id = "full", name = "One-piece" },
  { id = "shoes", name = "Shoes" }, { id = "hat", name = "Hats" }, { id = "extra", name = "Accessories" },
}

-- the tops a new game can arrive in, the usual one first
outfits.cityTops = { "base.hoodie", "base.jacket", "base.tee", "base.wool_coat" }

-- Outfits sold before clothes came in pieces (saves up to version 25): what an owner gets instead
outfits.retired = {
  ["base.tank_jeans"]  = { "base.tank_top", "base.jeans" },
  ["base.pyjamas"]     = { "base.tee", "base.pyjama_bottoms", "base.slippers" },
  ["base.summer_date"] = { "base.summer_date", "base.summer_shirt", "base.slacks", "base.sandals", "base.loafers" },
  ["base.spring_date"] = { "base.jacket", "base.skirt", "base.slacks" },
  ["base.winter_date"] = { "base.wool_coat" },
}

return outfits
