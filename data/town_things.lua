-- data/town_things.lua: the small things that stand around Bramblewick:
-- barrels, crates, flower planters, café tables (Hans, 2026-12-23: "individual
-- elements dotted around town", and solid). Add a line to "list" to put
-- another one out; src/map.lua makes each one solid, src/town_things.lua draws it.
--
-- kinds: w, d = how much ground it covers, in world pixels (a tile is 24):
--   w along the columns (its left side on screen), d along the rows
--   sheet, pose = its picture (data/painted.lua). A mirrored one (flip) swaps w and d.
-- list: { kind, x, y } in tiles from the village's top-left corner, like the
--   villagers' spots: the middle of the thing. flip = true mirrors it.
return {
  kinds = {
    barrel  = { sheet = "base.town_things", pose = "barrel", w = 13, d = 13 },
    pears   = { sheet = "base.town_things", pose = "pears", w = 31, d = 17 },     -- a tilted fruit crate
    greens  = { sheet = "base.town_things", pose = "greens", w = 31, d = 18 },    -- a crate of vegetables
    crate   = { sheet = "base.town_things", pose = "crate", w = 23, d = 22 },
    planter = { sheet = "base.town_things", pose = "planter", w = 19, d = 34 },
    trap    = { sheet = "base.town_things", pose = "trap", w = 18, d = 34 },      -- a fish trap
    basket  = { sheet = "base.town_things", pose = "basket", w = 13, d = 13 },    -- net floats in a basket
    table   = { sheet = "base.furniture", pose = "table", w = 22, d = 22 },
    chair   = { sheet = "base.furniture", pose = "chair", w = 12, d = 12 },
  },
  list = {
    -- Main Street, west to east: the general store, the post office, the café
    -- (two tables out front), the bookbinder's, the hardware store, the tailor's
    { "crate", 24.4, 25.4 }, { "barrel", 24.5, 26.4 },
    { "planter", 32.2, 26.4, flip = true }, { "planter", 36.6, 25.2 },
    { "table", 45.5, 27.3 }, { "chair", 44.6, 27.4 }, { "chair", 45.5, 26.4 },
    { "table", 47.5, 27.4 }, { "chair", 46.6, 27.5 },
    { "planter", 68.6, 25.6 },
    { "crate", 82.6, 24.6 }, { "crate", 82.6, 23.4 }, { "barrel", 82.5, 25.5 },
    { "planter", 88.5, 25.0 },
    -- the green: fruit, crates and barrels beside the market stalls
    { "pears", 50.1, 35.6 }, { "barrel", 49.4, 36.5 }, { "crate", 55.5, 34.6 },
    { "greens", 61.5, 36.5 }, { "crate", 61.6, 40.5 }, { "barrel", 62.4, 39.5 },
    -- Water Street: the inn, the library, the apothecary, the cobbler's
    { "barrel", 26.5, 44.4 }, { "barrel", 26.5, 43.6 }, { "planter", 26.6, 42.0 },
    { "planter", 36.5, 44.0 },
    { "pears", 38.6, 45.4 }, { "barrel", 45.5, 44.5 },
    { "barrel", 70.4, 44.4 },
    -- rain barrels and planters by people's homes
    { "barrel", 28.5, 9.4 }, { "planter", 44.5, 9.0 }, { "barrel", 54.5, 9.4 }, { "planter", 71.6, 9.0 },
    { "barrel", 86.5, 8.4 }, { "planter", 5.5, 24.5 }, { "barrel", 16.5, 24.4 },
    { "planter", 99.5, 25.0 }, { "barrel", 115.5, 24.4 }, { "barrel", 33.5, 53.4 }, { "planter", 44.5, 54.0 },
    { "barrel", 62.5, 55.4 }, { "planter", 73.5, 55.0 }, { "barrel", 25.5, 66.4 }, { "planter", 63.5, 65.0 },
    { "planter", 119.5, 42.5 },
    -- the waterfront: traps and net floats by the dock and the fisherman's cottage
    { "trap", 57.4, 76.6 }, { "trap", 57.4, 78.4 }, { "basket", 62.5, 76.5 },
    { "trap", 123.5, 80.0 }, { "basket", 122.6, 81.6 }, { "barrel", 123.5, 78.5 },
  },

  -- The market stalls ("!" on the map) cover 2 x 2 tiles (the "!" is the front corner):
  -- what each one covers, in pixels from its tile's top-left corner
  stall = { -24, -24, 24, 24 },

  -- Things painted into the building pictures that stick out past the walls
  -- (porches, lean-tos, barrels), by picture name: also solid. from, to = how
  -- far along that wall (0 to 1, from its far end to the building's front
  -- corner); out = how far it sticks out, for a building 5 x 5 tiles.
  -- front = the wall with the door (left on screen), side = the right-hand one.
  painted = {
    g_apothecary    = { side = { { 0, 0.69, 1.5 } } },
    g_general_store = { side = { { 0, 1, 2.1 } } },
    g_shop_row      = { side = { { 0.03, 0.97, 0.6 } } },
    g_town_hall     = { front = { { 0.68, 1, 0.8 } }, side = { { 0, 1, 0.9 } } },
    g_yellow_house  = { front = { { 0, 0.35, 0.8 }, { 0.55, 0.95, 0.8 } }, side = { { 0, 0.15, 1.1 }, { 0.6, 0.97, 0.8 } } },
    g_stone_houses  = { front = { { 0.7, 1, 0.6 } }, side = { { 0, 0.3, 1 }, { 0.45, 0.85, 0.8 } } },
    bakery_cottage  = { front = { { 0.1, 0.45, 0.7 } } },
    -- the townhouses' outside stairs, and one porch's posts
    m_mansard       = { front = { { 0.62, 1, 0.55 } } },
    m_dark_stone    = { front = { { 0.62, 1, 0.55 } } },
    m_porch         = { front = { { 0, 0.6, 0.9 }, { 0.6, 1, 0.55 } } },
    m_mansard_brown = { front = { { 0.62, 1, 0.55 } } },
    m_limestone     = { front = { { 0.62, 1, 0.55 } } },
    m_yellow_brick  = { front = { { 0.62, 1, 0.55 } } },
    -- the porch, either side of the steps
    farmhouse       = { front = { { 0, 0.25, 1.2 }, { 0.62, 0.97, 1.2 } } },
    h_farm_white    = { front = { { 0, 0.25, 1.2 }, { 0.62, 0.97, 1.2 } } },
    h_farm_sage     = { front = { { 0, 0.25, 1.2 }, { 0.62, 0.97, 1.2 } } },
  },
}
