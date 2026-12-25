-- data/quests_year.lua: tasks for the rest of the year, after the first spring
-- (Hans, 2026-12-23). Gemini wrote them, Claude checked them. They work like the
-- ones in data/quests.lua (what each field means is written there), which adds
-- these to the end of its list.
--
-- season, seasonDay = they come along in that season, from that day of it (1 to
-- 30), a few days apart. One that's missed waits for the same season next year.

return {
  -- ------------------------------------------------ summer
  -- (Hans, 2026-12-25: the broadfork comes "mid year one", not in the first half hour.
  -- It hangs on the rack once this has come along: data/tools.lua)
  {
    id = "base.q_broadfork", title = "Dad's broadfork",
    after = { "base.q_bed" }, season = "summer", seasonDay = 1,
    from = "door", sender = "Owen",
    intro = "{name},\n\nYour dad lent me his broadfork the fall before last, and I never got it back to him. "
      .. "I'm sorry for that.\n\nI've oiled the handles and hung it on the rack in your shed. "
      .. "He used it to open that old field below the shed. It loosens the ground without turning it over, "
      .. "so the worms hardly notice.\n\nOwen",
    steps = {
      { kind = "fetch", what = "base.broadfork", text = "Take the broadfork from the rack in the shed" },
      { kind = "loosen", count = 6, text = "Open 6 spots in the old field with it" },
    },
    done = "The old field is breathing again. Room for a real crop, at last.",
  },
  {
    id = "base.q_summer_daisies", title = "Daisies for the green",
    after = { "base.q_supper" }, season = "summer", seasonDay = 1,
    from = "base.marguerite", sender = "Marguerite",
    greet = "Morning, love. The green looks a bit bare.",
    intro = "Ambrose is planning something for Midsummer and won't admit he needs flowers. Men with ovens think flour fixes everything.\n\n"
      .. "If you grow a patch of shasta daisies and bring me four, I'll wrap them in brown paper before the wind gets them.",
    steps = {
      { kind = "plant", what = "base.shasta_daisy", count = 4, text = "Plant 4 shasta daisies (summer)" },
      { kind = "harvest", what = "base.shasta_daisy", count = 4, text = "Pick 4 shasta daisies" },
      { kind = "give", what = "base.shasta_daisy", count = 4, to = "base.marguerite", text = "Bring Marguerite 4 daisies",
        remind = "Four white daisies, love. No rushes, just before dark." },
    },
    done = "Marguerite tied the stems with twine and set them in a chipped pitcher.",
    reward = { money = 15, items = { { "base.black_eyed_susan_seeds", 6 } }, friends = { ["base.marguerite"] = 1 } },
  },
  {
    id = "base.q_summer_fireflies", title = "Jars of light",
    after = { "base.q_supper" }, season = "summer", seasonDay = 4,
    from = "base.paloma", sender = "Paloma",
    greet = "Hold still. There's a beetle on your sleeve.",
    intro = "The library records say the meadow west of the creek used to blink with fireflies every dusk in Berrygust.\n\n"
      .. "I'd like to confirm whether they still do, and whether the pattern matches the old notes. Catch and release three at dusk, then tell me what you saw.",
    steps = {
      { kind = "net", what = "base.firefly", count = 3, needs = "insects", text = "Catch and release 3 fireflies at dusk" },
      { kind = "talk", what = "base.paloma", last = true, text = "Report back to Paloma" },
    },
    done = "Paloma added a neat pencil note in the margin of the town ledger.",
    reward = { money = 20, friends = { ["base.paloma"] = 1 } },
  },
  {
    id = "base.q_summer_shade", title = "The coolest room",
    after = { "base.q_supper" }, season = "summer", seasonDay = 7,
    from = "found", sender = "{name}'s own note",
    intro = "Too hot to think by noon. On days like this Mum used to water early, pack a jar of tea and disappear.\n\n"
      .. "She'd never say where. But there was always sand in her boots, and Ironwood has a cave. I'll give the beds a drink first, then go and see.",
    page = "Hid from the heat in the sea cave with my boots off. It keeps its own weather in there. Your dad came looking, found me asleep on the driftwood, and sat down instead of waking me. He says I snore like a kettle.",
    steps = {
      { kind = "water", count = 4, text = "Water 4 garden beds" },
      { kind = "look", where = "base.sea_cave", what = "L", text = "Find the driftwood in the sea cave" },
    },
    done = "Cold stone, slow drips, and a log just the right height. So this is where she went.",
    reward = { items = { { "base.wood", 6 } } },
  },
  {
    id = "base.q_summer_bench", title = "A place to sit",
    after = { "base.q_summer_daisies" }, season = "summer", seasonDay = 10,
    from = "base.owen", sender = "Owen",
    greet = "{name}! I'm making a list of wobbly chairs.",
    intro = "If Ambrose expects the whole Wick out on the green for Midsummer, we need more than two benches and a milk crate.\n\n"
      .. "I can patch the frames, I just need stone for the feet and wood for the slats. Help me get ahead of the crowd.",
    steps = {
      { kind = "craft", what = "base.stepping_stone", count = 2, text = "Make 2 stepping stones" },
      { kind = "give", what = "base.wood", count = 5, to = "base.owen", text = "Bring Owen 5 pieces of wood",
        remind = "Five pieces of wood. The milk crate is losing morale." },
    },
    done = "Owen lined the fresh bench up with a piece of string and nodded.",
    reward = { money = 20, friends = { ["base.owen"] = 1 } },
  },
  {
    id = "base.q_summer_midsummer", title = "Midsummer on the green",
    after = { "base.q_summer_bench" }, season = "summer", seasonDay = 19,
    from = "base.ambrose", sender = "Ambrose",
    greet = "Good news: I didn't burn the practice rye.",
    intro = "My grandmother always lit lanterns on the green at Midsummer. Longest evening of the year, music till it gets dark, too much bread.\n\n"
      .. "If you help me haul corn, sumac-ade and black-eyed susans for the tables, we'll make a proper night of it. Tell everyone else to bring a jacket.",
    steps = {
      { kind = "harvest", what = "base.corn", count = 4, text = "Harvest 4 ears of corn (summer)" },
      { kind = "cook", what = "base.sumac_ade", count = 1, text = "Make a jug of sumac-ade" },
      { kind = "give", what = "base.black_eyed_susan", count = 4, to = "base.ambrose", text = "Bring Ambrose 4 black-eyed susans",
        remind = "Four yellow flowers for the table, whenever you're ready." },
    },
    done = "The lanterns swung over the green until the last cricket gave up.",
    finale = "By nine the sky over Harrowmere was still pale blue along the trees. Ambrose set his loaves on the long table, still warm from the brick oven, and bowed slightly to the crows in the maple.\n\n"
      .. "Marguerite tied jars of yellow flowers to every bench Owen had mended. Paloma read three lines from an old almanac and stopped before anyone could check their watch. Farida poured sumac-ade and claimed she was only humming, though everyone heard her.\n\n"
      .. "When the oil lanterns were lit, nobody hurried home. You stayed on the green until the grass smelled of dew.",
    reward = { money = 35, items = { { "base.wind_chime", 1 } }, friends = { ["base.ambrose"] = 2, ["base.marguerite"] = 1, ["base.owen"] = 1 } },
  },
  {
    id = "base.q_summer_sumac", title = "Red roadside heads",
    after = { "base.q_supper" }, season = "summer", seasonDay = 16,
    from = "base.farida", sender = "Farida",
    greet = "You're tall enough to reach the good branches.",
    intro = "Staghorn sumac turns tart and bright right when the heat settles in. My grandmother dried the berries in linen cloths on the sill.\n\n"
      .. "Bring me three heads from the roadside, and keep your eyes open on the way. Never strip a whole bush, the birds winter on those.",
    steps = {
      { kind = "visit", what = "base.north_woods", text = "Walk to the North Woods" },
      { kind = "give", what = "base.sumac_heads", count = 3, to = "base.farida", text = "Bring Farida 3 sumac heads (late summer)",
        remind = "Three sumac heads, dry ones if the rain stays off." },
    },
    done = "Farida pinched one berry to taste it and grinned like a kid.",
    reward = { money = 25, friends = { ["base.farida"] = 1 } },
  },
  {
    id = "base.q_summer_monarchs", title = "Milkweed and wings",
    after = { "base.q_supper" }, season = "summer", seasonDay = 13,
    from = "door", sender = "A letter under the door",
    intro = "I left a stack of field notebooks by the desk if you want them. The monarchs are crossing the dunes earlier than they used to.\n\n"
      .. "Could you net and release two monarchs, then check the dune grass at Whistling Dunes? No hurry. Just write down what you see.\n\n"
      .. "Paloma",
    steps = {
      { kind = "net", what = "base.monarch", count = 2, needs = "insects", text = "Catch and release 2 monarchs" },
      { kind = "look", where = "base.whistling_dunes", what = "r", text = "Check the dune grass at Whistling Dunes" },
    },
    done = "Paloma filed your note right between two pressed milkweed pods.",
    reward = { money = 20, items = { { "base.squash_seeds", 6 } }, friends = { ["base.paloma"] = 1 } },
  },
  {
    id = "base.q_summer_tomatoes", title = "Late summer stand",
    after = { "base.q_supper" }, season = "summer", seasonDay = 24,
    from = "found", sender = "{name}'s own note",
    intro = "The tomato vines are finally heavy, and Dad's old note was sitting in the shed drawer. He always kept a few green ones for the windowsill.\n\n"
      .. "I should pick a basket, earn a little at the stand, and check on the raccoon guard before the nights start cooling off.",
    page = "Picked two pails of tomatoes before breakfast. Your dad ate one standing by the fence with salt in his palm and got seeds on his shirt again. He swears the ones near the marigolds taste sweeter. I think he just likes looking at the flowers.",
    steps = {
      { kind = "harvest", what = "base.tomato", count = 6, text = "Harvest 6 tomatoes (summer)" },
      { kind = "turned", count = 1, text = "Keep the raccoon off the crops" },
      { kind = "earn", count = 30, text = "Earn $30 at the farm stand" },
    },
    done = "The stand box clinked with coins, and the tomatoes smelled like Berrygust.",
    reward = { money = 25, items = { { "base.carrot_seeds", 8 } } },
  },
  -- ------------------------------------------------ autumn
  {
    id = "base.q_autumn_onions", title = "Braids for the rafters",
    after = { "base.q_supper" }, season = "autumn", seasonDay = 1,
    from = "base.marguerite", sender = "Marguerite",
    greet = "Crisp enough for a cardigan, love. Finally.",
    intro = "Your dad always strung his onions along the porch beam before the damp moved in. Kept them till Seedpril without a soft one.\n\n"
      .. "If you pull four onions and bring them by the store, I'll show you the double-twist knot so they don't drop on anybody's head.",
    steps = {
      { kind = "harvest", what = "base.onion", count = 4, text = "Harvest 4 onions (autumn)" },
      { kind = "give", what = "base.onion", count = 4, to = "base.marguerite", text = "Bring Marguerite 4 onions",
        remind = "Four dry onions, love. Leave the skins on." },
    },
    done = "Marguerite braided the stems fast and hung them on a nail by the door.",
    reward = { money = 15, items = { { "base.carrot_seeds", 6 } }, friends = { ["base.marguerite"] = 1 } },
  },
  {
    id = "base.q_autumn_geese", title = "Notes on the geese",
    after = { "base.q_supper" }, season = "autumn", seasonDay = 4,
    from = "base.paloma", sender = "Paloma",
    greet = "Listen up. Hear them over the ridge?",
    intro = "The old almanac lists the date the first big flock crosses Lookout Ridge every Goldember. I'd like a fresh mark in the margin.\n\n"
      .. "Walk up to the ridge, check the lookout bench, and tell me if the wind is pushing them east or straight down the bay.",
    steps = {
      { kind = "look", where = "base.lookout_ridge", what = "-", text = "Check the lookout bench on Lookout Ridge" },
      { kind = "talk", what = "base.paloma", last = true, text = "Tell Paloma what you saw" },
    },
    done = "Paloma drew a tiny V in pencil beside the Goldember margin.",
    reward = { money = 20, friends = { ["base.paloma"] = 1 } },
  },
  {
    id = "base.q_autumn_walnuts", title = "Stained fingers",
    after = { "base.q_supper" }, season = "autumn", seasonDay = 8,
    from = "base.farida", sender = "Farida",
    greet = "Don't ask about my thumbs. Black walnuts.",
    intro = "The nuts are dropping along the fence faster than the squirrels can argue over them. Hulls stain everything, including your patience.\n\n"
      .. "Bring me four black walnuts when you're out that way. Wear old gloves unless you want brown fingernails till Frostuary.",
    steps = {
      { kind = "visit", what = "base.applewood", text = "Walk past Applewood orchard" },
      { kind = "give", what = "base.black_walnuts", count = 4, to = "base.farida", text = "Bring Farida 4 black walnuts (autumn)",
        remind = "Four black walnuts, husks off if you can manage." },
    },
    done = "Farida cracked one on the stone sill and smiled at the smell.",
    reward = { money = 25, friends = { ["base.farida"] = 1 } },
  },
  {
    id = "base.q_autumn_cellar", title = "Before the ground locks",
    after = { "base.q_supper" }, season = "autumn", seasonDay = 11,
    from = "found", sender = "{name}'s own note",
    intro = "The nights are dropping near zero now. Mum always said you don't really appreciate a cellar until the first hard frost.\n\n"
      .. "I found her list tucked inside the pantry door. I should harvest a few carrots and have a cellar ready before Snowuary arrives.",
    page = "Put the last crate of carrots on the low shelf where the damp stays away. Your dad spent twenty minutes lining them up by size like little orange soldiers. We ate half of them before the snow even stuck.",
    steps = {
      { kind = "harvest", what = "base.carrot", count = 5, text = "Harvest 5 carrots (autumn)" },
      { kind = "craft", what = "base.cellar", count = 1, text = "Have a cellar ready" },
    },
    done = "The cellar smelled of cool earth and cedar, ready for winter.",
    reward = { items = { { "base.wood", 6 } } },
  },
  {
    id = "base.q_autumn_woodpile", title = "Stacking for the hall",
    after = { "base.q_autumn_cellar" }, season = "autumn", seasonDay = 15,
    from = "base.owen", sender = "Owen",
    greet = "{name}! Ever stacked birch in the wind?",
    intro = "Rule one for winter at the hall: dry kindling before the snow flies. Rule two: Owen's knees aren't twenty anymore.\n\n"
      .. "If you bring six pieces of wood and check on the woodpile by the hall, I'll put the kettle on and stop lecturing about drafts.",
    steps = {
      { kind = "visit", what = "base.village", text = "Check the hall woodpile in Bramblewick" },
      { kind = "give", what = "base.wood", count = 6, to = "base.owen", text = "Bring Owen 6 pieces of wood",
        remind = "Six pieces for the hall stove, whenever you can." },
    },
    done = "Owen tapped the finished stack twice and declared it weatherproof.",
    reward = { money = 20, friends = { ["base.owen"] = 1 } },
  },
  {
    id = "base.q_autumn_squash", title = "Loaves for the chill",
    after = { "base.q_autumn_woodpile" }, season = "autumn", seasonDay = 18,
    from = "base.ambrose", sender = "Ambrose",
    greet = "My apron is warm. The morning isn't.",
    intro = "People start asking for heavier bread the minute the maple leaves drop. Roasted squash in rye dough makes the whole street smell good.\n\n"
      .. "Bring me three squash when your vines are done, and I'll bake a test loaf right after the morning batch.",
    steps = {
      { kind = "harvest", what = "base.squash", count = 3, text = "Harvest 3 squash (autumn)" },
      { kind = "give", what = "base.squash", count = 3, to = "base.ambrose", text = "Bring Ambrose 3 squash",
        remind = "Three squash for the rye loaves, no rush." },
    },
    done = "Ambrose set one steaming squash loaf aside with your name on the paper.",
    reward = { money = 25, friends = { ["base.ambrose"] = 1 } },
  },
  {
    id = "base.q_autumn_pawpaw", title = "The quiet orchard",
    after = { "base.q_supper" }, season = "autumn", seasonDay = 22,
    from = "door", sender = "A letter under the door",
    intro = "Pawpaws don't keep, so folks in Port Aldery never saw them. Down by the damp woods they drop soft in Harvember.\n\n"
      .. "See if the beehives at Bramble Corners are tucked in, and bring me two pawpaws if you spot a ripe patch.\n\n"
      .. "Farida",
    steps = {
      { kind = "look", where = "base.bramble_corners", what = "k", text = "Check the beehives at Bramble Corners" },
      { kind = "give", what = "base.pawpaw_fruit", count = 2, to = "base.farida", text = "Bring Farida 2 pawpaws (autumn)",
        remind = "Two soft pawpaws. Bruised ones are fine." },
    },
    done = "Farida cut one open and shared half on the flat of her pocketknife.",
    reward = { money = 25, items = { { "base.green_onion_seeds", 6 } }, friends = { ["base.farida"] = 1 } },
  },
  {
    id = "base.q_autumn_market", title = "Last market bell",
    after = { "base.q_supper", "base.q_market" }, season = "autumn", seasonDay = 25,
    from = "found", sender = "{name}'s own note",
    intro = "The Fivesday market shuts down once Snowuary sets in. Dad always said the last table of the year should be cheerful, even when your fingers are cold.\n\n"
      .. "I found another scrap of Mum's handwriting in the coat pocket. Better serve a few neighbours and tuck the farm in properly.",
    page = "Coldest Fivesday of the year, and nobody wanted to pack up. Your dad traded two bunches of cilantro for a loaf of warm rye and ate half on the walk home. The leaves stuck to our wet boots the whole way.",
    steps = {
      { kind = "serve", count = 3, text = "Serve 3 customers at market" },
      { kind = "pet", what = { "base.barn_cat", "base.farm_dog" }, count = 1, needs = "starter", text = "Pet the {pet}" },
    },
    done = "The market blankets folded up neatly, ready for Mudpril.",
    reward = { money = 30, items = { { "base.stepping_stone", 2 } } },
  },
  -- ------------------------------------------------ winter
  {
    id = "base.q_winter_soup", title = "A warm pot",
    after = { "base.q_supper" }, season = "winter", seasonDay = 1,
    from = "base.owen", sender = "Owen",
    greet = "Shut the door quick, you're letting Frostuary in.",
    intro = "Nothing quiets a windy hall faster than a pot of carrot soup. Even the squeaky chairs settle down when it smells good.\n\n"
      .. "Cook up a batch when the stove's hot and bring a bowl by. My ladle's been lonely since Harvember.",
    steps = {
      { kind = "cook", what = "base.carrot_soup", count = 1, text = "Cook carrot soup" },
      { kind = "give", what = "base.carrot_soup", count = 1, to = "base.owen", text = "Bring Owen carrot soup",
        remind = "One hot bowl of carrot soup whenever you're ready." },
    },
    done = "Owen took one spoonful, sighed, and loosened his wool scarf.",
    reward = { money = 20, friends = { ["base.owen"] = 1 } },
  },
  {
    id = "base.q_winter_tracks", title = "Tracks in the snow",
    after = { "base.q_supper" }, season = "winter", seasonDay = 5,
    from = "base.paloma", sender = "Paloma",
    greet = "Notice how quiet the lane gets after snowfall?",
    intro = "Winter is the easiest time to see who actually lives in the woods. Every fox, rabbit and mouse signs its name in the powder.\n\n"
      .. "Walk out to the North Woods and check the fox den and the boulder by the creek. Tell me what you found.",
    steps = {
      { kind = "look", where = "base.north_woods", what = "I", text = "Check the fox den in the North Woods" },
      { kind = "look", where = "base.north_woods", what = "e", text = "Look at the boulder in the North Woods" },
      { kind = "talk", what = "base.paloma", last = true, text = "Report back to Paloma" },
    },
    done = "Paloma sketched a neat row of fox prints in the winter ledger.",
    reward = { money = 20, friends = { ["base.paloma"] = 1 } },
  },
  {
    id = "base.q_winter_tea", title = "Cold-weather kettle",
    after = { "base.q_supper" }, season = "winter", seasonDay = 9,
    from = "base.farida", sender = "Farida",
    greet = "Hands out of your pockets, let me check.",
    intro = "Frostuary dries out the hands and makes everyone cranky by three o'clock. I'm out of fibre for straining winter tea cloths.\n\n"
      .. "Bring me four pieces of fibre and drop by the hall stove to warm your knuckles on the way home.",
    steps = {
      { kind = "visit", what = "base.village", text = "Walk through Bramblewick" },
      { kind = "give", what = "base.fibre", count = 4, to = "base.farida", text = "Bring Farida 4 pieces of fibre",
        remind = "Four bits of fibre for tea cloths, no hurry." },
    },
    done = "Farida tied off a fresh muslin bundle and handed you a hot mug.",
    reward = { money = 20, friends = { ["base.farida"] = 1 } },
  },
  {
    id = "base.q_winter_spring", title = "Steam on the ridge",
    after = { "base.q_supper" }, season = "winter", seasonDay = 12,
    from = "found", sender = "{name}'s own note",
    intro = "The farm gets too quiet when the ground is frozen hard. Mum always took a thermos up to the hot spring on Lookout Ridge in the middle of winter.\n\n"
      .. "I found her note inside the wool hat box. A walk and a warm soak sounds right.",
    page = "Snow right up to our laces on the ridge trail, and steam rising thick over the limestone pool. Your dad sat on the edge with his boots off pretending he wasn't freezing. Best afternoon we had all Snowuary.",
    steps = {
      { kind = "visit", what = "base.lookout_ridge", text = "Walk up to Lookout Ridge" },
      { kind = "soak", count = 1, text = "Soak in the hot spring on Lookout Ridge" },
    },
    done = "The hot water thawed out the chill all the way to your toes.",
    reward = { items = { { "base.wood", 6 } } },
  },
  {
    id = "base.q_winter_wood", title = "Keeping the oven fed",
    after = { "base.q_winter_soup" }, season = "winter", seasonDay = 16,
    from = "base.ambrose", sender = "Ambrose",
    greet = "Come in, the bakery's the warmest room in town.",
    intro = "Brick ovens eat wood twice as fast when the bay wind hits the flue. My shoulders are tired of hauling splits in the dark.\n\n"
      .. "Bring me five pieces of wood and say hello to your {pet} for me, since it never visits my flour bin.",
    steps = {
      { kind = "pet", what = { "base.barn_cat", "base.farm_dog" }, count = 1, needs = "starter", text = "Pet the {pet}" },
      { kind = "give", what = "base.wood", count = 5, to = "base.ambrose", text = "Bring Ambrose 5 pieces of wood",
        remind = "Five pieces of dry wood for the morning bake." },
    },
    done = "Ambrose stacked the wood beside the oven and dusted off his mittens.",
    reward = { money = 25, friends = { ["base.ambrose"] = 1 } },
  },
  {
    id = "base.q_winter_sap", title = "First thaw, sweet pails",
    after = { "base.q_winter_wood" }, season = "winter", seasonDay = 19,
    from = "door", sender = "A letter under the door",
    intro = "Freezing nights and sunny afternoons means the maple sap is waking up. My grandmother glazed winter buns with syrup whenever we had a spare bottle.\n\n"
      .. "Craft a sap tap, boil down a bottle of maple syrup, and bring it by the bakery before the crows spot it.\n\n"
      .. "Ambrose",
    steps = {
      { kind = "craft", what = "base.sap_tap", count = 1, text = "Craft a sap tap" },
      { kind = "cook", what = "base.maple_syrup", count = 1, text = "Make a bottle of maple syrup" },
      { kind = "give", what = "base.maple_syrup", count = 1, to = "base.ambrose", text = "Bring Ambrose 1 bottle of maple syrup",
        remind = "One bottle of syrup whenever it finishes boiling." },
    },
    done = "Ambrose held the amber bottle up to the window and grinned.",
    reward = { money = 35, friends = { ["base.ambrose"] = 2 } },
  },
  {
    id = "base.q_winter_seeds", title = "Looking toward Mudpril",
    after = { "base.q_supper" }, season = "winter", seasonDay = 23,
    from = "base.marguerite", sender = "Marguerite",
    greet = "Snow's melting off the south eave, love. Look.",
    intro = "Almost time to pull the seed packets out of the tin box and argue about row spacing. Your mum always planned her beds twice before the thaw.\n\n"
      .. "Make a birdhouse for the fence post and bring me a dish of roast carrots so we can plan spring properly.",
    page = "Spread the seed packets across the kitchen table while sleet ticked at the glass. Your dad insisted we had room for three more rows of peas. We never did, and we planted them anyway.",
    steps = {
      { kind = "craft", what = "base.birdhouse", count = 1, text = "Craft a birdhouse" },
      { kind = "cook", what = "base.roast_carrots", count = 1, text = "Cook roast carrots" },
      { kind = "give", what = "base.roast_carrots", count = 1, to = "base.marguerite", text = "Bring Marguerite roast carrots",
        remind = "One dish of roast carrots, love. Keep it warm." },
    },
    done = "Marguerite laid the seed list flat beside the plate and smiled.",
    reward = { money = 25, items = { { "base.carrot_seeds", 8 } }, friends = { ["base.marguerite"] = 1 } },
  },
  -- ------------------------------------------------ the second spring
  {
    id = "base.q_spring2_thaw", title = "After the snow melts",
    after = { "base.q_supper" }, season = "spring", seasonDay = 1, year = 2,
    from = "base.owen", sender = "Owen",
    greet = "Mud's back, {name}. Feels almost familiar.",
    intro = "A whole year in the Wick, and the frost finally let go of the hall steps again. Winter always loosens a few boards I swore were tight.\n\n"
      .. "Walk over to the village green, mow a bit of last year's tall grass at the farm, and bring me four pieces of wood to patch the porch corner.",
    steps = {
      { kind = "mow", count = 3, text = "Mow 3 patches of tall grass" },
      { kind = "visit", what = "base.village", text = "Walk to Bramblewick" },
      { kind = "give", what = "base.wood", count = 4, to = "base.owen", text = "Bring Owen 4 pieces of wood",
        remind = "Four solid pieces for the porch corner." },
    },
    done = "Owen hammered the last nail flush and patted the railing proudly.",
    reward = { money = 20, friends = { ["base.owen"] = 1 } },
  },
  {
    id = "base.q_spring2_peas", title = "Paloma's second try",
    after = { "base.q_supper" }, season = "spring", seasonDay = 4, year = 2,
    from = "base.paloma", sender = "Paloma",
    greet = "I bought a trowel. Please don't laugh.",
    intro = "You made it look so steady last year that I decided to clear a real bed behind the library. No more apologetic radishes.\n\n"
      .. "Plant four snow peas on your farm to get the rhythm right, craft a trellis, and come talk me through how deep to push the seeds.",
    steps = {
      { kind = "plant", what = "base.snow_pea", count = 4, text = "Plant 4 snow peas (spring)" },
      { kind = "craft", what = "base.trellis", count = 1, text = "Craft a trellis" },
      { kind = "talk", what = "base.paloma", last = true, text = "Advise Paloma on her pea bed" },
    },
    done = "Paloma drew a tiny neat diagram of your trellis in her notebook.",
    reward = { money = 20, items = { { "base.bok_choy_seeds", 6 } }, friends = { ["base.paloma"] = 2 } },
  },
  {
    id = "base.q_spring2_bumble", title = "Early wingbeats",
    after = { "base.q_spring2_peas" }, season = "spring", seasonDay = 8, year = 2,
    from = "found", sender = "{name}'s own note",
    intro = "The first bumblebees are out bumping into the fence posts already. Mum always said you never truly know a spring until the bees find your old garden edges.\n\n"
      .. "I found another loose page in the seed tin. Better catch and release two bumblebees and build a bee hotel along the sunny wall.",
    page = "Heard the first heavy buzz by the compost bin this morning. A queen bumblebee wandered straight into my watering can spout, backed out indignantly, and flew off toward the hedge. Spring is officially open for business.",
    steps = {
      { kind = "net", what = "base.bumblebee", count = 2, needs = "insects", text = "Catch and release 2 bumblebees" },
      { kind = "craft", what = "base.bee_hotel", count = 1, text = "Craft a bee hotel" },
    },
    done = "The cedar bee hotel sat snugly on the post, waiting for quiet tenants.",
    reward = { items = { { "base.wood", 5 }, { "base.fibre", 4 } } },
  },
  {
    id = "base.q_spring2_swap", title = "The Mudpril seed swap",
    after = { "base.q_supper" }, season = "spring", seasonDay = 11, year = 2,
    from = "base.marguerite", sender = "Marguerite",
    greet = "Your mum would've had three tables out already.",
    intro = "Owen is dragging the long trestles onto the hall porch for the seed swap, and the townsfolk keep asking what you're bringing this year.\n\n"
      .. "Harvest four bunches of cilantro from the early beds and bring them by the store so I can tie up sample packets the old way.",
    steps = {
      { kind = "harvest", what = "base.cilantro", count = 4, text = "Harvest 4 cilantro (spring)" },
      { kind = "give", what = "base.cilantro", count = 4, to = "base.marguerite", text = "Bring Marguerite 4 cilantro",
        remind = "Four fresh bunches for the seed table, love." },
    },
    done = "Marguerite tucked your cilantro right beside your mum's old ledger.",
    reward = { money = 25, items = { { "base.gai_lan_seeds", 6 } }, friends = { ["base.marguerite"] = 1 } },
  },
  {
    id = "base.q_spring2_lilac", title = "Late spring scent",
    after = { "base.q_supper" }, season = "spring", seasonDay = 15, year = 2,
    from = "base.farida", sender = "Farida",
    greet = "Smell that off the hedgerow? Almost lilac time.",
    intro = "A young neighbour asked me how to tell lilac buds from elderberry before they open. I told them to ask the person who actually walks the lanes.\n\n"
      .. "Check the mossy log with the salamander in the North Woods, then bring me two lilac sprigs once they bloom late in spring.",
    steps = {
      { kind = "look", where = "base.north_woods", what = "p", text = "Check the mossy log in the North Woods" },
      { kind = "give", what = "base.lilac_sprig", count = 2, to = "base.farida", text = "Bring Farida 2 lilac sprigs (late spring)",
        remind = "Two clean lilac sprigs whenever they open." },
    },
    done = "Farida set the sprigs in cool water and nodded with quiet satisfaction.",
    reward = { money = 25, friends = { ["base.farida"] = 1 } },
  },
  {
    id = "base.q_spring2_rye", title = "A baker's apprentice",
    after = { "base.q_supper", "base.q_market" }, season = "spring", seasonDay = 18, year = 2,
    from = "base.ambrose", sender = "Ambrose",
    greet = "Good news: the oven didn't smoke me out.",
    intro = "The girl on the green keeps asking how flour turns into loaves, so I'm letting her braid a practice twist before the morning rush.\n\n"
      .. "Bring me three green onions for the herb buns and serve two neighbours at your Fivesday table so the whole square feels awake.",
    steps = {
      { kind = "serve", count = 2, text = "Serve 2 customers at Fivesday market" },
      { kind = "give", what = "base.green_onion", count = 3, to = "base.ambrose", text = "Bring Ambrose 3 green onions",
        remind = "Three green onions for the morning buns, {name}." },
    },
    done = "Ambrose dusted flour off the table and gave you a warm grin.",
    reward = { money = 25, friends = { ["base.ambrose"] = 1 } },
  },
  {
    id = "base.q_spring2_heron", title = "New legs by the pond",
    after = { "base.q_supper" }, season = "spring", seasonDay = 22, year = 2,
    from = "door", sender = "A letter under the door",
    intro = "I spotted a pair of goslings down near the pond from way back on the trail. Better not get too close, just watch quietly from the bench.\n\n"
      .. "Check the beaver lodge in the North Woods on your walk and let me know if the water looks higher after the melt.\n\n"
      .. "Owen",
    steps = {
      { kind = "look", where = "base.north_woods", what = "F", text = "Check the beaver lodge in the North Woods" },
      { kind = "talk", what = "base.owen", last = true, text = "Tell Owen about the beaver pond" },
    },
    done = "Owen added a spring water-level mark straight into his hall notebook.",
    reward = { money = 20, friends = { ["base.owen"] = 1 } },
  },
  {
    id = "base.q_spring2_stay", title = "Second spring at home",
    after = { "base.q_supper" }, season = "spring", seasonDay = 25, year = 2,
    from = "found", sender = "{name}'s own note",
    intro = "A full year back on the farm, and the mud on my boots finally feels like mine. Mum always kept a spare packet of carrot seed tucked by the back door for whoever showed up hungry.\n\n"
      .. "I should plant a fresh row of carrots, water the beds, and check on the {pet}.",
    page = "Second spring always goes faster than the first. You stop fighting the mud and just buy taller boots. Your dad said once a farm knows your footsteps, it stops hiding the good earth from you.",
    steps = {
      { kind = "plant", what = "base.carrot", count = 5, text = "Plant 5 carrots (spring)" },
      { kind = "water", count = 4, text = "Water 4 garden beds" },
      { kind = "pet", what = { "base.barn_cat", "base.farm_dog" }, count = 1, needs = "starter", text = "Pet the {pet}" },
    },
    done = "The soil smelled sharp and ready, and the {pet} slept in the sun straight through.",
    reward = { money = 30, items = { { "base.wind_chime", 1 } } },
  },
  -- ------------------------------------------------ the third spring
  -- Who smashed Mum's cold frames (Hans, 2026-12-25). Dez and Pim have grown up a bit,
  -- have watched two years of hard work, and own up by themselves. It works whether or
  -- not the frames are mended by then.
  {
    id = "base.q_hooligans", title = "Stones in the glass",
    after = { "base.q_supper" }, season = "spring", seasonDay = 3, year = 3,
    from = "door", sender = "A letter under the door",
    intro = "Dear {name},\n\nIt's Dez and Pim, from the green.\n\n"
      .. "Two years we've watched you bring that farm back. Out in the rain, out in the dark. "
      .. "Every time we walk by there's more of it, and every time we feel worse.\n\n"
      .. "There's something we never told you. We'd like to say it to your face. Will you come and find us?",
    steps = {
      { kind = "talk", what = { "base.townsfolk_dez", "base.townsfolk_pim" }, count = 2, distinct = true,
        text = "Hear Dez and Pim out, in Bramblewick (on the green before 1, then the beach by the dock)",
        says = {
          ["base.townsfolk_dez"] = "Your mum's cold frames. That was us, the winter before you came. Slingshots. We thought nobody was coming back.",
          ["base.townsfolk_pim"] = "We were being stupid. Then you came home and worked so hard, and we never said. I'm so sorry about your mum's glass.",
        } },
      { kind = "give", what = "base.wood", count = 6, to = "base.townsfolk_dez",
        text = "Bring Dez 6 wood, so they can make it right",
        remind = "Let us make it right. Bring us 6 wood. We'll see to your mum's frames, and build you two more.",
        early = "Let us make it right. Hear Pim out too, then bring us 6 wood.",
        thanks = "Good boards, these. Pim's got the glass. Leave it with us." },
    },
    done = "Mum's frames are whole, and I have two new ones. On the last, somebody scratched a tiny heron.",
    reward = { mend = "cold_frame", items = { { "base.cold_frame", 2 } } },
  },
  -- ------------------------------------------------ the wild places and the farms, any time of year
  {
    id = "base.q_place_marsh", title = "Where the mud sighs",
    from = "arrive", at = "base.heron_marsh", sender = "{name}'s own note",
    intro = "Heron Marsh smells just like it did when I was small. Damp cedar, cold water and old leaves.\n\n"
      .. "I should take a closer look at the cattails and reeds, then tell Paloma they are still standing tall.",
    steps = {
      { kind = "look", where = "base.heron_marsh", what = "r", text = "Look at the cattails and reeds at Heron Marsh" },
      { kind = "talk", what = "base.paloma", last = true, text = "Tell Paloma about Heron Marsh" },
    },
    done = "Paloma marked the cattail patch cleanly on her marsh map.",
    reward = { money = 15, friends = { ["base.paloma"] = 1 } },
  },
  {
    id = "base.q_place_sandbar", title = "Stones and driftwood",
    from = "arrive", at = "base.sandbar_point", sender = "{name}'s own note",
    intro = "Sandbar Point stretches out further than I remembered. Dad used to skip flat stones from the end until his shoulder gave up.\n\n"
      .. "I ought to check the big driftwood log by the water and see if Owen still wants a look at it.",
    steps = {
      { kind = "look", where = "base.sandbar_point", what = "L", text = "Find the driftwood log at Sandbar Point" },
      { kind = "talk", what = "base.owen", last = true, text = "Tell Owen about the driftwood log" },
    },
    done = "Owen nodded and wrote the log's measurements on a scrap of paper.",
    reward = { money = 15, friends = { ["base.owen"] = 1 } },
  },
  {
    id = "base.q_place_cedar", title = "The smooth old log",
    from = "arrive", at = "base.cedar_hollow", sender = "{name}'s own note",
    intro = "Cedar Hollow goes quiet the second you step past the first trunk. I found a folded scrap of Mum's handwriting tucked inside my jacket.\n\n"
      .. "She always sat on the smooth old log here when the village felt too loud.",
    page = "Walked down to Cedar Hollow before supper to sit on the smooth log. A chipmunk marched right across my boot like it owned the trail. Nothing in the woods hurries, and I forget that until I come here.",
    steps = {
      { kind = "look", where = "base.cedar_hollow", what = "L", text = "Check the smooth old log at Cedar Hollow" },
      { kind = "look", where = "base.cedar_hollow", what = "r", text = "Look at the reeds at Cedar Hollow" },
    },
    done = "The hollow felt steady and unhurried, just as Mum described.",
    reward = { items = { { "base.wood", 5 } } },
  },
  {
    id = "base.q_place_west_light", title = "The road ends here",
    from = "arrive", at = "base.west_light", sender = "{name}'s own note",
    intro = "The lane stops right at the old West Light. Dad swore the two lighthouses wink at each other over the hills when nobody is watching.\n\n"
      .. "I should check the limestone boulder by the wall, then walk over to see the other light on the sand.",
    steps = {
      { kind = "look", where = "base.west_light", what = "e", text = "Check the limestone boulder at West Light" },
      { kind = "visit", what = "base.east_light", text = "Visit the East Light on the sand" },
    },
    done = "Both towers stood quiet against the bay, keeping their old watch.",
    reward = { money = 20, items = { { "base.stone", 4 } } },
  },
  {
    id = "base.q_place_east_light", title = "The light on the sand",
    from = "arrive", at = "base.east_light", sender = "{name}'s own note",
    intro = "East Light sits straight on the sand, a long way from the stone one at the end of the road. Dad used to say the two of them wink across the hills after dark.\n\n"
      .. "Let me check the driftwood washed up nearby and bring a piece of wood to Owen for the hall bench.",
    steps = {
      { kind = "look", where = "base.east_light", what = "L", text = "Look at the driftwood at East Light" },
      { kind = "give", what = "base.wood", count = 2, to = "base.owen", text = "Bring Owen 2 pieces of wood",
        remind = "Two solid pieces for the bench slats, whenever you can." },
    },
    done = "Owen set the dry wood aside and asked if the oil lamp looked clean.",
    reward = { money = 20, friends = { ["base.owen"] = 1 } },
  },
  {
    id = "base.q_place_harbour", title = "Ropes and quiet water",
    from = "arrive", at = "base.gull_harbour", sender = "{name}'s own note",
    intro = "Gull Harbour smells like tarred rope and wet cedar. No engines rattling at the slip now, just oars knocking softly against the wood.\n\n"
      .. "I should check the driftwood by the breakwater and say hello to the fisherman down on the dock.",
    steps = {
      { kind = "look", where = "base.gull_harbour", what = "L", text = "Look at the driftwood at Gull Harbour" },
      { kind = "talk", what = "base.townsfolk_fisher", text = "Talk to the fisherman" },
    },
    done = "The fisherman lifted two fingers from his oar and smiled.",
    reward = { money = 15 },
  },
  {
    id = "base.q_place_crossing", title = "Half-cut limestone",
    from = "arrive", at = "base.cedar_crossing", sender = "{name}'s own note",
    intro = "Cedar Crossing is all pale brick and quiet workshops. I wonder if anyone still comes out to work the stone yard.\n\n"
      .. "There is a half-cut block of limestone sitting right where the mason left it. Let me take a proper look and tell Marguerite it is still there.",
    steps = {
      { kind = "look", where = "base.cedar_crossing", what = "e", text = "Check the limestone block at Cedar Crossing" },
      { kind = "talk", what = "base.marguerite", last = true, text = "Tell Marguerite about Cedar Crossing" },
    },
    done = "Marguerite sighed fondly and said good stone waits longer than people.",
    reward = { money = 20, friends = { ["base.marguerite"] = 1 } },
  },
  {
    id = "base.q_place_greystone", title = "Swallows in the cab",
    from = "arrive", at = "base.greystone", sender = "{name}'s own note",
    intro = "Greystone used to run on diesel and noise. Now the big tractor sits still in the weeds, and Mum wrote about what moved in.\n\n"
      .. "I should peek at the tractor cab without startling the birds, then pick up a bit of stone on the way home.",
    page = "Walked past Greystone after the engines quit for good. Swallows built a mud nest straight inside the open tractor cab. Your dad laughed till he had to lean on the fence. Best use that machine ever had.",
    steps = {
      { kind = "look", where = "base.greystone", what = "J", text = "Check the stopped tractor at Greystone" },
      { kind = "give", what = "base.stone", count = 3, to = "base.farida", text = "Bring Farida 3 stones",
        remind = "Three flat stones to weigh down my drying cloths." },
    },
    done = "Farida stacked the stones neatly beside her bundle rack.",
    reward = { money = 20, friends = { ["base.farida"] = 1 } },
  },
}
