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
--   A = a box of the parents' things (sorted with A; saved by position:
--       src/house.lua carries old saves over if boxes move)
--   { = the bathtub (two tiles)   } = the toilet   | = the bathroom sink
--   " = the shower   @ = the fireplace
--   ` = the flight of stairs (walked up)   < = the top of the stairs up
--   > = the stairwell upstairs (step in to go down)
--   $ = broken floorboards: a hole you can't walk over (until it's fixed)
-- Floors: H = wooden boards, j = old lino (kitchen and bathroom)

return {
  floors = {
    -- Hans, 2026-12-15: a small two-storey farmhouse, 6 x 6 tiles (walls
    -- included), about the scale of the town's houses, so the roof can lift
    -- off and show each floor in place (src/liftoff.lua lines the way out (E)
    -- up with the farm's D). Downstairs is one great room: the kitchen and
    -- the fireplace along the back, a sofa and table, and the stairs up the left wall. Upstairs, the
    -- den at the top of the stairs leads to the bedroom and a four-piece
    -- bathroom (tub, shower, toilet, sink), all open under the roof.
    -- Later the house can be renovated and grow (Hans): add rooms here and
    -- the house outside grows with the plan.
    ground = {
      region = "house", w = 6, h = 6,
      rooms = {
        { id = "great", x = 2, y = 2, w = 4, h = 4, floor = "H" },
        { id = "kitchen", x = 2, y = 2, w = 3, h = 1, floor = "j" },      -- lino along the back
      },
      exit = { 4, 6 },            -- the front door (E)
      -- the stairs: Thea walks up the flight (`) and steps onto the top (<),
      -- where the upstairs takes over
      -- (Hans, 2026-12-22: against the wall. In column 1 they stand right
      -- against the left wall, in the gap the thin wall leaves: map.onWall)
      flight = { 1, 4 },
      stairs = { 1, 3 },
      things = {
        -- against the back wall: the fridge in the corner, the sink under
        -- the window, then the two warm things side by side
        i = { { 2, 1 } }, u = { { 3, 1 } }, K = { { 4, 1 } }, ["@"] = { { 5, 1 } },
        -- (Hans 2026-12-23: the armchair alone in the middle of the room was
        -- "nonsensical"; now it stands by the hearth, and the table is by the
        -- kitchen: "it should be close to the kitchen")
        o = { { 5, 3 } },                                         -- Dad's armchair, at the fireside
        T = { { 3, 3 } }, C = { { 3, 4 } },                       -- the table by the kitchen, a chair drawn up
        A = { { 2, 3 }, { 2, 4 } },                               -- waiting at the side of the stairs
      },
    },
    upstairs = {
      region = "house_up", w = 6, h = 6,
      rooms = {
        { id = "bedroom",  x = 2, y = 2, w = 1, h = 3, floor = "H" },
        { id = "bathroom", x = 3, y = 2, w = 3, h = 3, floor = "j" },
        { id = "den",      x = 2, y = 5, w = 4, h = 1, floor = "H" },   -- along the front, past the stairwell
      },
      down = { 1, 4 },            -- the stairwell (>), right over the flight: step in to go down
      things = {
        B = { { 2, 2 }, { 2, 3 } }, q = { { 2, 1 } },             -- the bed in the corner, a dresser beside it
        -- the bathroom: sink under the window, toilet and shower along the
        -- back wall (the shower slides into the corner: map.cornerSlide), the tub along the low right wall
        ["|"] = { { 3, 1 } }, ["}"] = { { 4, 1 } }, ['"'] = { { 5, 1 } }, ["{"] = { { 5, 3 }, { 5, 4 } },
        z = { { 1, 5 } }, C = { { 2, 5 } }, A = { { 4, 5 }, { 5, 5 } },   -- a reading corner, one more box,
        -- and another behind it in the corner: usually the last (Dad's old overalls, data/opening.lua)
      },
    },
  },

  -- The outside, on the farm: the walls stand on the house's X tiles in
  -- src/map.lua FARM. Heights are in screen pixels at world scale (Thea is 48).
  outside = {
    -- The outside, put together from Hans's flat Gemini panels by
    -- tools/build_farmhouse.py (2026-12-21) for a house of cols x rows tiles.
    -- left, top = the picture's top-left corner in screen units from the
    -- house's back corner; w, h = its size (the picture is twice that).
    -- If the plan is another size, the game draws the plain parts instead,
    -- until the script is run again with the new size.
    -- farmhouse_mended.png beside it is the same house with everything fixed.
    painted = { file = "assets/sprites/painted/farmhouse.png", cols = 6, rows = 6,
                left = -124, top = -140, w = 234, h = 262 },
    storey = 32,                  -- one floor's height (doors about the town's height)
    storeys = 2,
    roof = 34,                    -- the roof's rise from the eaves to the ridge
    overhang = 4,                 -- how far the eaves stick out
    walls = { "cream", "sand_light", "limestone" },        -- siding: top, south face, east face
    roofColour = { "fur_dark", "fur_grey", "bark" },       -- shingles: south slope, north slope, edges
    trim = "fence_dark",
    chimney = { col = 22, row = 17 },                       -- over the fireplace                       -- (farm tile, inside the house's footprint)
    -- windows on the south (front) and east walls: tile along the wall, and which storeys
    windows = { south = { 2, 6 }, east = { 2, 5 } },
    door = { col = 24 },           -- the front door: the farm's D
    -- the porch along the front: how deep (pixels), its railing posts, and
    -- the steps (a gap in the railing, two tiles wide so the door shows) in front of the door
    porch = { depth = 16, from = 21, to = 26, steps = 24, stepsTo = 25, height = 5, roofAt = 30 },
  },

  -- What's broken when Thea arrives. kind says how it shows:
  --   rail = a missing railing section (porch tile col), hole = rotten
  --   boards upstairs ($ in the plan), window = a boarded-up window,
  --   shingles = a patch of missing shingles, tub = the bathtub's dry pipes
  wear = {
    { id = "base.porch_rail_west", kind = "rail", col = 22 },
    { id = "base.window_east_up",  kind = "window", wall = "east", at = 2, storey = 2 },
    { id = "base.roof_patch",      kind = "shingles", at = 0.3 },
    { id = "base.attic_boards",    kind = "hole" },
    { id = "base.bath_pipes",      kind = "tub" },
  },

  -- what Thea notices when she looks (A) at the new parts
  looks = {
    ["{"] = "The old clawfoot tub. The taps cough and spit rust, then nothing. The pipes need work.",
    ["}"] = "The toilet works, at least. Small mercies.",
    ["|"] = "A little sink with a cracked mirror over it. Mum's hairpins are still in the dish.",
    ["<"] = "The stairs up. The third step creaks, like always.",
    ["@"] = "The old stone fireplace. Dad built a fire here every Christmas Eve.",
    ['"'] = "The shower. Mum hung a fern in here so it felt like rain.",
    ["$"] = "Rotten floorboards, soft as cake. Someone has strung a rope across. Better not.",
  },
}
