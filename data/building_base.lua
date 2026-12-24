-- data/building_base.lua: where each of Gemini's building paintings meets the
-- ground, measured by hand (Claude, 2026-12-08) in the packed pictures'
-- own pixels: the left, front and right corners of the walls' base (porches,
-- eaves and docks stick out past them, as they should).
--   base = { left x, left y, front x, front y, right x, right y }
--   mirrored = true: the painting faces the other way from its summer
--     version (the snowy general store), so it's drawn flipped to match
-- Gemini didn't draw every building at the game's exact angle (the general
-- store and the barn have a flatter left wall). src/world_draw.lua
-- drawBuildingArt stretches and shears each picture (walls stay upright) so
-- its base corners land on the building's footprint diamond.
-- The best footprint for each (columns x rows, so the picture isn't
-- squeezed) is in the "shape" note: left-wall length : right-wall length.
return {
  farmhouse            = { base = { 85, 210, 260, 297, 382, 236 } },   -- shape 7 x 5
  farmhouse_winter     = { base = { 85, 199, 260, 286, 387, 223 } },
  general_store        = { base = { 86, 270, 252, 301, 387, 232 } },   -- shape 6 x 5
  general_store_winter = { base = { 86, 265, 220, 300, 375, 237 }, mirrored = true },
  bakery_cottage       = { base = { 90, 243, 199, 292, 374, 207 } },   -- shape 4 x 6
  barn                 = { base = { 64, 264, 242, 307, 387, 227 } },   -- shape 7 x 6
  barn_winter          = { base = { 50, 262, 222, 320, 398, 245 } },
  boathouse            = { base = { 92, 217, 217, 277, 385, 195 } },   -- shape 4 x 5
  greenhouse           = { base = { 2, 265, 204, 349, 446, 239 } },   -- shape 5 x 6 (see-through: tools/pack_see_through.py)
  greenhouse_winter    = { base = { 2, 269, 204, 350, 446, 239 } },
  poly_tunnel          = { base = { 1, 167, 249, 298, 446, 199 } },    -- shape 7 x 5 (src/yard_draw.lua)
  poly_tunnel_frame    = { base = { 1, 167, 249, 299, 446, 199 } },
  poly_tunnel_winter   = { base = { 30, 151, 248, 265, 422, 177 } },
  lighthouse           = { base = { 145, 576, 233, 620, 322, 576 } },  -- shape 2 x 2 (the round tower)
  -- ChatGPT's town sheets (2026-12-15, art_raw/town_sheets; measured by eye)
  shop_red             = { base = { 35, 320, 250, 420, 435, 330 } },
  bakery_green         = { base = { 37, 385, 287, 470, 430, 400 } },
  cafe_wisteria        = { base = { 69, 370, 284, 470, 434, 400 } },
  house_deck           = { base = { 51, 320, 206, 390, 386, 300 } },
  cottage_sign         = { base = { 30, 330, 205, 390, 345, 330 } },
  shop_twostorey       = { base = { 37, 325, 217, 385, 382, 320 } },
  church               = { base = { 84, 340, 204, 410, 354, 340 } },
  -- the same houses in snow, worked out by tools/pack_game_art.py (winter_homes)
  house_deck_winter     = { base = { 51, 320, 206, 390, 387, 300 } },
  house_awning_winter   = { base = { 44, 409, 204, 499, 394, 409 } },
  shop_twostorey_winter = { base = { 42, 322, 220, 381, 384, 317 } },
  cottage_sign_winter   = { base = { 32, 328, 206, 388, 346, 328 } },
  house_red_winter      = { base = { 24, 370, 232, 455, 393, 375 } },
  church_winter         = { base = { 80, 350, 204, 422, 359, 350 } },
  boathouse_open       = { base = { 70, 220, 170, 265, 385, 200 } },
  lighthouse_rock      = { base = { 160, 430, 245, 460, 330, 430 } },
  house_red            = { base = { 25, 370, 232, 455, 392, 375 } },
  house_awning         = { base = { 44, 410, 204, 500, 394, 410 } },
  -- Gemini's seasonal town (2026-12-15): every season shares its summer base
  g_general_store      = { base = { 8, 300, 150, 352, 440, 262 } },
  g_town_hall          = { base = { 10, 470, 252, 548, 396, 468 } },
  g_apothecary         = { base = { 58, 345, 224, 420, 392, 336 } },
  g_stone_houses       = { base = { 88, 290, 228, 345, 392, 246 } },
  g_fish_shed          = { base = { 100, 250, 250, 310, 410, 230 } },
  g_red_cottage        = { base = { 20, 350, 270, 435, 430, 330 } },   -- filled in by the Mac's edit model
  g_shop_row           = { base = { 8, 330, 130, 390, 442, 272 } },
  g_boathouse          = { base = { 40, 265, 270, 355, 410, 275 } },
  g_yellow_house       = { base = { 30, 380, 240, 465, 390, 380 } },   -- filled in by the Mac's edit model
  g_porch_cottage      = { base = { 12, 282, 182, 382, 396, 300 } },
  -- Hans's Gemini town sheet (2026-12-22, tools/pack_game_art.py; measured by eye).
  -- The front with the door is the left wall. The hardware store's base takes in its porch.
  t_school             = { base = { 20, 330, 202, 410, 431, 300 } },
  t_fire_hall          = { base = { 18, 368, 202, 441, 435, 333 } },
  t_hardware           = { base = { 5, 333, 183, 411, 430, 298 } },
  t_library            = { base = { 12, 357, 204, 437, 435, 328 } },
  t_post_office        = { base = { 20, 312, 213, 397, 427, 292 } },
  t_machine_shed       = { base = { 10, 235, 180, 309, 437, 185 } },
  -- the same six in snow (batch 2), lined up with their summer pictures
  t_school_winter      = { base = { 20, 330, 202, 410, 431, 300 } },
  t_fire_hall_winter   = { base = { 18, 370, 201, 443, 434, 335 } },
  t_hardware_winter    = { base = { 5, 334, 183, 412, 431, 299 } },
  t_library_winter     = { base = { 12, 361, 204, 441, 435, 332 } },
  t_post_office_winter = { base = { 21, 314, 214, 399, 428, 294 } },
  t_machine_shed_winter = { base = { -1, 240, 174, 316, 437, 189 } },
  -- batch 3 (2026-12-22)
  t_chapel             = { base = { 21, 386, 206, 447, 428, 353 } },
  t_chapel_winter      = { base = { 20, 388, 205, 450, 428, 353 } },
  t_cellar             = { base = { 22, 180, 292, 262, 440, 180 } },
  t_ruin               = { base = { 27, 217, 192, 290, 418, 187 } },   -- the burnt barn
  c_pottery            = { base = { 11, 255, 159, 317, 331, 237 } },   -- 5 x 5 (tools/pack_batch10.py)
  c_glassworks         = { base = { 12, 254, 140, 310, 300, 234 } },   -- 4 x 5 (tools/pack_batch10.py)
  c_stonemason         = { base = { 7, 216, 136, 273, 295, 198 } },   -- 4 x 5 (tools/pack_batch10.py)
  c_wheelwright        = { base = { 10, 207, 139, 264, 298, 190 } },   -- 4 x 5 (tools/pack_batch10.py)
  c_township_hall      = { base = { 7, 213, 146, 274, 295, 202 } },   -- 4 x 5 (tools/pack_batch10.py)
  c_feed_store         = { base = { 19, 267, 224, 361, 435, 258 } },   -- 7 x 6 (tools/pack_batch10.py)
  c_pottery_winter     = { base = { 11, 258, 159, 319, 331, 239 } },   -- 5 x 5 (tools/pack_batch10.py)
  c_glassworks_winter  = { base = { 12, 255, 140, 310, 300, 235 } },   -- 4 x 5 (tools/pack_batch10.py)
  c_stonemason_winter  = { base = { 7, 217, 136, 274, 295, 199 } },   -- 4 x 5 (tools/pack_batch10.py)
  c_wheelwright_winter = { base = { 10, 209, 140, 266, 298, 193 } },   -- 4 x 5 (tools/pack_batch10.py)
  c_township_hall_winter = { base = { 7, 214, 146, 276, 295, 204 } },   -- 4 x 5 (tools/pack_batch10.py)
  c_feed_store_winter  = { base = { 19, 269, 224, 363, 435, 260 } },   -- 7 x 6 (tools/pack_batch10.py)
  w_chinese            = { base = { 10, 245, 198, 335, 362, 253 } },   -- 6 x 5 (tools/pack_batch10.py)
  w_swedish            = { base = { 18, 242, 182, 320, 338, 244 } },   -- 5 x 5 (tools/pack_batch10.py)
  w_alpine             = { base = { 51, 325, 253, 418, 435, 330 } },   -- 6 x 6 (tools/pack_batch10.py)
  w_basque             = { base = { 36, 279, 238, 368, 420, 283 } },   -- 6 x 6 (tools/pack_batch10.py)
  w_lebanese           = { base = { 10, 264, 169, 343, 330, 266 } },   -- 5 x 5 (tools/pack_batch10.py)
  -- repainted homes (tools/make_town_homes.py): the post office and the farmhouse in other colours
  h_sage = { base = { 20, 312, 213, 397, 427, 292 } },
  h_sage_winter = { base = { 21, 314, 214, 399, 428, 294 } },
  h_blue = { base = { 20, 312, 213, 397, 427, 292 } },
  h_blue_winter = { base = { 21, 314, 214, 399, 428, 294 } },
  h_butter = { base = { 20, 312, 213, 397, 427, 292 } },
  h_butter_winter = { base = { 21, 314, 214, 399, 428, 294 } },
  h_rose = { base = { 20, 312, 213, 397, 427, 292 } },
  h_rose_winter = { base = { 21, 314, 214, 399, 428, 294 } },
  h_white = { base = { 20, 312, 213, 397, 427, 292 } },
  h_white_winter = { base = { 21, 314, 214, 399, 428, 294 } },
  h_farm_white = { base = { 85, 210, 260, 297, 382, 236 } },
  h_farm_white_winter = { base = { 85, 199, 260, 286, 387, 223 } },
  h_farm_sage = { base = { 85, 210, 260, 297, 382, 236 } },
  h_farm_sage_winter = { base = { 85, 199, 260, 286, 387, 223 } },
  w_chinese_winter     = { base = { 10, 259, 197, 349, 362, 267 } },   -- 6 x 5 (tools/pack_batch10.py)
  w_swedish_winter     = { base = { 18, 255, 182, 333, 338, 257 } },   -- 5 x 5 (tools/pack_batch10.py)
  w_alpine_winter      = { base = { 51, 350, 253, 443, 435, 355 } },   -- 6 x 6 (tools/pack_batch10.py)
  w_basque_winter      = { base = { 36, 299, 237, 388, 420, 303 } },   -- 6 x 6 (tools/pack_batch10.py)
  w_lebanese_winter    = { base = { 10, 283, 170, 362, 330, 284 } },   -- 5 x 5 (tools/pack_batch10.py)
  -- the row on Harbour Street, 6 x 5 tiles (Gemini batch 14, tools/pack_batch14.py)
  m_limestone = { base = { 18, 427, 209, 519, 370, 437 } },
  m_limestone_winter = { base = { 18, 427, 209, 520, 370, 438 } },
  m_red_brick = { base = { 10, 427, 202, 521, 362, 437 } },
  m_red_brick_winter = { base = { 10, 429, 202, 522, 362, 439 } },
  m_mansard_brown = { base = { 10, 319, 202, 411, 362, 330 } },
  m_mansard_brown_winter = { base = { 10, 322, 202, 413, 362, 332 } },
  m_yellow_brick = { base = { 8, 426, 200, 519, 360, 437 } },
  m_yellow_brick_winter = { base = { 9, 427, 200, 519, 361, 437 } },
  -- the townhouses round the square (the same batch)
  m_mansard = { base = { 8, 319, 200, 411, 360, 330 } },
  m_mansard_winter = { base = { 8, 325, 200, 416, 360, 335 } },
  m_dark_stone = { base = { 12, 426, 203, 519, 364, 437 } },
  m_dark_stone_winter = { base = { 11, 429, 202, 522, 363, 440 } },
  m_brown_brick = { base = { 9, 426, 201, 520, 361, 437 } },
  m_brown_brick_winter = { base = { 10, 429, 202, 523, 362, 440 } },
  m_grey_stone = { base = { 10, 427, 202, 521, 362, 438 } },
  m_grey_stone_winter = { base = { 10, 427, 202, 521, 362, 438 } },
  m_porch = { base = { 27, 320, 220, 411, 379, 330 } },
  m_porch_winter = { base = { 27, 320, 220, 411, 379, 330 } },
  -- Gemini's repainted town (2026-12-24, tools/pack_town_repaint.py): painted over our own shape
  -- guides, so at the game's angle; winter shares the summer base. After each: the plot it fits best
  r_inn             = { base = { 45, 335, 241, 428, 437, 332 } },   -- 5 x 5
  r_store           = { base = { 18, 306, 206, 400, 392, 307 } },   -- 5 x 5
  r_hall            = { base = { 17, 457, 226, 554, 435, 450 } },   -- 3 x 3
  r_church          = { base = { 15, 314, 250, 433, 433, 343 } },   -- 5 x 4
  r_barn            = { base = { 15, 287, 243, 396, 438, 300 } },   -- 7 x 6
  r_red_cottage     = { base = { 18, 312, 172, 387, 437, 259 } },   -- 3 x 5
  r_stone_pair      = { base = { 16, 340, 203, 430, 433, 317 } },   -- 4 x 5
  r_bait_shop       = { base = { 66, 202, 312, 323, 437, 263 } },   -- 6 x 3
  r_green_inn       = { base = { 55, 367, 225, 449, 435, 345 } },   -- 4 x 5
  r_winery          = { base = { 58, 378, 187, 441, 437, 315 } },   -- 3 x 6
  r_cider_house     = { base = { 58, 258, 292, 375, 433, 305 } },   -- 5 x 3
  r_boathouse       = { base = { 15, 351, 197, 442, 437, 322 } },   -- 3 x 4
  r_blue_house      = { base = { 12, 319, 241, 432, 433, 338 } },   -- 6 x 5
  r_limestone_house = { base = { 15, 320, 227, 425, 437, 320 } },   -- 5 x 5
  r_brick_house     = { base = { 41, 383, 208, 465, 435, 353 } },   -- 3 x 4
  r_cream_cottage   = { base = { 27, 310, 182, 386, 433, 262 } },   -- 3 x 5
}
