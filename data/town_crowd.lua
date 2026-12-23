-- data/town_crowd.lua: the people who come into Bramblewick for the weekend
-- (Hans, 2026-12-22: town is busiest on Fivesday). They're only in town on
-- Fivesdays, on top of the villagers of data/villagers.lua. They wander from
-- one spot to the next, and say a line if Thea talks to them. Nothing about
-- them is saved. The rules are in src/town_crowd.lua.

return {
  count = 10,             -- how many come over a dry Fivesday
  winter = 6,             -- in winter there's no market, but people still visit the shops
  rain = 0.6,             -- a rainy Fivesday brings this share of them
  arrive = { 7.5, 10 },   -- they turn up between these hours...
  leave = { 13, 18 },     -- ...and head home between these
  stay = { 10, 25 },      -- real seconds at one spot before moving on

  -- Where they come in and go out: the same corners as the market's customers
  -- (data/farmers_market.lua comeFrom).
  -- Where they stop, in village tiles (row 1 = the village's top row).
  -- Clear of the line at Thea's market table.
  market = { { 48, 38 }, { 50, 38 }, { 53, 38 }, { 48, 43 }, { 50, 42 }, { 53, 42 }, { 55, 43 }, { 60, 42 } },
  shops = { { 50, 28 }, { 57, 28 }, { 62, 28 }, { 35, 28 }, { 42, 34 }, { 64, 36 }, { 26, 28 }, { 72, 28 } },

  -- Who they look like: the painted townspeople, washed with a pale colour
  -- (data/palette.lua) so they don't look like twins. Pictures of their own can come later.
  looks = {
    { painted = "grandma", wash = "lavender_light" }, { painted = "farmer", wash = "sky" },
    { painted = "girl", wash = "wheat_light" }, { painted = "botanist", wash = "sprout" },
    { painted = "fisher", wash = "lake_light" },
  },

  -- What they say
  atMarket = {
    "I only came for eggs. Now look at my arms!", "We walk in every Fivesday. My feet know the way.",
    "Is there any pie left? Don't tell me if there isn't.", "Everyone I know is on this green today.",
    "I squeezed one tomato and got a look. Fair enough.", "The bread went early. It always does.",
  },
  inTown = {
    "Fivesday at last. No chores till tomorrow!", "We came in to see the shops and see some faces.",
    "I've run into three cousins, and it's not even noon.", "Bramblewick's a proper town on a Fivesday.",
  },
  inWinter = {
    "No market in the snow, but a walk does you good.", "I came in for lamp oil and stayed for the chat.",
    "Stamp your boots. It helps, I promise.", "The Wick looks lovely with frost on the roofs.",
  },
}
