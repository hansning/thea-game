-- data/village.lua: the village, Thea's hometown. Its streets are in
-- src/map.lua (the rows marked "the village"); this says what each building
-- is. The number is the digit used for that building in the map layout.
-- Nobody lives here yet: villagers come in a later step, so every door
-- just says what the building is. Names are placeholders until Hans picks them.
--   wall, roof, trim = palette colour names (data/palette.lua)

return {
  name = "the village",        -- Hans will name it
  buildings = {
    [1] = { id = "base.general_store", name = "General store", wall = "limestone", roof = "barn_red", trim = "fence_dark",
            closed = "The general store. The lights are off: nobody's minding the shop yet." },
    [2] = { id = "base.community_hall", name = "Community hall", wall = "cream", roof = "lake_dark", trim = "fence_dark",
            closed = "The community hall. A note on the door: \"Potluck postponed.\"" },
    [3] = { id = "base.library", name = "Library", wall = "sand_light", roof = "fence_dark", trim = "barn_dark",
            closed = "The little library. Opening hours are worn off the sign." },
  },
  notice = "The notice board is bare except for a faded flyer for the farmers' market.",
}
