-- data/palette.lua: the ONE set of colours the whole game uses.
-- Warm Prince Edward County tones: sandy dunes, limestone, barn red,
-- vineyards, lavender, Lake Ontario blues, autumn maples and golden fields.
--
-- Rule: never type a colour straight into game code. Pick a name from here,
-- so every screen and every future piece of pixel art matches.
-- 42 colours (keep it under 48). Values are hex codes, like in a paint program.

local hex = {
  rosecoat = "ffadd4",
  ambercoat = "ffb35c",
  icecoat = "83dfff",
  -- Darks and neutrals (outlines, shadows, text)
  ink          = "2b1e1a",  -- warm near-black for outlines
  bark         = "4a3428",
  driftwood    = "7a6152",
  limestone    = "b8ab98",  -- County limestone walls
  sand_light   = "efe2c4",  -- Sandbanks dunes, highlights
  cream        = "fbf4e4",  -- paper white, text

  -- Soil and wood
  soil_dark    = "5a3b26",  -- freshly turned plot
  soil         = "7d5535",  -- dirt path
  soil_light   = "9c7048",
  fence_dark   = "6e4a2e",
  fence        = "a67c52",  -- split-rail fence
  fence_light  = "c9a274",

  -- Grass and leaves
  grass_dark   = "4f7a3a",
  grass        = "6f9a48",  -- main field green, slightly golden
  grass_light  = "93b75c",
  leaf_dark    = "3e6b34",
  leaf         = "5f8f3e",
  sprout       = "a9cf6a",

  -- Fields and harvest
  wheat_dark   = "b8893a",
  wheat        = "dcb25a",  -- golden hay fields
  wheat_light  = "f0d58c",
  carrot_dark  = "c25a1f",
  carrot       = "e57c2c",
  pumpkin      = "f09a3e",

  -- Barns, apples and maples
  barn_dark    = "7c2a22",
  barn_red     = "a8392b",  -- classic red barn
  apple        = "cf4a35",
  maple        = "e0683a",

  -- Vineyard and lavender
  grape_dark   = "4a2c48",
  grape        = "6e3f63",
  lavender     = "9a7bb0",  -- County lavender farms
  lavender_light = "c3add3",

  -- Lake and sky
  lake_deep    = "3f687e",  -- deep water off a painted shore
  lake_dark    = "5a8aa3",  -- (paler for the watercolour look, Hans 2026-12-14)
  lake         = "88b4c6",  -- Lake Ontario
  lake_light   = "bcd7df",
  sky          = "b9d4d6",

  -- Creatures and people
  fur_grey     = "8a8580",  -- raccoon
  fur_dark     = "4d4845",
  skin         = "e8c4a0",
  skin_shade   = "c99a78",  -- shadow side of faces and hands
  thea         = "c84f6a",  -- Thea's raspberry jacket
  thea_dark    = "93354d",  -- jacket shadow
}

-- Turn the hex codes into the 0-to-1 numbers LÖVE uses.
local palette = {}
for name, code in pairs(hex) do
  palette[name] = {
    tonumber(code:sub(1, 2), 16) / 255,
    tonumber(code:sub(3, 4), 16) / 255,
    tonumber(code:sub(5, 6), 16) / 255,
  }
end

-- Use like: love.graphics.setColor(palette.get("grass"))
-- A typo gives a clear error instead of a silent wrong colour.
function palette.get(name, alpha)
  local c = palette[name]
  assert(c, "No colour called '" .. tostring(name) .. "' in data/palette.lua")
  return c[1], c[2], c[3], alpha or 1
end

return palette
