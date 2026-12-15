-- data/farmhouse.lua: Thea's farmhouse, built from parts (Hans, 2026-12-09:
-- "buildings need to be made with parts ... homes built The Sims style, at
-- least simply"). The first building done this way; the others keep their
-- paintings for now.
--
-- One plan gives both the inside and the outside:
--   floors   = each storey's rooms, doorways, stairs and furniture. They're
--              turned into the room layouts in src/map.lua by src/house_plan.lua.
--   outside  = how it looks from the farm: walls, roof, windows, front door,
--              the porch and its railings (which block, except at the steps).
--   wear     = what's broken when Thea moves in (Hans: "home should start
--              somewhat in disrepair"). Each has a stable ID, so fixing it can
--              be saved later (the fix-it list and skills, docs/copilot/05).
--
-- Positions are tiles, counted from the floor's own top-left corner (1, 1),
-- which is its outer wall. Walls are thin and fill every tile no room covers.
--
-- Furniture letters (drawn in src/world_draw.lua HOUSE_THINGS):
--   B = Thea's bed   y = another bed   q = a dresser   z = a bookshelf
--   K = the stove   u = the counter and sink   i = the fridge
--   T = the table   C = a chair   o = the sofa (one letter a tile)
--   A = a box of the parents' things (sorted with A; saved by position, so
--       never move the ground floor's boxes)
--   { = the bathtub (two tiles)   } = the toilet   | = the bathroom sink
--   < = the stairs up   > = the stairs down (in the upper floor's front wall)
--   $ = broken floorboards: a hole you can't walk over (until it's fixed)
-- Floors: H = wooden boards, j = old lino (kitchen and bathroom)

