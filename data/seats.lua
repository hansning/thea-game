-- data/seats.lua: which surface is for what on each painted seat.
--
-- Points are pixels in one frame of the painting (from its top left corner), as
-- painted; the game mirrors them when it mirrors the picture. src/sit.lua reads this.
--   surface = the flat part you sit on, corner by corner (for checking: tests/sit.lua)
--   hips    = where on it the hips rest
--   knees   = where the knees come, over the front edge (from behind that is further up)
--   floor   = how far down the picture the ground under the knees is
--   cover   = the part that stands in front of whoever sits there, as pairs of points,
--             top then bottom, from left to right. Only this part is drawn over them.
--   bench   = the seat itself, drawn over shins that hang down behind it (canoe; a
--             chair is simply drawn again)
-- Another chair needs only its own lines here.
return {
  -- on the "base.furniture" sheet
  chair = {                       -- facing us
    surface = { 32, 84, 44, 79, 59, 82, 47, 91 },
    hips = { 47, 84 }, knees = { 37, 89 }, floor = 106,
  },
  chair_back = {                  -- facing away
    surface = { 37, 86, 51, 76, 62, 82, 49, 91 },
    hips = { 50, 84 }, knees = { 60, 79 }, floor = 98,
    cover = { { 30, 60, 30, 72 }, { 35, 62, 36, 88 }, { 42, 65, 42, 90 }, { 52, 68, 51, 92 } },
  },
  -- a pew is longer than a tile and its seat is hidden behind its back, so it's
  -- only a height: how far above the tile's middle you sit, in world pixels
  pew_back = { high = 10.5 },

  -- on the "base.farm_things" sheet: the canoe has two places to sit
  canoe = {
    bow = { surface = { 62, 16, 67, 14, 82, 26, 78, 29 }, hips = { 71, 22 }, knees = { 59, 29 }, floor = 46 },
    stern = { surface = { 19, 36, 24, 33, 40, 47, 34, 50 }, hips = { 29, 41 }, knees = { 43, 34 }, floor = 53,
              bench = { { 17, 36, 17, 38 }, { 24, 32, 24, 43 }, { 34, 40, 34, 51 }, { 41, 46, 41, 49 } } },
    -- its near side, from the rim down
    cover = { { 0, 51, 0, 74 }, { 20, 52, 20, 73 }, { 40, 51, 40, 69 }, { 58, 47, 58, 64 }, { 72, 38, 72, 56 }, { 83, 26, 83, 44 }, { 89, 12, 95, 26 } },
  },
}
