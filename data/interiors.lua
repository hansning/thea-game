-- data/interiors.lua: town buildings Thea can walk into (Hans, 2026-12-22).
-- Each one's roof lifts off like the farmhouse's (src/liftoff.lua): the room
-- is drawn right where the building stands, at the same size. So the room
-- is exactly the building's footprint on the town map: the back and side
-- walls run along its edges, and the front wall (with the way out) is its
-- front row. A building 3 tiles wide and 6 deep has a floor of 3 x 5.
-- Hans: start with the shops and public places; every home comes later
-- (a townhouse is meant to be smaller inside than the farmhouse).
--
--   building = the building's id in data/village.lua (numbered buildings), or
--   at       = { col, row } its top-left tile, like data/village.lua "more"
--   place    = a place in data/places.lua instead of the village, and number = its building there, or
--   region   = the room's name in src/map.lua (one word, never changed: saves use it)
--   door     = which column of the front row the door is in, counted from the
--              left (1 = the first); the middle if left out. The front row is the
--              one facing down-left on screen.
--   floor    = the floor letter ("H" planks; "j" tiles)
--   walls    = three palette colours for the walls: top, light side, dark side
--   things   = furniture, by letter, at { col, row } on the floor: col 1 is
--              the left, row 1 the back. The front row is the wall, so a
--              floor has one row fewer than the building is deep.
--   shelves  = which painted shelves ")" shows, taken in turn: goods, tools, bread,
--              herbs, cloth, boots, mail, drawers, bottles, grocery (src/furniture.lua)
--   counter  = which painted counter "(" shows: counter (plain), counter_till
--              or counter_apothecary
--     ( = a shop counter (A here = what the building's front used to do: the
--         shop menu while it's open)
--     ) = shelves of goods    z = a bookshelf    T = a table    C = a chair
local interiors = {
  rooms = {
    -- On the farm (Hans 2026-12-22; the farm's layout: docs/current_state.md).
    -- farm = its number on the farm map (data/places.lua farmBuildings). Its door
    -- is the "D" drawn in Tiled. rows = the floor written out, back row first.
    -- The barn, 7 x 6: an earth floor (x) with a plank aisle (H) up the middle,
    -- stalls waiting for animals, hay (%), a feed trough (_) and nesting boxes (#)
    { farm = 1, region = "barn", floor = "x", windowsBack = { 2, 6 }, windowsLeft = { 2 },
      walls = { "barn_red", "barn_dark", "barn_dark" },
      rows = {
        "#xxHxx%",
        "xxxHxxx",
        "%xxHx_x",
        "xxxHxxx",
        "%xxHxx_",
      } },
    -- the greenhouse, 5 x 6: glass walls, a stone floor (s), raised beds (:)
    -- and a potting bench (;)
    { farm = 2, region = "greenhouse", floor = "s", glass = true,
      walls = { "cream", "lake_light", "lake" },
      rows = {
        "::s::",
        "::s::",
        "sssss",
        ";ss::",
        ";ss::",
      } },

    -- the general store: 3 wide, 6 deep (floor 3 x 5), the door in the middle
    { building = "base.general_store", region = "in_general_store", door = 2,
      shelves = { "goods", "grocery" }, counter = "counter_till",
      walls = { "limestone", "sand_light", "driftwood" },
      things = {
        [")"] = { { 1, 1 }, { 2, 1 }, { 3, 1 }, { 1, 2 }, { 1, 3 } },
        ["("] = { { 3, 3 }, { 3, 4 } },
      } },
    -- the rest of the shops and public places, each written out row by row
    -- (back row first; H = planks, the floor's letter)
    { building = "base.hardware_store", region = "in_hardware_store",
      shelves = { "tools", "tools", "goods" }, counter = "counter_till",
      walls = { "fence_light", "fence", "fence_dark" },
      rows = { "))))))", ")HHHHH", ")H((HH", "HHHHHH", "HHHHHH" } },
    { building = "base.post_office", region = "in_post_office",
      shelves = { "mail" },
      rows = { "))))", "HH((", "HHHH" } },
    { building = "base.bakery", region = "in_bakery", door = 2,
      shelves = { "bread" },
      walls = { "cream", "wheat_light", "wheat" },
      rows = { "))))))", "HHHHHH", "HH((((", "HHHHHH" } },
    { building = "base.inn", region = "in_inn",
      walls = { "sand_light", "fence_light", "fence" },
      rows = { "@H((", "HHHH", "CTHH", "HHHH" } },
    { building = "base.community_hall", region = "in_community_hall",
      rows = { "TCHCT", "HHHHH" } },
    { building = "base.library", region = "in_library",
      walls = { "sand_light", "fence_light", "fence" },
      rows = { "zzz", "THH" } },
    { building = "base.church", region = "in_church",
      walls = { "limestone", "limestone", "driftwood" },
      rows = { "zHHTTTTHHz", "HHHHHHHHHH", "CCCCHHCCCC", "CCCCHHCCCC", "CCCCHHCCCC", "CCCCHHCCCC", "HHHHHHHHHH" } },
    { building = "base.school", region = "in_school",
      walls = { "cream", "wheat_light", "barn_red" },
      rows = { "zHTHz", "TCHTC", "HHHHH" } },
    { building = "base.fire_hall", region = "in_fire_hall",
      shelves = { "tools" },
      walls = { "barn_red", "barn_red", "barn_dark" },
      rows = { "))))))", "HHHHHH", "TCHHHH", "HHHHHH", "HHHHHH" } },
    { at = { 43, 22 }, region = "in_cafe", door = 2,                    -- the café
      shelves = { "bread", "goods" },
      walls = { "cream", "lavender_light", "lavender" },
      rows = { "))((((", "HHHHHH", "HHHCTC", "HHHHHH" } },
    { at = { 57, 22 }, region = "in_bookbinder", door = 2,              -- the bookbinder's
      rows = { "zzzzzz", "HHHHHH", "HHHCTz", "HHHHHH" } },
    { at = { 86, 24 }, region = "in_tailor",                  -- the tailor's
      shelves = { "cloth" },
      rows = { ")((", "HHH" } },
    { at = { 40, 40 }, region = "in_apothecary", side = "right", door = 2,              -- the apothecary
      shelves = { "herbs", "drawers", "bottles" }, counter = "counter_apothecary",
      walls = { "cream", "leaf", "leaf_dark" },
      rows = { "))))", "HHHH", "HHHH", "((((", "HHHH", ")HH)" } },
    { at = { 66, 41 }, region = "in_cobbler",                 -- the cobbler's
      shelves = { "boots" },
      rows = { ")))))", "HHHHH", "((HCH", "HHHHH" } },
    { at = { 107, 46 }, region = "in_town_greenhouse", floor = "s", glass = true,   -- the community greenhouse
      walls = { "cream", "lake_light", "lake" },
      rows = { "::s::", "::s::", "sssss", "::s::", "::s::" } },
    -- the boathouse: its front is on the water, so its door is in the
    -- right-hand side (side = "right": door = which row, counted from the
    -- back; the floor is one column narrower and as deep). Gear on shelves,
    -- a walkway (H) beside the slip of water (~) where the rowboat is kept;
    -- slip = which floor column is water, opening through the front wall
    -- onto the bay (Hans 2026-12-22: "a boathouse where a boat can be stored")
    { at = { 83, 78 }, region = "in_boathouse", side = "right", door = 2, slip = 1,
      shelves = { "tools" },
      walls = { "fence_light", "fence", "fence_dark" },
      rows = { "))", "~H", "~H", "~H", "~H" } },   -- (the slip under the painting's big doors: Hans 2026-12-22)
    -- the lighthouses (Hans; out on the two points): round inside, with a spiral staircase (?) up to
    -- the lamp room. wholeFloor = the whole footprint is floor (walls just
    -- outside it), with the way out right over the door. round = round walls.
    -- upstairs = a floor above: its rows, and how high up it's shown (storey).
    -- In the lamp room: the hatch down (') and the great lamp (\).
    { place = "base.west_light", number = 1, region = "in_lighthouse", wholeFloor = true, round = true, floor = "j",
      walls = { "cream", "limestone", "driftwood" },
      rows = { "?HH", "HHH" },
      upstairs = { region = "in_lighthouse_up", round = true, glass = true, storey = 120, floor = "j",
                   walls = { "cream", "lake_light", "lake" },
                   rows = { "'\\H", "HHH" } } },
    { place = "base.east_light", number = 1, region = "in_east_light", wholeFloor = true, round = true, floor = "j",
      walls = { "cream", "limestone", "driftwood" },
      rows = { "?HH", "HHH" },
      upstairs = { region = "in_east_light_up", round = true, glass = true, storey = 120, floor = "j",
                   walls = { "cream", "lake_light", "lake" },
                   rows = { "'\\H", "HHH" } } },
  },

  -- Every home in town has a room too (Hans, 2026-12-22: "the goal should be
  -- every home"). They're laid out from their size by homeRows below, not
  -- written out one by one: data/village.lua "more" buildings whose names start
  -- with one of these are homes. A home's room is named home_<col>_<row>
  -- (its top-left tile). skip = homes left closed: { col, row }.
  homes = {
    names = { "A ", "Two ", "The old Pell" },
    walls = { "sand_light", "limestone", "driftwood" },
    skip = {},
  },
}

-- A home's furniture, from its floor's size (w across, d deep; the door is
-- in the middle of the front, so the middle column stays clear to walk up):
-- a bed against the left wall at the back (y, two long), the kitchen at the
-- back right (u = counter and sink, i = an icebox), a dresser (q), a
-- bookshelf (z), a table and chair (T, C) and a fireplace (@), as room allows.
function interiors.homeRows(w, d)
  local g = {}
  for r = 1, d do
    g[r] = {}
    for c = 1, w do g[r][c] = "H" end
  end
  local function put(c, r, ch) if c >= 1 and c <= w and r >= 1 and r <= d then g[r][c] = ch end end
  put(1, 1, "y"); put(1, 2, "y")                       -- the bed
  if w >= 3 then put(w, 1, "u") end                    -- the kitchen
  if w >= 4 then put(w - 1, 1, "i") end
  if w >= 5 then put(3, 1, "z") end                    -- (only in the back row: the middle stays open below)
  if w >= 6 then put(2, 1, "q") end
  if w >= 4 and d >= 3 then put(w, 3, "T") end         -- the table (a step from the sink), and a chair if there's room
  if w >= 5 and d >= 3 then put(w - 1, 3, "C") end
  if d >= 4 then put(1, d - 1, "@") end                -- a fireplace on the left wall
  local rows = {}
  for r = 1, d do rows[r] = table.concat(g[r]) end
  return rows
end

return interiors