return {
  floors = {
    -- The ground floor. The left 18 columns are the house as it always was
    -- (so the boxes of junk in old saves stay where they were); the bathroom
    -- and the stair hall are on the right.
    ground = {
      region = "house", w = 24, h = 14,
      rooms = {
        { id = "thea",    x = 2,  y = 2, w = 4,  h = 4, floor = "H" },   -- Thea's old room
        { id = "parents", x = 7,  y = 2, w = 5,  h = 4, floor = "H" },
        { id = "spare",   x = 13, y = 2, w = 5,  h = 4, floor = "H" },
        { id = "bathroom", x = 19, y = 2, w = 5, h = 4, floor = "j" },
        { id = "kitchen", x = 2,  y = 7, w = 6,  h = 7, floor = "j" },   -- open to the living room
        { id = "living",  x = 8,  y = 7, w = 10, h = 7, floor = "H" },
        { id = "hall",    x = 19, y = 7, w = 5,  h = 7, floor = "H" },   -- the stairs go up from here
      },
      -- gaps in the walls between rooms
      doorways = { { 3, 6 }, { 9, 6 }, { 15, 6 }, { 21, 6 }, { 18, 10 }, { 18, 11 } },
      exit = { 10, 14 },          -- the front door (E)
      stairs = { 22, 7 },         -- the foot of the stairs (<)
      things = {
        B = { { 2, 2 }, { 2, 3 } },
        y = { { 7, 2 }, { 7, 3 }, { 13, 2 }, { 13, 3 } },
        q = { { 5, 2 }, { 11, 2 }, { 17, 2 } },
        K = { { 2, 8 } }, u = { { 2, 9 }, { 2, 10 } }, i = { { 2, 11 } },
        T = { { 5, 10 } }, C = { { 5, 11 } },
        z = { { 15, 8 } }, o = { { 11, 9 }, { 12, 9 }, { 13, 9 } },
        A = { { 4, 3 }, { 5, 3 }, { 10, 3 }, { 11, 3 }, { 14, 3 }, { 15, 3 }, { 16, 3 }, { 17, 3 },
              { 5, 4 }, { 11, 4 }, { 14, 4 }, { 15, 4 }, { 16, 4 }, { 7, 5 }, { 13, 5 }, { 14, 5 },
              { 17, 9 }, { 16, 10 }, { 17, 10 }, { 11, 12 }, { 15, 12 } },
        ["{"] = { { 19, 2 }, { 20, 2 } }, ["}"] = { { 23, 2 } }, ["|"] = { { 23, 4 } },
      },
    },
    -- Upstairs (Hans: "home needs ... upstairs"): a landing under the eaves,
    -- the attic room and a sewing room, and a patch of rotten boards.
    upstairs = {
      region = "house_up", w = 17, h = 10,
      rooms = {
        { id = "attic",   x = 2,  y = 2, w = 8,  h = 3, floor = "H" },
        { id = "sewing",  x = 11, y = 2, w = 6,  h = 3, floor = "H" },
        { id = "landing", x = 2,  y = 6, w = 15, h = 4, floor = "H" },
      },
      doorways = { { 5, 5 }, { 13, 5 } },
      down = { 9, 10 },           -- the top of the stairs (>), in the front wall
      things = {
        q = { { 2, 2 } }, z = { { 7, 2 }, { 16, 2 } }, T = { { 13, 3 } }, C = { { 13, 4 } },
        ["$"] = { { 14, 7 }, { 15, 7 }, { 14, 8 } },
      },
    },
  },

  -- The outside, on the farm: the walls stand on the house's X tiles in
  -- src/map.lua FARM. Heights are in screen pixels at world scale (Thea is 48).
  outside = {
    -- ComfyUI's painting of the outside (Hans 2026-12-14, the watercolour look):
    -- made from the game's own baked house (tools/farmhouse_guide.py, then
    -- tools/pack_farmhouse.py), so it only fits while the house keeps this
    -- size and spot. x0, y0 = its top-left corner in screen units, w, h = its
    -- size in screen units (the picture is twice that). If the plan changes
    -- and the box no longer matches, the game draws the parts instead.
    painted = { file = "assets/sprites/painted/farmhouse.png", x0 = -95, y0 = -125, w = 221, h = 257 },
    storey = 40,                  -- one floor's height
    storeys = 2,
    roof = 34,                    -- the roof's rise from the eaves to the ridge
    overhang = 4,                 -- how far the eaves stick out
    walls = { "cream", "sand_light", "limestone" },        -- siding: top, south face, east face
    roofColour = { "fur_dark", "fur_grey", "bark" },       -- shingles: south slope, north slope, edges
    trim = "fence_dark",
    chimney = { col = 5, row = 2 },                       -- (farm tile, inside the house's footprint)
    -- windows on the south (front) and east walls: tile along the wall, and which storeys
    windows = { south = { 1, 3, 5, 6 }, east = { 2, 4 } },
    door = { col = 6 },           -- the front door: the farm's D
    -- the porch along the front: how deep (pixels), its railing posts, and
    -- the steps (a gap in the railing) in front of the door
    porch = { depth = 18, from = 3, to = 8, steps = 6, height = 5, roofAt = 38 },
  },

  -- What's broken when Thea arrives. kind says how it shows:
  --   rail = a missing railing section (porch tile col), hole = rotten
  --   boards upstairs ($ in the plan), window = a boarded-up window,
  --   shingles = a patch of missing shingles, tub = the bathtub's dry pipes
  wear = {
    { id = "base.porch_rail_west", kind = "rail", col = 4 },
    { id = "base.window_east_up",  kind = "window", wall = "east", at = 4, storey = 2 },
    { id = "base.roof_patch",      kind = "shingles", at = 0.3 },
    { id = "base.attic_boards",    kind = "hole" },
    { id = "base.bath_pipes",      kind = "tub" },
  },

  -- what Thea notices when she looks (A) at the new parts
  looks = {
    ["{"] = "The old clawfoot tub. The taps cough and spit rust, then nothing. The pipes need work.",
    ["}"] = "The toilet works, at least. Small mercies.",
    ["|"] = "A little sink with a cracked mirror over it. Mum's hairpins are still in the dish.",
    ["<"] = "The stairs up to the attic. The third step creaks, like always.",
    ["$"] = "Rotten floorboards, soft as cake. Someone has strung a rope across. Better not.",
  },
}
