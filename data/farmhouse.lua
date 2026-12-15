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
--   ` = the flight of stairs (walked up)   < = the top of the stairs up
--   > = the stairwell upstairs (step in to go down)
--   $ = broken floorboards: a hole you can't walk over (until it's fixed)
-- Floors: H = wooden boards, j = old lino (kitchen and bathroom)

return {
  floors = {
    -- The ground floor (Hans, 2026-12-15: a cosy one-storey house with a small
    -- attic, so the roof can lift off and show the rooms in place). The plan
    -- is the same size as the house on the farm (10 x 8 tiles, walls
    -- included): src/liftoff.lua lines its way out (E) up with the farm's D.
    -- Along the back, Thea's room and her parents' room; in front, the
    -- bathroom and the open kitchen and living room, with the attic stairs.
    -- Later the house can be renovated and grow (Hans): add rooms here and
    -- the house outside grows with the plan.
    ground = {
      region = "house", w = 10, h = 8,
      rooms = {
        { id = "thea",     x = 2, y = 2, w = 3, h = 2, floor = "H" },   -- Thea's old room
        { id = "parents",  x = 6, y = 2, w = 4, h = 2, floor = "H" },
        { id = "bathroom", x = 2, y = 5, w = 2, h = 3, floor = "j" },
        { id = "kitchen",  x = 5, y = 5, w = 2, h = 3, floor = "j" },   -- open to the living room
        { id = "living",   x = 7, y = 5, w = 3, h = 3, floor = "H" },
      },
      -- gaps in the walls between rooms
      doorways = { { 3, 4 }, { 8, 4 }, { 4, 6 } },
      exit = { 8, 8 },            -- the front door (E)
      -- the attic stairs: Thea walks up the flight (`) from the living room
      -- and steps onto the top (<), where the attic takes over
      flight = { 9, 6 },
      stairs = { 9, 5 },
      things = {
        B = { { 2, 2 }, { 2, 3 } },
        y = { { 6, 2 }, { 6, 3 } },
        q = { { 4, 2 }, { 9, 2 } },
        K = { { 5, 5 } }, u = { { 6, 5 } }, i = { { 7, 5 } },
        T = { { 5, 7 } }, C = { { 6, 7 } },
        o = { { 7, 7 } },
        A = { { 4, 3 }, { 7, 2 }, { 9, 3 } },
        ["{"] = { { 2, 5 }, { 3, 5 } }, ["}"] = { { 2, 7 } }, ["|"] = { { 3, 7 } },
      },
    },
    -- The attic under the roof: one long room over the whole house, shown in
    -- place above the ground floor (which dims while Thea is up here).
    -- Same size as the ground floor, so the two line up.
    upstairs = {
      region = "house_up", w = 10, h = 8,
      rooms = {
        { id = "attic", x = 2, y = 2, w = 8, h = 6, floor = "H" },
      },
      down = { 9, 6 },            -- the stairwell (>), right over the flight: step in to go down
      things = {
        q = { { 2, 2 } }, z = { { 5, 2 }, { 6, 2 } }, T = { { 3, 5 } }, C = { { 3, 6 } },
        ["$"] = { { 6, 5 }, { 7, 5 }, { 6, 6 } },
        -- the rest of Mum and Dad's boxes, stored up here
        A = { { 3, 2 }, { 4, 2 }, { 8, 2 }, { 9, 2 }, { 2, 4 }, { 2, 7 }, { 5, 7 }, { 8, 7 }, { 4, 7 } },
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
    storeys = 1,                  -- (plus the attic under the roof)
    roof = 52,                    -- the roof's rise from the eaves to the ridge (room for the attic)
    overhang = 4,                 -- how far the eaves stick out
    walls = { "cream", "sand_light", "limestone" },        -- siding: top, south face, east face
    roofColour = { "fur_dark", "fur_grey", "bark" },       -- shingles: south slope, north slope, edges
    trim = "fence_dark",
    chimney = { col = 4, row = 3 },                       -- (farm tile, inside the house's footprint)
    -- windows on the south (front) and east walls: tile along the wall, and which storeys
    windows = { south = { 2, 4, 6, 10 }, east = { 2, 5, 7 } },
    door = { col = 9 },           -- the front door: the farm's D
    -- the porch along the front: how deep (pixels), its railing posts, and
    -- the steps (a gap in the railing) in front of the door
    porch = { depth = 18, from = 6, to = 11, steps = 9, height = 5, roofAt = 38 },
  },

  -- What's broken when Thea arrives. kind says how it shows:
  --   rail = a missing railing section (porch tile col), hole = rotten
  --   boards upstairs ($ in the plan), window = a boarded-up window,
  --   shingles = a patch of missing shingles, tub = the bathtub's dry pipes
  wear = {
    { id = "base.porch_rail_west", kind = "rail", col = 7 },
    { id = "base.window_east_up",  kind = "window", wall = "east", at = 5, storey = 1 },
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
