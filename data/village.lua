-- data/village.lua: the village, Thea's hometown. Its streets are in
-- src/map.lua (the rows marked "the village"); this says what each building
-- is. The number is the digit used for that building in the map layout.
-- Buildings whose keeper is out (data/villagers.lua) just say what they are.
--   wall, roof, trim = palette colour names (data/palette.lua)
--   shop  = what Thea can buy inside: "seeds" (the general store, open while
--           its keeper is at work) or "hardware" (data/hardware.lua, open set hours)
--           or "bakery" (data/bakery.lua) or "apothecary" (data/apothecary.lua),
--           both open while their keeper is at work
-- Building 0 is the tenth building (the map has one digit per tile).
--   art, art_flip = which of Gemini's paintings it uses (data/building_art.lua),
--           mirrored or not; buildings without one are stand-in boxes
-- The other buildings ("&" on the map: homes, the greenhouse, the boathouse,
-- the lighthouse) are in "more", each found by its top-left tile: column, and
-- row counted from the village's top row (size = columns and rows, for buildings
-- that touch another one; door = which tile along the front, for a home). An "&" not listed is a plain home.

return {
  name = "Bramblewick",         -- "the Wick" (Hans's lore, 2026-12-06)
  buildings = {
    [1] = { id = "base.general_store", art = "g_general_store", name = "General store", shop = "seeds", wall = "limestone", roof = "barn_red", trim = "fence_dark",
            closed = "The general store. The lights are off: nobody's minding the shop yet." },
    [2] = { id = "base.community_hall", art = "r_church", name = "Community hall", wall = "cream", roof = "lake_dark", trim = "fence_dark",
            closed = "The community hall. A note on the door: \"Potluck postponed.\"" },
    [3] = { id = "base.library", art = "r_hall", name = "Library", wall = "sand_light", roof = "fence_dark", trim = "barn_dark",
            closed = "The little library. Opening hours are worn off the sign." },
    -- the rest of Bramblewick (stand-ins: nobody works in them yet)
    [4] = { id = "base.bakery", art = "m_dark_stone", name = "Bakery", shop = "bakery", wall = "cream", roof = "barn_dark", trim = "fence_dark",
            closed = "The bakery. It smells faintly of rye, but nobody's at the counter." },
    [5] = { id = "base.post_office", art = "t_post_office", name = "Post office", wall = "limestone", roof = "lake_dark", trim = "ink",
            closed = "The post office. A sign says parcels go to the mailbox at your farm." },
    [6] = { id = "base.inn", art = "r_inn", name = "The Lakeside Inn", wall = "sand_light", roof = "barn_red", trim = "fence_dark",
            closed = "The Lakeside Inn. Chairs are stacked on the tables." },
    [7] = { id = "base.church", art = "t_chapel", name = "The old church", tower = true, wall = "limestone", roof = "fur_grey", trim = "fur_dark",
            closed = "The old church. Its door is heavy and locked." },
    [8] = { id = "base.school", art = "t_school", name = "School", wall = "barn_red", roof = "fence_dark", trim = "cream",
            closed = "The school. Children's paintings of herons fill the windows." },
    [9] = { id = "base.fire_hall", art = "t_fire_hall", name = "Fire hall", wall = "barn_red", roof = "fur_grey", trim = "limestone",
            closed = "The volunteer fire hall. The big door is shut." },
    [0] = { id = "base.hardware_store", art = "t_hardware", name = "Hardware store", shop = "hardware", wall = "fur_grey", roof = "barn_dark", trim = "limestone",
            closed = "The hardware store. A sign on the door: \"Open 8 to 6. Everything's handmade, so mind the prices.\"" },
  },
  more = {
    -- (made with the layout by the town generator; see src/map.lua)
    { at = { 43, 22 }, art = "m_grey_stone", name = "The café",
      closed = "The café. Chalkboard: \"Soup of the day: whatever Marguerite traded us.\"" },
    { at = { 57, 22 }, size = { 6, 5 }, art = "m_brown_brick", name = "The bookbinder's",
      closed = "The bookbinder's. Stacks of mended books lean in the window." },
    { at = { 86, 24 }, art = "h_rose", name = "The tailor's",
      closed = "The tailor's. A half-finished wool coat waits on a dress form." },
    { at = { 40, 40 }, size = { 5, 6 }, id = "base.apothecary", art = "m_red_brick", art_flip = true, name = "The apothecary", shop = "apothecary",
      closed = "The apothecary. Jars of dried herbs, each with a hand-written label." },
    -- (on Mill Lane, east of the fire hall; Hans's Gemini painting, 2026-12-22. Its cook isn't in the game yet)
    { at = { 83, 41 }, art = "w_chinese", name = "The noodle house",
      closed = "The noodle house. It smells of ginger and star anise. A card in the window: \"Opening soon. X. Pan.\"" },
    { at = { 66, 41 }, art = "r_store", name = "The cobbler's",
      closed = "The cobbler's. Rows of boots, resoled and polished, wait for their owners." },
    { at = { 26, 8 }, art = "h_blue", name = "A house",
      closed = "A house. The curtains twitch." },
    { at = { 34, 8 }, art = "r_blue_house", name = "A cottage",
      closed = "A cottage. Someone's knitting is left on the porch chair." },
    { at = { 41, 7 }, art = "h_rose", name = "A cottage",
      closed = "A house. Muddy boots by the door, three sizes." },
    { at = { 58, 6 }, art = "r_red_cottage", name = "A cottage",
      closed = "A cottage. A cat watches you from the window, unimpressed." },
    { at = { 67, 6 }, art = "r_limestone_house", name = "A house",
      closed = "A house. Wind chimes made of old spoons tinkle by the door." },
    { at = { 76, 7 }, art = "h_farm_white", name = "A house",
      closed = "A cottage with herbs out front: thyme, sage, and something you don't know." },
    { at = { 23, 51 }, art = "r_stone_pair", name = "Two stone cottages",
      closed = "A house. A bicycle with a basket leans by the steps." },
    { at = { 31, 52 }, art = "h_butter", name = "A house",
      closed = "A house. Someone is practising the fiddle, badly but bravely." },
    { at = { 41, 52 }, art = "r_blue_house", name = "A cottage",
      closed = "A house. The curtains twitch." },
    { at = { 58, 52 }, art = "r_limestone_house", name = "A house",
      closed = "A cottage. Someone's knitting is left on the porch chair." },
    { at = { 70, 52 }, art = "r_brick_house", name = "A cottage",
      closed = "A house. Muddy boots by the door, three sizes." },
    { at = { 81, 52 }, art = "h_farm_sage", name = "A cottage",
      closed = "A cottage. A cat watches you from the window, unimpressed." },
    { at = { 23, 65 }, art = "h_sage", name = "A house",
      closed = "A house. Wind chimes made of old spoons tinkle by the door." },
    { at = { 60, 73 }, art = "r_red_cottage", name = "A cottage",
      closed = "A cottage with herbs out front: thyme, sage, and something you don't know." },
    { at = { 59, 62 }, art = "h_blue", name = "A house",
      closed = "A house. A bicycle with a basket leans by the steps." },
    { at = { 68, 60 }, art = "r_blue_house", name = "A house",
      closed = "A house. Someone is practising the fiddle, badly but bravely." },
    { at = { 81, 64 }, art = "h_farm_white", name = "A cottage",
      closed = "A house. The curtains twitch." },
    { at = { 6, 4 }, art = "farmhouse", name = "The old Pell farmhouse",
      closed = "A farmhouse the town grew up to. Geese honk from somewhere behind it." },
    { at = { 7, 19 }, art = "r_barn", art_flip = true, name = "A barn",
      closed = "A big old barn. It smells of hay and engine oil that hasn't been used in years." },
    { at = { 107, 46 }, art = "greenhouse", name = "The community greenhouse",
      closed = "The community greenhouse. Seedlings in rows, each pot labelled in a different hand." },
    { at = { 117, 41 }, art = "h_white", name = "A house on the hill",
      closed = "A house with a view of the whole bay. Binoculars hang by the door." },
    { at = { 99, 61 }, art = "g_yellow_house", art_flip = true, name = "A house on East Lane",
      closed = "A cottage with a crooked chimney. It smells of woodsmoke and apples." },
    { at = { 83, 78 }, art = "g_boathouse", art_flip = true, name = "The boathouse",
      closed = "The boathouse. Canoes and a rowboat inside, oars hung neatly on the wall." },
    -- (the lighthouse stood here until Hans moved it out to the point, 2026-12-22)
    { at = { 120, 77 }, art = "r_red_cottage", name = "A fisherman's cottage",
      closed = "A cottage at the end of the beach. Nets are drying on the rail, and it smells of perch." },
    -- Attached townhouses round the town square (Hans, 2026-12-23): on Main Street
    -- the café, the bakery (building 4), the bookbinder's and these flats; on the
    -- square's west side this porch house and the apothecary, facing the stalls.
    { at = { 63, 22 }, size = { 6, 5 }, door = 2, art = "m_mansard", name = "Two flats",
      closed = "Two flats, one up and one down. There's a bell for each, and a cat for both." },
    { at = { 40, 34 }, size = { 5, 6 }, art = "m_porch", art_flip = true, name = "The porch flats",
      closed = "The porch flats. Someone has watered the geraniums, and the step, and the cat." },
    -- the row on Harbour Street (Hans, 2026-12-23: "like montreal duplex/triplex"):
    -- shops below, homes above, some with their stairs outside. They stand
    -- wall to wall, so each gives its size in tiles.
    { at = { 31, 64 }, size = { 6, 5 }, door = 2, art = "m_mansard_brown", name = "Two flats",
      closed = "Two flats, one up and one down. Someone upstairs is practising the fiddle." },
    { at = { 37, 64 }, size = { 6, 5 }, art = "m_limestone", name = "The second-hand bookshop",
      closed = "The second-hand bookshop. A card in the window: \"Back when I finish this chapter.\"" },
    { at = { 43, 64 }, size = { 6, 5 }, art = "m_red_brick", name = "The bicycle shop",
      closed = "The bicycle shop. The bell on the door is a bicycle bell." },
    { at = { 49, 64 }, size = { 6, 5 }, art = "m_yellow_brick", name = "The button shop",
      closed = "The button shop. Jars and jars of them, sorted by colour. Homes upstairs, with laundry on the rail." },
    -- infill cottages (tools/infill_town.py, 2026-12-15)
    { at = { 52, 2 }, art = "r_brick_house", name = "A cottage",
      closed = "A cottage. Herbs dry in bunches by the door." },
    { at = { 46, 6 }, art = "r_cream_cottage", name = "A cottage",
      closed = "A cottage. A cat watches from the windowsill." },
    { at = { 63, 7 }, art = "h_sage", name = "A cottage",
      closed = "A house. Someone's practising the fiddle inside, badly." },
    { at = { 83, 6 }, art = "r_blue_house", name = "A cottage",
      closed = "A cottage. Muddy boots wait on the step." },
    { at = { 88, 5 }, art = "r_limestone_house", name = "A cottage",
      closed = "A house. The smell of fresh bread drifts out." },
    { at = { 51, 8 }, art = "h_farm_sage", name = "A cottage",
      closed = "A cottage. Seed trays line the window ledge." },
    { at = { 98, 8 }, art = "r_blue_house", name = "A cottage",
      closed = "A house. Wind chimes made of old spoons tinkle by the door." },
    { at = { 3, 23 }, art = "h_rose", name = "A cottage",
      closed = "A cottage. Nobody answers, but the kettle's whistling." },
    { at = { 13, 22 }, art = "r_limestone_house", name = "A cottage",
      closed = "A cottage. Herbs dry in bunches by the door." },
    { at = { 20, 21 }, art = "r_brick_house", name = "A cottage",
      closed = "A cottage. A cat watches from the windowsill." },
    { at = { 113, 23 }, art = "h_rose", name = "A cottage",
      closed = "A house. The smell of fresh bread drifts out." },
    { at = { 96, 23 }, art = "h_butter", name = "A cottage",
      closed = "A cottage. Seed trays line the window ledge." },
    { at = { 101, 23 }, art = "h_blue", name = "A cottage",
      closed = "A house. Wind chimes made of old spoons tinkle by the door." },
    { at = { 106, 23 }, art = "h_farm_white", name = "A cottage",
      closed = "A cottage. Nobody answers, but the kettle's whistling." },
  },
  -- any other "&": a plain home
  home = { art = "farmhouse", name = "A house", closed = "Nobody answers." },

  -- the hills of the town: { column, row (from the village's top row), how
  -- far it reaches (tiles), how high (levels) }, the same as the wild
  -- places' hills (src/map.lua addHills). Buildings sit on levelled ground.
  hills = {
    { 113, 8, 22, 4.5 },    -- Church Hill, with the old church on top
    { 9, 45, 14, 4 },      -- Lookout Hill, over the park and the bay
    { 34, 4, 14, 1.5 },    -- the rise behind the shops, where the old farm is
  },
  lift = 2,                -- hills drawn twice as tall (the rules don't change)

  notice = "The notice board is bare except for a faded flyer for the farmers' market.",
}
