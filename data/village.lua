-- data/village.lua: the village, Thea's hometown. Its streets are in
-- src/map.lua (the rows marked "the village"); this says what each building
-- is. The number is the digit used for that building in the map layout.
-- Buildings whose keeper is out (data/villagers.lua) just say what they are.
--   wall, roof, trim = palette colour names (data/palette.lua)
--   shop  = what Thea can buy inside: "seeds" (the general store, open while
--           its keeper is at work) or "hardware" (data/hardware.lua, open set hours)
-- Building 0 is the tenth building (the map has one digit per tile).
--   art, art_flip = which of Gemini's paintings it uses (data/building_art.lua),
--           mirrored or not; buildings without one are stand-in boxes
-- The other buildings ("&" on the map: homes, the greenhouse, the boathouse,
-- the lighthouse) are in "more", each found by its top-left tile: column, and
-- row counted from the village's top row. An "&" not listed is a plain home.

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
    [7] = { id = "base.church", name = "Old stone church", tower = true, wall = "limestone", roof = "fur_grey", trim = "fur_dark",
            closed = "The old stone church. Its door is heavy and locked." },
    [8] = { id = "base.school", name = "School", wall = "barn_red", roof = "fence_dark", trim = "cream",
            closed = "The school. Children's paintings of herons fill the windows." },
    [9] = { id = "base.fire_hall", art = "barn", name = "Fire hall", wall = "barn_red", roof = "fur_grey", trim = "limestone",
            closed = "The volunteer fire hall. The big door is shut." },
    [0] = { id = "base.hardware_store", art = "barn", art_flip = true, name = "Hardware store", shop = "hardware", wall = "fur_grey", roof = "barn_dark", trim = "limestone",
            closed = "The hardware store. A sign on the door: \"Open 8 to 6. Everything's handmade, so mind the prices.\"" },
  },
  more = {
    -- homes up the back, along Mill Lane
    { at = { 11, 6 }, art = "bakery_cottage", art_flip = true, name = "A cottage",
      closed = "A tidy cottage. Someone's knitting is left on the porch chair." },
    { at = { 20, 6 }, art = "farmhouse", name = "A farmhouse in town",
      closed = "An old farmhouse the town grew around. A dog barks once, then thinks better of it." },
    { at = { 30, 6 }, art = "bakery_cottage", art_flip = true, name = "A cottage",
      closed = "A cottage with a crooked chimney. It smells of woodsmoke and apples." },
    { at = { 39, 6 }, art = "farmhouse", art_flip = true, name = "A house on Mill Lane",
      closed = "A house on Mill Lane. Muddy boots by the door, three sizes." },
    { at = { 51, 6 }, art = "bakery_cottage", art_flip = true, name = "A cottage",
      closed = "A small cottage. A cat watches you from the windowsill, unimpressed." },
    { at = { 51, 13 }, art = "farmhouse", name = "A house on Main Street",
      closed = "A house on Main Street. The curtains twitch." },
    -- around the green and by the water
    { at = { 76, 27 }, art = "greenhouse", name = "The community greenhouse",
      closed = "The community greenhouse. Seedlings in rows, each pot labelled in a different hand." },
    { at = { 83, 42 }, art = "farmhouse", name = "A house on East Lane",
      closed = "A house on East Lane. Wind chimes made of old spoons tinkle by the door." },
    { at = { 73, 43 }, art = "bakery_cottage", art_flip = true, name = "A cottage",
      closed = "A cottage with a garden of herbs out front. Thyme, sage, and something you don't know." },
    { at = { 4, 38 }, art = "bakery_cottage", name = "A cottage on the hill",
      closed = "A cottage on Lookout Hill. Nobody's in, but the kettle's still warm on the stoop." },
    { at = { 10, 34 }, art = "farmhouse", art_flip = true, name = "A house on the hill",
      closed = "A house with a view of the whole bay. Binoculars hang by the door." },
    { at = { 55, 51 }, art = "boathouse", art_flip = true, name = "The boathouse",
      closed = "The boathouse. Canoes and a rowboat inside, oars hung neatly on the wall." },
    { at = { 88, 54 }, art = "lighthouse", name = "The lighthouse",
      closed = "The old lighthouse. Its lamp is oil now, the way it was a hundred years ago." },
  },
  -- any other "&": a plain home
  home = { art = "farmhouse", name = "A house", closed = "Nobody answers." },

  -- the hills of the town: { column, row (from the village's top row), how
  -- far it reaches (tiles), how high (levels) }, the same as the wild
  -- places' hills (src/map.lua addHills). Buildings sit on levelled ground.
  hills = {
    { 79, 6, 16, 4.5 },    -- Church Hill, with the old stone church on top
    { 9, 43, 11, 4 },      -- Lookout Hill, over the bay
    { 30, 4, 11, 1.5 },    -- the rise behind the shops
    { 59, 34, 7, 1.5 },    -- a knoll on the green
  },
  lift = 2,                -- hills drawn twice as tall (the rules don't change)

  notice = "The notice board is bare except for a faded flyer for the farmers' market.",
}
