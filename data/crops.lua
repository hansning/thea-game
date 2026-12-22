-- data/crops.lua: every crop in the game, as plain numbers you can tweak.
-- Each crop has a stable ID (like "base.carrot") so add-on packs can add more later.
-- These are the vegetables Hans grows and sells. Where the numbers come from
-- (real growing data, and how it's turned into game numbers) is in docs/crops.md.
--
-- Only the carrot can be planted so far. The rest are ready for when the
-- seed pouch (in the round menu) and their pictures arrive. Fields marked
-- "later" are written down now but nothing in the game uses them yet.
--
-- What each field means:
--   name       what the player sees
--   realDays   real days from planting out to the first harvest (Ontario)
--   growHours  game hours of WET soil (at full speed) until ready. Worked out
--              below from realDays, so the carrot (70 real days) takes 24.
--   stages     how many pictures it has while growing (the last = ready)
--   row        its row of pictures in assets/sprites/crops.png (stand-ins drawn by
--              tools/make_sprites.py until ChatGPT's crop pictures come)
--   likes      "cool" (spring and autumn; slows and may bolt in summer heat)
--              or "warm" (summer; slow in spring; killed by frost)        later
--   frost      "hardy" (keeps going into late autumn) or "tender"            later
--   water      "low", "medium" or "high": how fast its ground dries          later
--   harvest    "once" (pull it up) or "repeat" (pick again after regrowHours) later
--   regrowHours, picks   for "repeat": hours to the next picking, how many  later
--   yield      how many it gives in a raked bed (lower in rougher ground)   later
--   habit      how it grows, the things that make it feel real            later:
--                spreads = vines reach into this many neighbouring tiles
--                trellis = needs a support (stake, trellis) or yields less
--                tall    = tiles high: hides what's behind it, shades its neighbours
--                bolts   = in summer heat it flowers and turns bitter if not picked
--                block   = grows better with this many of its own kind next to it
--                feedsSoil = leaves the ground better for the next crop (beans, peas)
--                needsBees = needs pollinators (a beehive or bee hotel nearby gives more; src/bees.lua)
--   pests      wild animals that come for it (animal IDs)                   later
--   friends    good neighbours (companion planting)                         later
--   flower     a cut flower, not food (2026-12-22): raccoons leave it alone, and it's
--              drawn with these pictures from data/painted.lua (sprout, growing,
--              in bloom) instead of its row in crops.png: { sheet, pose }
--   keeps      game days it stays sellable once picked, kept cold (a cellar).
--              One real week of cold storage = one game day (research/crops.lua
--              storage). Out in the bag or the wheelbarrow it keeps half as long
--              (at least a day), unless it's cured = true (onions, squash),
--              which keep just as well at room temperature. src/freshness.lua

local farming = require("data.farming")

-- 70 real days = 24 game hours (the carrot); every crop uses the same scale
local HOURS_PER_REAL_DAY = 24 / 70

local crops = {
  ["base.carrot"] = {
    guide = "I tugged up a whole sunset by its feathery top. The orange part is a root that stores food for the plant.",
    name = "Carrot", root = true, realDays = 70, stages = 3,
    keeps = 23,
    likes = "cool", frost = "hardy", water = "medium", harvest = "once", yield = 3,
    pests = { "base.cottontail" }, friends = { "base.onion", "base.green_onion" },
  },
  ["base.bok_choy"] = {
    guide = "The stalks curve like little soup spoons. Both the crunchy stalks and the green leaves are edible.",
    name = "Bok choy", realDays = 45, stages = 3,
    keeps = 3,
    likes = "cool", frost = "hardy", water = "high", harvest = "once", yield = 2,
    habit = { bolts = true },
    pests = { "base.cottontail" }, friends = { "base.cilantro", "base.onion" },
  },
  ["base.cauliflower"] = {
    guide = "I found a cloud tucked inside the leaves. Gardeners call that tight head a curd.",
    name = "Cauliflower", realDays = 70, stages = 4,
    keeps = 2.5,
    likes = "cool", frost = "hardy", water = "high", harvest = "once", yield = 1,
    -- fussy: it needs steady water, and its leaves are tied over the head
    -- to keep it white (a small extra step before picking)
    habit = { bolts = true },
    pests = { "base.cottontail" }, friends = { "base.onion" },
  },
  ["base.gai_lan"] = {
    guide = "I watch for the first little flower buds. Gai lan is tender when picked just before they open.",
    name = "Gai lan", realDays = 60, stages = 3,
    keeps = 2.5,
    likes = "cool", frost = "hardy", water = "medium", harvest = "repeat",
    regrowHours = 6, picks = 3, yield = 2,     -- cut the main stem, side shoots follow
    habit = { bolts = true },
    pests = { "base.cottontail" }, friends = { "base.cilantro" },
  },
  ["base.tomato"] = {
    guide = "A tiny green ball is growing where a yellow flower used to be. A tomato is a fruit, seeds and all.",
    name = "Tomato", realDays = 70, stages = 4,
    keeps = 1,
    likes = "warm", frost = "tender", water = "medium", harvest = "repeat",
    regrowHours = 4, picks = 6, yield = 2,
    habit = { trellis = true },                -- staked or caged; sprawls without
    pests = { "base.raccoon" }, friends = { "base.cilantro", "base.onion" },
  },
  ["base.green_bean"] = {
    guide = "I snapped a bean and found a row of tiny bumps. We eat the whole pod while the seeds are young.",
    name = "Green beans", realDays = 55, stages = 3,
    keeps = 1.5,
    likes = "warm", frost = "tender", water = "medium", harvest = "repeat",
    regrowHours = 3, picks = 5, yield = 2,
    habit = { feedsSoil = true },              -- bush beans: no trellis needed
    pests = { "base.cottontail" }, friends = { "base.corn", "base.squash" },
  },
  ["base.snow_pea"] = {
    guide = "I held a flat pod up to the sun. You can see the little peas right through it!",
    name = "Snow peas", realDays = 60, stages = 3,
    keeps = 1.5,
    likes = "cool", frost = "hardy", water = "medium", harvest = "repeat",
    regrowHours = 3, picks = 5, yield = 2,
    habit = { trellis = true, feedsSoil = true },
    pests = { "base.cottontail" }, friends = { "base.carrot" },
  },
  ["base.pepper"] = {
    guide = "I left one green pepper on the plant. Many peppers change colour as they ripen.",
    name = "Pepper", realDays = 70, stages = 4,
    keeps = 2.5,
    likes = "warm", frost = "tender", water = "medium", harvest = "repeat",
    regrowHours = 5, picks = 5, yield = 1,
    pests = {}, friends = { "base.tomato", "base.onion" },
  },
  ["base.onion"] = {
    guide = "I counted rings until my eyes watered. Each juicy layer is the base of a leaf.",
    name = "Onion", root = true, realDays = 100, stages = 3,
    keeps = 30, cured = true,
    likes = "cool", frost = "hardy", water = "low", harvest = "once", yield = 1,
    pests = {}, friends = { "base.carrot", "base.tomato" },   -- its smell confuses pests
  },
  ["base.green_onion"] = {
    guide = "I snipped a green tip and found a tiny tunnel. Green onion leaves are hollow.",
    name = "Green onions", realDays = 60, stages = 3,
    keeps = 3.5,
    likes = "cool", frost = "hardy", water = "medium", harvest = "repeat",
    regrowHours = 10, picks = 3, yield = 2,    -- cut and come again
    pests = {}, friends = { "base.carrot" },
  },
  ["base.cilantro"] = {
    guide = "I let a patch flower and saved the seeds. In the spice cupboard they go by another name, coriander.",
    name = "Cilantro", realDays = 50, stages = 3,
    keeps = 2,
    likes = "cool", frost = "hardy", water = "medium", harvest = "repeat",
    regrowHours = 6, picks = 2, yield = 2,
    habit = { bolts = true },                  -- bolted cilantro gives coriander seed
    pests = {}, friends = { "base.tomato", "base.bok_choy" },
  },
  ["base.corn"] = {
    guide = "I tried counting the silky threads on an ear. Each one leads to a spot where a kernel can grow.",
    name = "Sweet corn", realDays = 80, stages = 4,
    keeps = 1,
    likes = "warm", frost = "tender", water = "high", harvest = "once", yield = 2,
    habit = { tall = 2, block = 3 },           -- wind-pollinated: plant in blocks
    pests = { "base.raccoon" }, friends = { "base.green_bean", "base.squash" },
  },
  ["base.squash"] = {
    guide = "I peeked under a yellow blossom. A tiny swelling beneath a female flower can grow into a squash.",
    name = "Squash", realDays = 100, stages = 4,
    keeps = 11, cured = true,
    likes = "warm", frost = "tender", water = "medium", harvest = "once", yield = 3,
    habit = { spreads = 1, needsBees = true }, -- winter squash: big vines, keeps all winter
    pests = { "base.raccoon" }, friends = { "base.corn", "base.green_bean" },
  },

  -- Cut flowers (Hans, 2026-12-22), one for each growing season: daisies in early
  -- summer, black-eyed Susans in summer, asters in autumn. Real facts:
  -- research/crops.lua. The leaves borrow vegetable pictures until they're painted.
  ["base.shasta_daisy"] = {
    guide = "I pulled one petal at a time until I noticed the middle. The yellow button is hundreds of tiny flowers packed together.",
    name = "Daisies", realDays = 75, stages = 3,
    keeps = 2,
    likes = "cool", frost = "hardy", water = "medium", harvest = "repeat",
    regrowHours = 6, picks = 3, yield = 3,     -- cutting makes it bloom more
    flower = { { "base.crops", "base.carrot/1" }, { "base.crops", "base.cilantro/2" }, { "base.wildflowers", "daisy" } },
    pests = {}, friends = {},
  },
  ["base.black_eyed_susan"] = {
    guide = "The leaves feel like a cat's tongue. This one grows wild in our meadow, and it hardly minds a dry week.",
    name = "Black-eyed Susans", realDays = 80, stages = 3,
    keeps = 2,
    likes = "warm", frost = "hardy", water = "low", harvest = "repeat",
    regrowHours = 6, picks = 3, yield = 3,
    flower = { { "base.crops", "base.carrot/1" }, { "base.crops", "base.cilantro/2" }, { "base.wildflowers", "susan" } },
    pests = {}, friends = {},
  },
  ["base.new_england_aster"] = {
    guide = "Everything else is winding down, and the asters are just getting started. Monarchs stop here to fill up before the long flight south.",
    name = "Asters", realDays = 100, stages = 3,
    keeps = 2,
    likes = "cool", frost = "hardy", water = "medium", harvest = "repeat",
    regrowHours = 8, picks = 2, yield = 3,
    flower = { { "base.crops", "base.carrot/1" }, { "base.crops", "base.cilantro/2" }, { "base.wildflowers", "aster" } },
    pests = {}, friends = {},
  },
}

-- The order crops are listed in (the seed pouch, and their rows of pictures)
local ORDER = { "carrot", "bok_choy", "cauliflower", "gai_lan", "tomato", "green_bean",
                "snow_pea", "pepper", "onion", "green_onion", "cilantro", "corn", "squash",
                "shasta_daisy", "black_eyed_susan", "new_england_aster" }
for i, key in ipairs(ORDER) do crops["base." .. key].row = i end

-- growHours and growTime (real seconds, which is what the game counts in)
for _, crop in pairs(crops) do
  crop.growHours = crop.growHours or math.floor(crop.realDays * HOURS_PER_REAL_DAY + 0.5)
  crop.growTime = crop.growHours * farming.secondsPerHour
end

return crops
