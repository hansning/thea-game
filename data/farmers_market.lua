-- data/farmers_market.lua: the Saturday farmers market in Bramblewick.
-- (Design: Hans approved Phase 1 on 2026-12-09; the doc is linked in
-- docs/design.md.) Thea brings produce in her wheelbarrow, sets up at a
-- market table on the green, keeps her crates full and serves a line of
-- customers. Fresh produce and a full-looking stall build her reputation,
-- which brings more people. The rules are in src/farmers_market.lua.
-- Hours are game hours; seconds are real seconds (at 1x speed).

return {
  marketDay = 6,            -- day of the week (data/calendar.lua weekdays): Saturday
  setUp = 7,                -- Thea can set up her stall from 7 AM...
  opens = 8,                -- customers come from 8 AM...
  closes = 13,              -- ...to 1 PM, then everyone packs up
  closedSeasons = { winter = true },   -- no market in the snow

  -- Thea's table: the east one of the two on the north side of the green
  -- (village tile, counting rows from the village's top row). The others
  -- belong to the neighbour vendors (data/villagers.lua "marketDay").
  -- Thea can only set up here once she's been asked to join the market
  -- (the task base.q_market in data/quests.lua).
  stall = { 44, 27 },
  -- where customers stand in line (tiles from the table): first in front of
  -- it, then one tile left and one down each time, which is a straight line
  -- to the left on screen (so they don't stand on top of each other)
  queue = { { 0, 1 }, { -1, 2 }, { -2, 3 }, { -3, 4 }, { -4, 5 } },
  -- where they come from and go back to (village tiles): Main Street,
  -- Market Street and Water Street around the green
  comeFrom = { { 40, 22 }, { 50, 22 }, { 41, 33 }, { 30, 22 } },

  crates = 4,               -- display crates on the table
  crateHolds = 3,           -- bunches (or heads, quarts...) per crate
  barrowHolds = 24,         -- the wheelbarrow (data/recipes.lua base.wheelbarrow)
  armful = 6,               -- without a wheelbarrow, what Thea can carry in her bag
  priceUp = 1.25,           -- market prices: the stand's plus a quarter (you're there in person)

  -- Customers
  perMarket = { 6, 18 },    -- how many come: from reputation 0 to reputation 100
  rainFewer = 0.6,          -- a rainy Saturday brings this share of them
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

  -- What people say (a crop name goes where %s is)
  lines = {
    ask = { "Morning! %s, please.", "Could I get %s?", "Ooh, %s. I'll take those.", "%s, if you've got it." },
    regular = { "Back again for your %s. Best on the green!", "I told my sister about your %s." },
    thanks = { "Lovely, thank you!", "Smells like a garden. Thanks!", "See you next Saturday." },
    tiredSold = { "Hmm, a bit tired, but it'll do for soup." },
    noneLeft = { "No %s today? Next week, then.", "Oh, all gone? No worries." },
    wander = { "I'll come back later, dear.", "Looks like a while. I'll do a lap first." },
  },
  -- who comes to market: the painted townspeople's pictures (data/painted.lua
  -- base.villagers) as stand-ins until there are market-goers of their own
  looks = { "fisher", "girl", "grandma" },

  -- How people say a crop when they ask for it (the rest: its name in small letters)
  say = { ["base.honey"] = "honey", ["base.beeswax"] = "beeswax", ["base.carrot"] = "carrots", ["base.tomato"] = "tomatoes", ["base.green_bean"] = "green beans",
          ["base.snow_pea"] = "snow peas", ["base.pepper"] = "peppers", ["base.onion"] = "onions",
          ["base.green_onion"] = "green onions" },
  plural = { bunch = "bunches", head = "heads", quart = "quarts", pint = "pints", basket = "baskets" },
}
