-- data/village.lua: the village, Thea's hometown. Its streets are in
-- src/map.lua (the rows marked "the village"); this says what each building
-- is. The number is the digit used for that building in the map layout.
-- Buildings whose keeper is out (data/villagers.lua) just say what they are.
--   wall, roof, trim = palette colour names (data/palette.lua)
--   shop  = what Thea can buy inside: "seeds" (the general store, open while
--           its keeper is at work) or "hardware" (data/hardware.lua, open set hours)
-- Building 0 is the tenth building (the map has one digit per tile).

return {
  name = "Bramblewick",         -- "the Wick" (Hans's lore, 2026-12-06)
  buildings = {
    [1] = { id = "base.general_store", art = "general_store", name = "General store", shop = "seeds", wall = "limestone", roof = "barn_red", trim = "fence_dark",
            closed = "The general store. The lights are off: nobody's minding the shop yet." },
    [2] = { id = "base.community_hall", art = "farmhouse", art_flip = true, name = "Community hall", wall = "cream", roof = "lake_dark", trim = "fence_dark",
            closed = "The community hall. A note on the door: \"Potluck postponed.\"" },
    [3] = { id = "base.library", art = "bakery_cottage", art_flip = true, name = "Library", wall = "sand_light", roof = "fence_dark", trim = "barn_dark",
            closed = "The little library. Opening hours are worn off the sign." },
    -- the rest of Bramblewick (stand-ins: nobody works in them yet)
    [4] = { id = "base.bakery", art = "bakery_cottage", name = "Bakery", wall = "cream", roof = "barn_dark", trim = "fence_dark",
            closed = "The bakery. It smells faintly of rye, but the ovens are cold today." },
    [5] = { id = "base.post_office", art = "general_store", art_flip = true, name = "Post office", wall = "limestone", roof = "lake_dark", trim = "ink",
            closed = "The post office. A sign says parcels go to the mailbox at your farm." },
    [6] = { id = "base.inn", art = "farmhouse", name = "The Lakeside Inn", wall = "sand_light", roof = "barn_red", trim = "fence_dark",
            closed = "The Lakeside Inn. Chairs are stacked on the tables." },
    [7] = { id = "base.church", name = "Old stone church", wall = "limestone", roof = "fur_grey", trim = "fur_dark",
            closed = "The old stone church. Its door is heavy and locked." },
    [8] = { id = "base.school", name = "School", wall = "barn_red", roof = "fence_dark", trim = "cream",
            closed = "The school. Children's paintings of herons fill the windows." },
    [9] = { id = "base.fire_hall", art = "barn", name = "Fire hall", wall = "barn_red", roof = "fur_grey", trim = "limestone",
            closed = "The volunteer fire hall. The big door is shut." },
    [0] = { id = "base.hardware_store", art = "barn", art_flip = true, name = "Hardware store", shop = "hardware", wall = "fur_grey", roof = "barn_dark", trim = "limestone",
            closed = "The hardware store. A sign on the door: \"Open 8 to 6. Everything's handmade, so mind the prices.\"" },
  },
  notice = "The notice board is bare except for a faded flyer for the farmers' market.",
}
