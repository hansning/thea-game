-- data/building_art.lua: Gemini's painted buildings, measured by
-- tools/pack_buildings.py (don't edit the numbers by hand: run the tool).
-- front = the front corner in the picture (where it meets the ground);
-- left, right = the picture's painted edges. The game fits each picture
-- onto its building's footprint (src/world_draw.lua drawBuildingArt).
-- Which building uses which picture: "art" in data/village.lua and
-- data/places.lua (art_flip = true mirrors it, for variety).
return {
  bakery_cottage = { file = "buildings/bakery_cottage.png", front = { 199, 294 }, left = 63, right = 382 },
  barn = { file = "buildings/barn.png", front = { 243, 309 }, left = 44, right = 401 },
  barn_winter = { file = "buildings/barn_winter.png", front = { 223, 322 }, left = 33, right = 414 },
  boathouse = { file = "buildings/boathouse.png", front = { 177, 313 }, left = 46, right = 398 },
  farmhouse = { file = "buildings/farmhouse.png", front = { 218, 313 }, left = 46, right = 395 },
  farmhouse_winter = { file = "buildings/farmhouse_winter.png", front = { 220, 314 }, left = 59, right = 389 },
  general_store = { file = "buildings/general_store.png", front = { 240, 311 }, left = 60, right = 391 },
  general_store_winter = { file = "buildings/general_store_winter.png", front = { 187, 312 }, left = 54, right = 393 },
  greenhouse = { file = "buildings/greenhouse.png", front = { 185, 314 }, left = 49, right = 398 },
  lighthouse = { file = "buildings/lighthouse.png", front = { 148, 647 }, left = 71, right = 322 },
}
