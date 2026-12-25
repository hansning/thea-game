-- data/quests.lua: Thea's tasks, starting with her first spring (about 2 to 3
-- hours of play at normal speed). Hans asked for "a few hours worth of quests"
-- (2026-12-08). The rules that run them are in src/quests.lua.
--
-- Nobody hands out arrows or markers: tasks arrive as letters or in a chat,
-- and Thea writes them in her journal (Start, the "To do" page).
--
-- Each task:
--   id     = a stable ID (saves use it, so never rename one)
--   title  = its name in the journal
--   after  = tasks that must be done before this one can come along
--   fromDay = optional: not before this day number (day 1 = the first of spring)
--   season = optional ("summer"...): only comes along in that season, from day
--            seasonDay of it (1 to 30), and from that year of the farm on
--            (year = 2: the second spring). They come at least 3 days apart.
--   needs  = optional: { tally = name, count = n }: not before a running total
--            reaches n (main.lua quests.hooks.tally; "standSold" = bunches sold
--            at the farm stand, all time).
--            Checked each morning.
--   from   = how it arrives:
--              "found"  - straight away (Thea's own idea, or a note she finds)
--              "door"   - a letter under the door the next morning
--              "arrive" - the first time she walks into the place in "at" (a place ID)
--              a villager ID - next time Thea talks to them
--   sender = who the letter or chat is from (shown at the top of it)
--   scene  = optional: a little scene that plays instead of the page, once she's
--            out on the farm (data/cutscenes.lua)
--   quiet  = optional: true to start without a page (the journal still lists it)
--   unless = optional: not if this task has already come along (for one that's
--            added in the middle of the story: older saves are past it)
--   indoors = optional: true if the page waits until she's inside
--   intro  = the letter, or what they say when they ask
--   greet  = optional: the villager's line as they start to ask (a default otherwise)
--   steps  = what to do, in order. Each step:
--              kind  = what counts (see src/quests.lua, "kinds of step")
--              what  = optional: which thing counts (an ID, or a list of IDs)
--              count = how many (default 1)
--              distinct = true: each different "what" counts once (3 kinds of bug)
--              where = optional: only in this place (data/overworld.lua place ID)
--              to    = for kind "give": the villager to bring it to
--              remind = for kind "give": what they say if Thea comes empty-handed
--              last  = true: only counts once every other step is done ("tell Paloma")
--              needs = optional: an animal ID, or "insects". If testing mode
--                      (data/testing.lua) has switched that off, the step is
--                      skipped instead of getting stuck.
--              says  = optional, for kind "talk": what each villager says the first time,
--                      { [villager ID] = "..." }, instead of their usual line
--              early = optional, for kind "give": said instead of "remind" while other steps
--                      are left (she may be carrying it already)
--              thanks = optional, for kind "give": what they say when they get it
--              text  = how the journal says it
--   done   = the line when it's finished (also kept in the journal's Notes)
--   page   = optional: a page from Mum's diary, shown when it's finished
--   finale = optional: a longer ending, shown as a letter when it's finished
--   reward = optional: { money = dollars, items = { { item ID, how many } },
--                        friends = { [villager ID] = friendship points },
--                        mend = a kind in data/repairs.lua: all of those are mended }
--
-- Every villager line here is gentle and short: two kids will read them.

