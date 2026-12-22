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
--   region   = the room's name in src/map.lua (one word, never changed: saves use it)
--   door     = which column of the front row the door is in, counted from the
--              left (1 = the first); the middle if left out. The front row is the
--              one facing down-left on screen.
--   floor    = the floor letter ("H" planks; "j" tiles)
--   walls    = three palette colours for the walls: top, light side, dark side
--   things   = furniture, by letter, at { col, row } on the floor: col 1 is
--              the left, row 1 the back. The front row is the wall, so a
--              floor has one row fewer than the building is deep.
--     ( = a shop counter (A here = what the building's front used to do: the
--         shop menu while it's open)
--     ) = shelves of goods    z = a bookshelf    T = a table    C = a chair
return {
  rooms = {
    -- the general store: 3 wide, 6 deep (floor 3 x 5), the door in the middle
    { building = "base.general_store", region = "in_general_store", door = 2,
      walls = { "limestone", "sand_light", "driftwood" },
      things = {
        [")"] = { { 1, 1 }, { 2, 1 }, { 3, 1 }, { 1, 2 }, { 1, 3 } },
        ["("] = { { 3, 3 }, { 3, 4 } },
      } },
  },
}
