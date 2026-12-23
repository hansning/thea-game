-- data/farmers_market.lua: the Fivesday farmers market in Bramblewick.
-- (Design: Hans approved Phase 1 on 2026-12-09; the doc is linked in
-- docs/design.md.) Thea brings produce in her wheelbarrow, sets up at a
-- market table on the green, keeps her crates full and serves a line of
-- customers. Fresh produce and a full-looking stall build her reputation,
-- which brings more people. The rules are in src/farmers_market.lua.
-- Hours are game hours; seconds are real seconds (at 1x speed).

return {
  marketDay = 5,            -- day of the week (data/calendar.lua weekdays): Fivesday
  setUp = 7,                -- Thea can set up her stall from 7 AM...
  opens = 8,                -- customers come from 8 AM...
  closes = 13,              -- ...to 1 PM, then everyone packs up
  closedSeasons = { winter = true },   -- no market in the snow

  -- Thea's table: the east one of the two on the north side of the green
  -- (village tile, counting rows from the village's top row). The others
  -- belong to the neighbour vendors (data/villagers.lua "marketDay").
  -- Thea can only set up here once she's been asked to join the market
  -- (the task base.q_market in data/quests.lua).
  stall = { 60, 37 },
  -- which painted stall stands at each "!" on the map, by "column,row" in the
  -- village (names: data/painted.lua stallPoses). Thea's stays bare, because
  -- the game lays her own crates on it.
  tables = { ["49,37"] = "vegetables", ["54,37"] = "fish", ["60,37"] = "bread",
             ["49,41"] = "flowers", ["54,41"] = "yarn", ["60,41"] = "honey" },
  -- the tables at a farm further out, left to right (stocked until winter)
  farmTables = { "vegetables", "honey", "flowers" },
  -- a seller walks up behind the stall (their "stall" spot), then steps in
  -- behind the counter by this much (tiles)
  stepIn = { 0.1, 0.8 },
  -- where customers stand in line (tiles from the table): first in front of
  -- it, then one tile left and one down each time, which is a straight line
  -- to the left on screen (so they don't stand on top of each other)
  queue = { { 0, 1 }, { -1, 2 }, { -3, 3 }, { -4, 4 }, { -5, 5 } },
  -- (one extra tile left after the second, past the stall on the south side)
  -- where they come from and go back to (village tiles): Main Street,
  -- Market Street and Water Street around the green
  comeFrom = { { 54, 30 }, { 68, 30 }, { 56, 45 }, { 41, 30 } },

  crates = 4,               -- display crates on the table
  crateHolds = 3,           -- bunches (or heads, quarts...) per crate
  barrowHolds = 24,         -- the wheelbarrow (data/recipes.lua base.wheelbarrow)
  armful = 6,               -- without a wheelbarrow, what Thea can carry in her bag
  priceUp = 1.25,           -- market prices: the stand's plus a quarter (you're there in person)

  -- Customers
  perMarket = { 6, 18 },    -- how many come: from reputation 0 to reputation 100
  rainFewer = 0.6,          -- a rainy Fivesday brings this share of them
  fullHelps = 1.5,          -- a full-looking stall draws them in this much faster than an empty one
  patience = 30,            -- real seconds the first in line waits before "I'll come back later"
  asks = { 1, 2 },          -- how many things one customer asks for
  askOnDisplay = 0.8,       -- chance they ask for something on the table (else anything in season)

  -- Reputation (0 to 100, saved)
  reputation = {
    start = 10,
    justPicked = 1,         -- per bunch sold, by its freshness (src/freshness.lua)
    fresh = 0.5,
    tired = -1,             -- a wilted bunch: people notice
    fullHour = 1,           -- each market hour the crates look full (at least three quarters)
    wandered = -1,          -- someone gave up waiting
  },
  regularFrom = 40,         -- from this reputation, some customers are regulars

  -- What people say. ChatGPT wrote most of these (docs/writing/market_chatter.md,
  -- 2026-12-13); Claude reworded some to fit. In "ask" and "regular", %s becomes
  -- the whole order ("a bunch of carrots and 2 quarts of tomatoes"), so those
  -- lines must read well with "a ..." in the blank. In "noneLeft", %s is just
  -- the crop ("carrots"). Keep each line short: it shows in a speech box.
  lines = {
    ask = {
      "Morning! %s, please.", "Could I get %s?", "Ooh, %s. I'll take those.",
      "%s, if you've got it.", "Have you got %s today?", "I'll try %s, please.",
      "Just %s for me, thanks.", "Those look lovely. I'll have %s.",
      "May I have %s, please?",
    },
    regular = {
      "Back again for %s. Best on the green!", "Back for my usual: %s!",
      "My sister loved them. I'll take %s.", "Did you save me %s?",
      "I told the neighbours! I'll have %s.", "Same as last week: %s, please.",
      "I was hoping you'd have %s.", "Last week's went fast. I'll take %s.",
      "Good to see you! I'll have %s.",
    },
    thanks = {
      "Lovely, thank you!", "Smells like a garden. Thanks!", "See you next Fivesday.",
      "That's just right. Thanks!", "I'll enjoy these tonight.", "Thanks kindly. See you soon!",
      "A treat for the kitchen. Thanks!", "Much obliged!", "You've made supper easy.",
      "Thanks! Have a good market.",
    },
    seedlingThanks = {      -- they only bought seedlings
      "I know just the spot for it. Thanks!", "I'll let you know how it does!",
      "Sun and water, right? Thanks!", "Wish me luck with it!",
    },
    tiredSold = {
      "Hmm, a bit tired, but it'll do for soup.", "A little soft, but fine for soup.",
      "These can go in the stew.", "I'll cook them up tonight.", "A bit weary, but still tasty.",
      "Perfect for the compost pot? Kidding!", "I'll use these before supper.",
      "Not crisp, but still a nice find.", "They'll do nicely in a sauce.",
    },
    noneLeft = {
      "No %s today? Next week, then.", "Oh, all gone? No worries.", "I came a little too late!",
      "No %s left? I'll try another.", "The early birds got them, eh?",
      "I'll save a spot for next week.", "Sold out already? Good for you!",
      "I'll come earlier next Fivesday.",
    },
    wander = {
      "I'll come back later, dear.", "Looks like a while. I'll do a lap first.",
      "I'll come back after a little walk.", "No rush. I'll browse the green.",
      "I'll give my feet a stretch.", "A little lap, then back I come.",
      "I'll look at the flowers meanwhile.", "I'll wander and be right back.",
    },
    -- small talk said before an order now and then (smallTalk below)
    praise = {
      "These look like they were just picked.", "Your farm must be lovely this time of year.",
      "Your parents had a fine stall here.", "This table feels just like old times.",
      "The garden's doing you proud.", "Such bright greens. What a treat!",
      "Your folks would smile to see this.",
    },
    weather = {          -- dry days
      "A fine day to be outdoors.", "Looks like the clouds might behave.",
      "The sun found us after all.", "Good market weather, I'd say.",
      "Wind's carrying the bakery smell over.", "Hope your hat stays on today!",
    },
    rainy = {            -- wet days
      "A little drizzle won't hurt the beans.", "Wet one today, eh?",
      "Good thing veg likes rain.",
    },
    -- ChatGPT's "haggle" lines wait in docs/writing/market_chatter.md until
    -- there's a way to agree a lower price.
  },
  smallTalk = 0.35,         -- chance a customer chats before ordering
  -- who comes to market: the painted townspeople's pictures (data/painted.lua
  -- base.villagers) as stand-ins until there are market-goers of their own
  looks = { "fisher", "girl", "grandma" },

  -- How people say a crop when they ask for it (the rest: its name in small letters)
  say = { ["base.honey"] = "honey", ["base.beeswax"] = "beeswax", ["base.carrot"] = "carrots", ["base.tomato"] = "tomatoes", ["base.green_bean"] = "green beans",
          ["base.snow_pea"] = "snow peas", ["base.pepper"] = "peppers", ["base.onion"] = "onions",
          ["base.green_onion"] = "green onions", ["base.shasta_daisy"] = "daisies",
          ["base.black_eyed_susan"] = "black-eyed Susans", ["base.new_england_aster"] = "asters" },
  plural = { bunch = "bunches", head = "heads", quart = "quarts", pint = "pints", basket = "baskets" },
}