local list = {
  -- ------------------------------------------------ part 1: coming home
  {
    id = "base.q_home", title = "Home again",
    from = "found", sender = "A note on the kitchen table", indoors = true,
    intro = "Dear {name},\n\nI've aired the house out and left you bread on the kitchen counter.\n\n"
      .. "Your folks' things are still packed up inside. Take your time with them.\n\n"
      .. "When you're settled, come and see us in town. We're all so glad you're home.\n\n"
      .. "Love, Marguerite (at the general store)",
    steps = {
      { kind = "sort", count = 3, text = "Sort 3 boxes in the house" },
    },
    done = "Three boxes done, and I can see the floor again.",
  },
  -- (Hans, 2026-12-25: "maybe one of the first things we do around the farm is just to
  -- clean it up"). Any junk counts, wherever it lies (data/clutter.lua).
  {
    id = "base.q_tidy", title = "Tidy the yard",
    after = { "base.q_home" }, unless = "base.q_shed",
    from = "found", sender = "{name}'s own note", quiet = true,
    intro = "Loose boards in the grass, and old tins everywhere. Mum would never have stood for it.\n\n"
      .. "I don't need any tools to pick things up. Five pieces, and it'll look like somebody lives here again.",
    steps = {
      { kind = "clear", count = 5, text = "Pick up 5 boards or tins around the yard" },
    },
    done = "Under the last piece, a page out of Mum's old journal, dry as a leaf.",
    -- (Hans, 2026-12-25: a found journal page leads to the first planting)
    page = "\"Spring is when we get started. Tools first, then my little garden: pull the weeds, rake, "
      .. "plant, water. {name} asked why we leave the dandelions. Told {them}: the bees wake up hungry, "
      .. "and dandelions are breakfast.\"",
  },
  -- (Hans, 2026-12-25: the hero starts with empty hands and finds every tool at the shed)
  {
    id = "base.q_shed", title = "Clean up the tool shed",
    after = { "base.q_tidy" }, scene = "shed",
    from = "found", sender = "{name}'s own note",
    intro = "Mum's page says tools first. Dad's shed is just below the porch, and nobody has touched it in ages. "
      .. "I should clean it up and see what still works.\n\n"
      .. "(Walk in under the roof. The rack and the workbench: face one, A.)",
    steps = {
      { kind = "shed", text = "Take down Dad's tools from the rack in the shed" },
      { kind = "scrub", count = 3, text = "Scrub the rust off 3 of them at the workbench" },
    },
    done = "A clean bench and clean tools. That's how Dad always left it at night.",
  },
  -- (Hans, 2026-12-25: the garden is overgrown: weeds, rake, seeds, water. Opening new
  -- ground with the broadfork waits until summer: base.q_broadfork, data/quests_year.lua)
  {
    id = "base.q_bed", title = "Mum's garden",
    after = { "base.q_shed" }, scene = "bed",
    from = "found", sender = "{name}'s own note",
    intro = "\"Spring is when we get started.\" All right, Mum.\n\n"
      .. "Her garden's all weeds, but the soil under them is good. Pull some by hand, rake it smooth, "
      .. "plant, and water.\n\n"
      .. "(L / R change the tool in my hand.)",
    steps = {
      { kind = "pull",  count = 4, text = "Pull weeds in 4 spots in Mum's garden (any tool, or none)" },
      { kind = "rake",  count = 4, text = "Rake 4 spots into beds (rake)" },
      { kind = "plant", count = 4, text = "Plant 4 seeds (seed pouch)" },
      { kind = "water", count = 4, text = "Water them (watering can)" },
    },
    done = "Four little rows of seeds. It's a start.",
  },
  -- The first evening (Hans, 2026-12-24: the first half hour is spent on the farm).
  -- Eating lets the rest of the day go by (src/press_a.lua); going to bed without
  -- supper counts as both, so nobody can get stuck on it.
  {
    id = "base.q_first_night", title = "The first night home",
    after = { "base.q_home", "base.q_bed" }, unless = "base.q_wick",
    from = "found", sender = "{name}'s own note", quiet = true,
    intro = "Marguerite left bread in the kitchen. Supper, then bed. The Wick can wait for the morning.",
    steps = {
      { kind = "supper", text = "Have supper at the wood stove (it lets the day go by)" },
      { kind = "sleep", text = "Sleep in my old bed upstairs" },
    },
    done = "My first night home. I'd forgotten how loud the birds are.",
  },
  {
    id = "base.q_cat", title = "The {pet}",
    after = { "base.q_bed" },
    fromDay = 2,                 -- (the first day is full enough)
    from = "found", sender = "{name}'s own note",
    -- {pet} is "barn cat" or "farm dog", whichever was picked at New Game
    intro = "A {pet} has been watching me from the porch. Mum always put out scraps for one. "
      .. "Maybe this one remembers her.\n\nIt might let me pet it, a little each day.",
    steps = {
      { kind = "pet", what = { "base.barn_cat", "base.farm_dog" }, count = 3, needs = "starter",
        text = "Pet the {pet} on 3 different days" },
    },
    done = "The {pet} has decided I belong here after all.",
  },

  -- ------------------------------------------------ part 2: meet the Wick
  {
    id = "base.q_wick", title = "Meet the Wick",
    -- (it opens the farm's gate: data/opening.lua, the morning after the first night)
    after = { "base.q_home", "base.q_bed", "base.q_first_night" }, scene = "wick",
    from = "found", sender = "{name}'s own note",
    intro = "Marguerite's note said to come and see them once I'm settled. "
      .. "Well, I've got a bed planted. That's settled enough.\n\n"
      .. "I should say hello to her at the general store, Owen at the hall and Paloma at the library.\n\n"
      .. "(Out through the gap in the top fence. On the map, follow the road east along the bay.)",
    steps = {
      { kind = "visit", what = "base.village", text = "Walk into Bramblewick" },
      { kind = "talk", what = { "base.marguerite", "base.owen", "base.paloma" }, count = 3, distinct = true,
        text = "Say hello to Marguerite, Owen and Paloma" },
    },
    done = "You've met everyone. Marguerite pressed a $10 \"welcome home\" into your hand.",
    reward = { money = 10 },
  },
  {
    id = "base.q_stand", title = "The honour box",
    after = { "base.q_wick" },
    from = "base.marguerite", sender = "Marguerite",
    intro = "Folks round here would love fresh vegetables again, {name}.\n\n"
      .. "Put some on your farm stand by the road. People take what they want and leave "
      .. "money in the honour box. Mind you, the whole stack goes out. I always keep three carrots back for soup by selling something else.",
    steps = {
      { kind = "harvest", count = 5, text = "Pick 5 vegetables" },
      { kind = "earn", count = 20, text = "Earn $20 at the farm stand (it sells overnight)" },
    },
    done = "$20 in the honour box! Marguerite sends a packet of bok choy seeds to say well done.",
    reward = { items = { { "base.bok_choy_seeds", 10 } }, friends = { ["base.marguerite"] = 1 } },
  },
  {
    id = "base.q_raccoon", title = "A masked visitor",
    after = { "base.q_wick" },
    from = "base.owen", sender = "Owen",
    intro = "Fair warning: a raccoon's been raiding every garden along the road.\n\n"
      .. "They're clever, so one trick never works for long. Build a scarecrow "
      .. "(press X to craft), set it by your crops, and move it now and then.",
    steps = {
      { kind = "craft", what = "base.scarecrow", text = "Craft a scarecrow" },
      { kind = "place", what = { "base.scarecrow", "base.wind_chime" }, text = "Set it down near your crops" },
      { kind = "turned", count = 2, text = "Keep the raccoon off your crops 2 times" },
    },
    done = "Raccoon tracks that turn right around. Owen left a wind chime on the gatepost: "
      .. "\"Swap it with the scarecrow now and then.\"",
    reward = { items = { { "base.wind_chime", 1 } }, friends = { ["base.owen"] = 1 } },
  },
  -- ------------------------------------------------ part 3: wild neighbours
  {
    id = "base.q_bugs", title = "Paloma's field guide",
    after = { "base.q_wick" },
    from = "base.paloma", sender = "Paloma",
    intro = "I'm writing a new field guide, all by hand, since the computers went quiet.\n\n"
      .. "Would you net a few bugs for me? Just a close look, then let them go. "
      .. "Make a bug net (X), then press B near a bug. Try bumblebees now. Late in spring, look for monarchs by day and fireflies at dusk.",
    steps = {
      { kind = "craft", what = "base.bug_net", text = "Make a bug net" },
      { kind = "net", count = 3, distinct = true, needs = "insects", text = "Net 3 kinds (late spring brings monarchs and fireflies)" },
    },
    done = "Paloma copies your notes into her guide and writes your name underneath.",
    reward = { money = 15, friends = { ["base.paloma"] = 1 } },
  },
  {
    id = "base.q_rabbit", title = "Quiet as a rabbit",
    after = { "base.q_wick" },
    from = "base.paloma", sender = "Paloma",
    intro = "Have you seen the cottontail in your meadow? They're shy. "
      .. "Walk up and it bolts. Stand still, and it creeps closer.\n\n"
      .. "Bring carrots. Patience does the rest.",
    steps = {
      { kind = "tame", what = "base.cottontail", needs = "base.cottontail",
        text = "Win the cottontail's trust (offer carrots, A)" },
    },
    done = "The cottontail lets you sit beside it. It'll nibble your tall grass down each morning.",
  },
  {
    id = "base.q_fox", title = "A friend at dusk",
    after = { "base.q_raccoon" },
    from = "base.owen", sender = "Owen",
    intro = "There's a red fox that trots past your place at dusk. Clever thing.\n\n"
      .. "A fox on your side keeps raccoons honest. Worth making friends with, if it'll let you.",
    steps = {
      { kind = "tame", what = "base.red_fox", needs = "base.red_fox",
        text = "Win the red fox's trust (it comes at dusk)" },
    },
    done = "The fox trots a slow circle round your fields. Some nights, it'll stand guard.",
  },
  {
    id = "base.q_woods", title = "Mum's walk in the woods",
    after = { "base.q_stand" },
    from = "base.marguerite", sender = "Marguerite",
    intro = "Your mum walked in the North Woods every week, rain or shine. "
      .. "She said the animals there kept better time than any clock.\n\n"
      .. "The lane north from your gate goes straight there. Go and see, love.",
    steps = {
      { kind = "visit", what = "base.north_woods", text = "Walk into the North Woods" },
      { kind = "look", where = "base.north_woods", count = 3, distinct = true,
        text = "Look at 3 wildlife spots in the woods (A)" },
    },
    done = "By the fox den, a page from Mum's diary, pressed under a flat stone.",
    page = "\"Fox kits at the den under the old roots today. Four of them, tumbling over each other. "
      .. "I'll bring {name} when {they}'s older. Always so quiet when it matters, that one.\"",
  },
  -- ------------------------------------------------ part 4: the Spring Supper
  {
    id = "base.q_soup", title = "Soup for Marguerite",
    after = { "base.q_woods" },
    fromDay = 6,
    from = "door", sender = "A letter under the door",
    intro = "{name},\n\nMarguerite's caught a spring cold, and she's cross about it. "
      .. "Nothing fixes her like soup. Could you make her some? "
      .. "Three carrots and a little water from your can, on the kitchen stove. If you sold them all, order carrot seeds at the mailbox.\n\nOwen",
    steps = {
      { kind = "cook", what = "base.carrot_soup", text = "Cook soup (3 carrots, 1 water) at my stove" },
      { kind = "give", what = "base.carrot_soup", to = "base.marguerite", text = "Bring the soup to Marguerite",
        remind = "Achoo! Don't mind me, love. Just a spring cold." },
    },
    done = "Marguerite: \"Just like your mum's. Now listen: Owen's planning a supper on the green. "
      .. "The first since the lights went out. You're coming.\"",
    reward = { friends = { ["base.marguerite"] = 2 } },
  },
  {
    id = "base.q_supper", title = "The Spring Supper",
    after = { "base.q_soup" },
    from = "base.owen", sender = "Owen",
    intro = "The Spring Supper is on! Tables on the green, lanterns in the trees.\n\n"
      .. "Everyone brings something. Could you bring six vegetables from your farm? Any kind at all.",
    steps = {
      { kind = "give", what = "veg", count = 6, to = "base.owen", text = "Bring 6 vegetables to Owen",
        remind = "Six vegetables, any kind. It'll be a feast!" },
    },
    done = "The first spring is done. The farm, the Wick and the woods are yours to keep exploring.",
    finale = "Lanterns in the trees. Tables end to end across the green.\n\n"
      .. "Marguerite tells everyone about your soup, twice. Owen makes a speech that goes on a bit. "
      .. "Paloma reads out your field notes, and the kids want to hear all about your animals.\n\n"
      .. "Someone passes you a plate, then another.\n\n"
      .. "Walking home under the stars, you notice you stopped thinking about selling the farm "
      .. "a while ago. One year, then. You'll give it one whole year, and see.",
    reward = { money = 50, friends = { ["base.marguerite"] = 1, ["base.owen"] = 1, ["base.paloma"] = 1 } },
  },
  -- ------------------------------------------------ midyear: the Fivesday market
  -- (Hans, 2026-12-14: the market is already there with its own vendors;
  -- joining it is a midyear goal, offered once Thea's stand has sold well.)
  -- Until this task starts, Thea can't set up at the market (main.lua).
  {
    id = "base.q_market", title = "A table at the market",
    after = { "base.q_stand" },
    needs = { tally = "standSold", count = 30 },
    from = "base.townsfolk_farmer", sender = "The market farmer",
    greet = "{name}! Just who I wanted to see.",
    intro = "Folks keep talking about the vegetables from your stand. Thirty bunches out of an "
      .. "honour box, I hear!\n\n"
      .. "The Fivesday market on the green could use a grower like you. The east table "
      .. "on the north side is free.\n\n"
      .. "Bring a wheelbarrow of your best. Set up from 7 and sell till 1. "
      .. "And come say hello to the rest of us. We don't bite.",
    steps = {
      { kind = "craft", what = "base.wheelbarrow", text = "Craft a wheelbarrow (X, Craft)" },
      { kind = "talk", what = { "base.townsfolk_botanist", "base.townsfolk_fisher", "base.townsfolk_girl",
                                "base.townsfolk_grandma" }, count = 3, distinct = true,
        text = "Say hello to 3 of the other vendors" },
      { kind = "stall", text = "On a Fivesday, set up at the free table (from 7 AM)" },
      { kind = "serve", count = 5, text = "Serve 5 customers at the market" },
    },
    done = "My first market! The market farmer says the east table is mine every Fivesday.",
    page = "\"Fivesday market. Sold out of beans by nine, and a neighbour traded us a dozen "
      .. "eggs for the last of the peas. {name} fell asleep under the table on the sacks. "
      .. "Best morning of the summer.\"",
    reward = { money = 40 },
  },
  -- ------------------------------------------------ the wild places
  -- (Hans, 2026-12-23: "these areas will need quests and ... creatures of sorts".)
  -- One small task each, begun by walking in. The animals: data/shy_animals.lua.
  {
    id = "base.q_cave_bats", title = "Who's asleep in here?",
    from = "arrive", at = "base.sea_cave", sender = "{name}'s own note",
    intro = "It's dark, and something up on the wall just squeaked.\n\n"
      .. "Bats! Mum used to count them for the naturalists' club. There aren't many left, "
      .. "so every one matters.\n\nI'll walk softly and count them for her.",
    steps = {
      { kind = "watch", count = 3, distinct = true, where = "base.sea_cave", text = "Find 3 sleeping bats and watch them (walk, don't run)" },
    },
    done = "Three little brown bats, all sound asleep. I'll tell Paloma. She'll want it in her records.",
    reward = { friends = { ["base.paloma"] = 1 } },
  },
  {
    id = "base.q_bluffs", title = "Old sea, new neighbour",
    from = "arrive", at = "base.ironwood", sender = "{name}'s own note",
    intro = "Dad brought me here to hunt for fossils. We always left them where they were, "
      .. "so the next kid could find them too.\n\n"
      .. "And there are wet footprints on the stone. Small ones. Somebody lives here.",
    steps = {
      { kind = "look", what = "e", where = "base.ironwood", text = "Look at a fossil in the stone" },
      { kind = "watch", what = "base.mink", where = "base.ironwood", text = "Find who left the wet footprints" },
    },
    done = "A mink! It fishes along the rocks, and it wasn't one bit sorry about the footprints.",
    reward = { friends = { ["base.paloma"] = 1 } },
  },
  {
    id = "base.q_lookout", title = "What Dad wouldn't say",
    from = "arrive", at = "base.lookout_ridge", sender = "{name}'s own note",
    intro = "Dad always said there was something at the top of this trail worth the sore legs. "
      .. "He'd never say what. He'd only grin.\n\nUp I go, then.",
    steps = {
      { kind = "look", what = "-", where = "base.lookout_ridge", text = "Take in the view from the lookout bench" },
      { kind = "watch", what = "base.porcupine", where = "base.lookout_ridge", text = "Meet somebody prickly on the way" },
      { kind = "soak", text = "Find Dad's secret at the top" },
    },
    done = "A hot spring, all this time. Oh, Dad. You could have just told us.",
    page = "\"He took me up the mountain again. Two hours of climbing and he wouldn't say a word. "
      .. "Then the steam, coming up through the trees. We stayed till the stars were out. "
      .. "He says we'll bring {name} when those legs are longer.\"",
  },
  {
    id = "base.q_dunes", title = "Tiny tracks",
    from = "arrive", at = "base.whistling_dunes", sender = "{name}'s own note",
    intro = "Tiny tracks in the sand, with a thin line down the middle where a tail dragged.\n\n"
      .. "They all end at the dune grass. Whoever it is comes out in the evening, I'd bet.",
    steps = {
      { kind = "look", what = "r", where = "base.whistling_dunes", text = "Look at the dune grass" },
      { kind = "watch", what = "base.deer_mouse", where = "base.whistling_dunes", text = "Find who made the tracks (after 5 PM)" },
    },
    done = "A deer mouse, with its cheeks full of seeds. A few of those will be dune grass one day.",
    reward = { friends = { ["base.paloma"] = 1 } },
  },
}

-- the rest of the year (data/quests_year.lua)
for _, q in ipairs(require("data.quests_year")) do list[#list + 1] = q end

return list
