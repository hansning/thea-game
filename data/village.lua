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
    [1] = { id = "base.general_store", art = "g_general_store", name = "General store", shop = "seeds", wall = "limestone", roof = "barn_red", trim = "fence_dark",
            closed = "The general store. The lights are off: nobody's minding the shop yet." },
    [2] = { id = "base.community_hall", art = "g_town_hall", name = "Community hall", wall = "cream", roof = "lake_dark", trim = "fence_dark",
            closed = "The community hall. A note on the door: \"Potluck postponed.\"" },
    [3] = { id = "base.library", art = "cottage_sign", name = "Library", wall = "sand_light", roof = "fence_dark", trim = "barn_dark",
            closed = "The little library. Opening hours are worn off the sign." },
    -- the rest of Bramblewick (stand-ins: nobody works in them yet)
    [4] = { id = "base.bakery", art = "g_shop_row", name = "Bakery", wall = "cream", roof = "barn_dark", trim = "fence_dark",
            closed = "The bakery. It smells faintly of rye, but the ovens are cold today." },
    [5] = { id = "base.post_office", art = "house_red", art_flip = true, name = "Post office", wall = "limestone", roof = "lake_dark", trim = "ink",
            closed = "The post office. A sign says parcels go to the mailbox at your farm." },
    [6] = { id = "base.inn", art = "house_deck", name = "The Lakeside Inn", wall = "sand_light", roof = "barn_red", trim = "fence_dark",
            closed = "The Lakeside Inn. Chairs are stacked on the tables." },
    [7] = { id = "base.church", art = "church", name = "Old stone church", tower = true, wall = "limestone", roof = "fur_grey", trim = "fur_dark",
            closed = "The old stone church. Its door is heavy and locked." },
    [8] = { id = "base.school", name = "School", wall = "barn_red", roof = "fence_dark", trim = "cream",
            closed = "The school. Children's paintings of herons fill the windows." },
    [9] = { id = "base.fire_hall", art = "barn", name = "Fire hall", wall = "barn_red", roof = "fur_grey", trim = "limestone",
            closed = "The volunteer fire hall. The big door is shut." },
    [0] = { id = "base.hardware_store", art = "barn", art_flip = true, name = "Hardware store", shop = "hardware", wall = "fur_grey", roof = "barn_dark", trim = "limestone",
            closed = "The hardware store. A sign on the door: \"Open 8 to 6. Everything's handmade, so mind the prices.\"" },
  },
  more = {
    -- (made with the layout by the town generator; see src/map.lua)
    { at = { 29, 17 }, art = "cafe_wisteria", name = "The café",
      closed = "The café. Chalkboard: \"Soup of the day: whatever Marguerite traded us.\"" },
    { at = { 51, 17 }, art = "house_awning", name = "The bookbinder's",
      closed = "The bookbinder's. Stacks of mended books lean in the window." },
    { at = { 63, 17 }, art = "cottage_sign", art_flip = true, name = "The tailor's",
      closed = "The tailor's. A half-finished wool coat waits on a dress form." },
    { at = { 31, 31 }, art = "g_apothecary", name = "The apothecary",
      closed = "The apothecary. Jars of dried herbs, each with a hand-written label." },
    { at = { 48, 31 }, art = "shop_twostorey", name = "The cobbler's",
      closed = "The cobbler's. Rows of boots, resoled and polished, wait for their owners." },
    { at = { 19, 6 }, art = "house_deck", name = "A house",
      closed = "A house. The curtains twitch." },
    { at = { 25, 6 }, art = "house_awning", art_flip = true, name = "A cottage",
      closed = "A cottage. Someone's knitting is left on the porch chair." },
    { at = { 30, 5 }, art = "g_porch_cottage", art_flip = true, name = "A cottage",
      closed = "A house. Muddy boots by the door, three sizes." },
    { at = { 43, 5 }, art = "g_red_cottage", art_flip = true, name = "A cottage",
      closed = "A cottage. A cat watches you from the window, unimpressed." },
    { at = { 50, 5 }, art = "shop_twostorey", name = "A house",
      closed = "A house. Wind chimes made of old spoons tinkle by the door." },
    { at = { 56, 5 }, art = "house_deck", art_flip = true, name = "A house",
      closed = "A cottage with herbs out front: thyme, sage, and something you don't know." },
    { at = { 17, 38 }, art = "g_stone_houses", name = "Two stone cottages",
      closed = "A house. A bicycle with a basket leans by the steps." },
    { at = { 23, 38 }, art = "cottage_sign", art_flip = true, name = "A house",
      closed = "A house. Someone is practising the fiddle, badly but bravely." },
    { at = { 30, 38 }, art = "house_red", art_flip = true, name = "A cottage",
      closed = "A house. The curtains twitch." },
    { at = { 43, 38 }, art = "shop_twostorey", art_flip = true, name = "A house",
      closed = "A cottage. Someone's knitting is left on the porch chair." },
    { at = { 51, 38 }, art = "g_porch_cottage", name = "A cottage",
      closed = "A house. Muddy boots by the door, three sizes." },
    { at = { 59, 38 }, art = "house_awning", art_flip = true, name = "A cottage",
      closed = "A cottage. A cat watches you from the window, unimpressed." },
    { at = { 17, 48 }, art = "cottage_sign", name = "A house",
      closed = "A house. Wind chimes made of old spoons tinkle by the door." },
    { at = { 28, 44 }, art = "g_red_cottage", art_flip = true, name = "A cottage",
      closed = "A cottage with herbs out front: thyme, sage, and something you don't know." },
    { at = { 43, 46 }, art = "shop_twostorey", name = "A house",
      closed = "A house. A bicycle with a basket leans by the steps." },
    { at = { 50, 44 }, art = "house_deck", art_flip = true, name = "A house",
      closed = "A house. Someone is practising the fiddle, badly but bravely." },
    { at = { 59, 47 }, art = "house_awning", art_flip = true, name = "A cottage",
      closed = "A house. The curtains twitch." },
    { at = { 4, 3 }, art = "farmhouse", name = "The old Pell farmhouse",
      closed = "A farmhouse the town grew up to. Geese honk from somewhere behind it." },
    { at = { 5, 13 }, art = "barn", art_flip = true, name = "A barn",
      closed = "A big old barn. It smells of hay and engine oil that hasn't been used in years." },
    { at = { 79, 36 }, art = "greenhouse", art_flip = true, name = "The community greenhouse",
      closed = "The community greenhouse. Seedlings in rows, each pot labelled in a different hand." },
    { at = { 86, 30 }, art = "cottage_sign", art_flip = true, name = "A house on the hill",
      closed = "A house with a view of the whole bay. Binoculars hang by the door." },
    { at = { 73, 46 }, art = "house_red", art_flip = true, name = "A cottage on East Lane",
      closed = "A cottage with a crooked chimney. It smells of woodsmoke and apples." },
    { at = { 55, 54 }, art = "boathouse_open", art_flip = true, name = "The boathouse",
      closed = "The boathouse. Canoes and a rowboat inside, oars hung neatly on the wall." },
    { at = { 88, 59 }, art = "lighthouse_rock", name = "The lighthouse",
      closed = "The old lighthouse. Its lamp is oil now, the way it was a hundred years ago." },
    -- infill cottages (tools/infill_town.py, 2026-12-15)
    { at = { 38, 1 }, art = "house_deck", name = "A cottage",
      closed = "A cottage. Herbs dry in bunches by the door." },
    { at = { 34, 4 }, art = "house_awning", name = "A cottage",
      closed = "A cottage. A cat watches from the windowsill." },
    { at = { 46, 5 }, art = "cottage_sign", name = "A cottage",
      closed = "A house. Someone's practising the fiddle inside, badly." },
    { at = { 61, 4 }, art = "house_red", name = "A cottage",
      closed = "A cottage. Muddy boots wait on the step." },
    { at = { 65, 4 }, art = "shop_twostorey", name = "A cottage",
      closed = "A house. The smell of fresh bread drifts out." },
    { at = { 37, 6 }, art = "house_deck", art_flip = true, name = "A cottage",
      closed = "A cottage. Seed trays line the window ledge." },
    { at = { 72, 6 }, art = "house_awning", art_flip = true, name = "A cottage",
      closed = "A house. Wind chimes made of old spoons tinkle by the door." },
    { at = { 2, 16 }, art = "cottage_sign", art_flip = true, name = "A cottage",
      closed = "A cottage. Nobody answers, but the kettle's whistling." },
    { at = { 10, 16 }, art = "house_red", art_flip = true, name = "A cottage",
      closed = "A cottage. Herbs dry in bunches by the door." },
    { at = { 15, 16 }, art = "shop_twostorey", art_flip = true, name = "A cottage",
      closed = "A cottage. A cat watches from the windowsill." },
    { at = { 46, 16 }, art = "house_deck", name = "A cottage",
      closed = "A house. Someone's practising the fiddle inside, badly." },
    { at = { 54, 16 }, art = "house_awning", name = "A cottage",
      closed = "A cottage. Muddy boots wait on the step." },
    { at = { 83, 17 }, art = "cottage_sign", name = "A cottage",
      closed = "A house. The smell of fresh bread drifts out." },
    { at = { 70, 17 }, art = "house_red", name = "A cottage",
      closed = "A cottage. Seed trays line the window ledge." },
    { at = { 74, 17 }, art = "shop_twostorey", name = "A cottage",
      closed = "A house. Wind chimes made of old spoons tinkle by the door." },
    { at = { 78, 17 }, art = "house_deck", art_flip = true, name = "A cottage",
      closed = "A cottage. Nobody answers, but the kettle's whistling." },
  },
  -- any other "&": a plain home
  home = { art = "farmhouse", name = "A house", closed = "Nobody answers." },

  -- the hills of the town: { column, row (from the village's top row), how
  -- far it reaches (tiles), how high (levels) }, the same as the wild
  -- places' hills (src/map.lua addHills). Buildings sit on levelled ground.
  hills = {
    { 83, 6, 16, 4.5 },    -- Church Hill, with the old stone church on top
    { 7, 33, 10, 4 },      -- Lookout Hill, over the park and the bay
    { 25, 3, 10, 1.5 },    -- the rise behind the shops, where the old farm is
  },
  lift = 2,                -- hills drawn twice as tall (the rules don't change)

  notice = "The notice board is bare except for a faded flyer for the farmers' market.",
}
