-- data/doors.lua: which town doors open when (Hans, 2026-12-22).
-- "Only houses that you have relationships with the owners are easily
-- enterable. Shops and restaurants and bars should have hours. Maybe a
-- couple people never lock their doors. In the testing, we can leave
-- everything open." (src/town_doors.lua uses this; data/testing.lua on =
-- every door open.)
--
-- hours: a walk-in building's room (data/interiors.lua region) = { opens,
--   closes } in game hours (closes = 24: open till midnight; 0, 24 = always).
--   A building not listed here and not a home is always open.
-- homes: a home's room = the villager who lives there (data/villagers.lua).
--   Their door opens once Thea and they are friendly (friendship level 2).
--   Homes not listed belong to people Thea hasn't met yet: locked.
-- neverLocked: homes whose people never lock the door.
return {
  friendlyLevel = 2,   -- villagers.level needed to walk into someone's home

  hours = {
    in_general_store   = { 9, 17 },
    in_hardware_store  = { 8, 18 },    -- (the same as data/hardware.lua)
    in_post_office     = { 9, 17 },
    in_bakery          = { 7, 15 },
    in_cafe            = { 7, 17 },
    in_inn             = { 11, 24 },   -- the inn's bar keeps late hours
    in_community_hall  = { 9, 21 },
    in_library         = { 10, 18 },
    in_church          = { 8, 20 },
    in_school          = { 8, 16 },
    in_bookbinder      = { 10, 17 },
    in_tailor          = { 10, 17 },
    in_apothecary      = { 9, 17 },
    in_cobbler         = { 9, 17 },
    in_town_greenhouse = { 7, 19 },
    in_lighthouse      = { 9, 17 },    -- Lighthouse Point: open to visitors by day
    in_east_light      = { 9, 17 },
    -- (the fire hall and the boathouse are always open)
  },

  homes = {
    home_20_21 = "base.marguerite",    -- round the corner from her store
    home_63_22 = "base.owen",          -- across from the community hall
    home_31_52 = "base.paloma",        -- down the lane from the library
  },

  neverLocked = {
    home_6_4 = true,                   -- the old Pell farmhouse: farm folk never lock up
    home_117_41 = true,                -- the house on the hill
  },
}
