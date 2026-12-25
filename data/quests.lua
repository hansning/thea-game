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
--            at the farm stand, all time; "brokenFrames" = Mum's cold frames still
--            broken). Checked each morning.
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
--              says  = optional: what's said the moment it counts. For "talk", a line for
--                      each villager: { [villager ID] = "..." }; else Thea's own thought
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
    intro = "Dear {name},\n\nI've aired the house out and left bread in the box.\n\n"
      .. "Your folks' things are still packed up inside. Take your time with them.\n\n"
      .. "When you're settled, come and see us in town. We're all so glad you're home.\n\n"
      .. "Love, Marguerite (at the general store)",
    steps = {
      { kind = "sort", count = 3, text = "Sort 3 boxes in the house" },
    },
    done = "Three boxes done. A loose page from Mum's diary was tucked in the last one.",
    page = "\"First day of spring. Frost gone from the low field by noon. "
      .. "{name} asked why we leave the dandelions. Told {them}: the bees wake up hungry, "
      .. "and dandelions are breakfast.\"",
  },
  -- (Hans, 2026-12-09: a new game starts with only the shovel and the can;
  -- Dad's other tools are in the broken garden shed)
  {
    id = "base.q_shed", title = "The garden shed",
    after = { "base.q_home" }, scene = "shed",
    from = "found", sender = "{name}'s own note",
    intro = "All I've got is a shovel and Mum's old watering can.\n\n"
      .. "Dad kept his tools in the garden shed by the yard. The roof has a hole "
      .. "and boards have fallen across the way in, but they might still be in there.",
    steps = {
      { kind = "shed", text = "Clear the boards from the garden shed" },
    },
    done = "Rusty, every one of them, but good underneath. Thanks, Dad.",
  },
  {
    id = "base.q_bed", title = "A first bed",
    after = { "base.q_shed" }, scene = "bed",
    from = "found", sender = "{name}'s own note",
    intro = "Dad's old map has \"good soil\" circled in pencil by the old field.\n\n"
      .. "A first bed, then. Mow the tall grass, dig the old field over with the shovel, "
      .. "rake it smooth, plant, and water.\n\n"
      .. "(The right tool comes to hand by itself. L / R switch tools.)",
    steps = {
      { kind = "mow",    count = 4, text = "Mow 4 patches of tall grass" },
      { kind = "loosen", count = 4, text = "Dig over 4 tiles of the old field" },
      { kind = "rake",   count = 4, text = "Rake 4 tiles into beds" },
      { kind = "plant",  count = 4, text = "Plant 4 seeds" },
      { kind = "water",  count = 4, text = "Water them" },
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
    intro = "Marguerite left bread in the box. Supper, then bed. The Wick can wait for the morning.",
    steps = {
      { kind = "supper", text = "Have supper at the wood stove (it lets the day go by)" },
      { kind = "sleep", text = "Sleep in my old bed upstairs" },
    },
    done = "My first night home. I'd forgotten how loud the birds are.",
  },
  {
    id = "base.q_cat", title = "The barn cat",
    after = { "base.q_bed" },
    fromDay = 2,                 -- (the first day is full enough)
    from = "found", sender = "{name}'s own note",
    intro = "A grey cat has been watching me from the porch. Mum always fed a barn cat. "
      .. "Maybe this one was hers.\n\nShe might let me pet her, a little each day.",
    steps = {
      { kind = "pet", what = "base.barn_cat", count = 3, needs = "base.barn_cat",
        text = "Pet the barn cat on 3 different days" },
    },
    done = "The barn cat has decided you belong to her now.",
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
  -- The Wick's hooligans (Hans, 2026-12-25): who broke Mum's cold frames, and how they
  -- make it right. It only comes along while there's a broken one left to mend.
  {
    id = "base.q_hooligans", title = "Stones in the glass",
    after = { "base.q_wick" }, fromDay = 4,
    needs = { tally = "brokenFrames", count = 1 },
    from = "door", sender = "A note under the door, not signed",
    intro = "sorry about the glass boxes by your house.\n\n"
      .. "it was winter and nobody lived there and we were seeing who had the best aim. "
      .. "we didn't know anyone was coming home.\n\n"
      .. "don't come looking for us.\n\n"
      .. "(There's no name. Only a drawing of a bird with very long legs, standing on one of them.)",
    steps = {
      { kind = "look", what = "cold_frame", text = "Look at Mum's broken cold frames, beside the house",
        says = "A round beach stone, right in the middle of the glass. So it wasn't the weather. That was a slingshot." },
      { kind = "talk", what = { "base.townsfolk_dez", "base.townsfolk_pim" }, count = 2, distinct = true,
        text = "Find the two who did it, in Bramblewick (on the green before 1, then the beach by the dock)",
        says = {
          ["base.townsfolk_dez"] = "The frames? ...Fine. It was us. Only the glass, I swear. We thought nobody was coming back.",
          ["base.townsfolk_pim"] = "You found us! I told Dez the bird was too good a clue. I'm really sorry about your mum's glass.",
        } },
      { kind = "give", what = "base.wood", count = 6, to = "base.townsfolk_dez",
        text = "Bring Dez 6 wood, and the two of them will mend the frames",
        remind = "Bring us 6 wood and we'll mend every frame. Pim's uncle has old window glass. Deal?",
        early = "We'll mend them, promise. Have a word with Pim too, and count the broken frames at home. Then bring us 6 wood.",
        thanks = "You really came back. Right. Pim, get the glass. We're fixing this today." },
    },
    done = "They ran all the way to the farm. Mum's cold frames are whole again, and on the end one, very small, somebody has scratched a heron.",
    reward = { mend = "cold_frame" },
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
