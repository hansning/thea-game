-- data/farming.lua: numbers for working the soil, energy and the day.
-- Tweak freely.

local farming = {
  runSpeed = 1.6,  -- times walking speed, including touch
  runEnergyPerSecond = 0,  -- running is free (Hans, 2026-12-25: "you get tired way too easily")
  tiredGrowth = 0.85,
  cellarCapacity = 40,
  compost = {scraps=4, fibre=2, mornings=5, yield=4, growth=1.25},
  trellisBonus = 1,
  seedMornings = 3,  -- a plant with a ribbon ripens its seed this long
  seedYield = 6,     -- and gives this many
  -- Watering: on a mild day, wet ground stays wet for 8 game hours, so you
  -- water about twice a day (morning and afternoon). Hot days dry it twice
  -- as fast, cloudy days slower, and rain waters everything (data/weather.lua).
  -- Nights are cool, so ground dries at half speed: water in the evening
  -- and crops keep growing while Thea sleeps.
  wetHours = 8,
  nightDrying = 0.5,
  mulchDrying = 0.5,  -- straw mulch: ground dries at half speed
  bigCanCapacity = 14, -- after crafting the bigger can
  canCapacity = 8,    -- how many tiles one full watering can will water

  -- You can plant into any ground, but better-prepared soil grows faster
  -- and gives more carrots. growth = how fast (1 = full speed),
  -- yield = carrots you pick from one plant.
  --
  -- How it balances: a raked bed costs 3.5 energy to prepare (mow 1 + broadfork 1.5
  -- + rake 1) but grows at full speed and gives 3 carrots. Planting straight
  -- into tall grass costs nothing extra, but grows at less than half speed and
  -- gives 1. Loosened soil is the middle road: 2 carrots, a bit less work.
  weeds = { interval=3, growth=0.75, soils={fallow=true, meadow=true, grass=true, hard=true} },

  soils = {
    fallow = { name = "tall grass",    growth = 0.4,  yield = 1 },
    meadow = { name = "wildflower meadow", growth = 0.4, yield = 1 },
    grass  = { name = "mowed grass",   growth = 0.55, yield = 1 },
    hard   = { name = "packed soil",   growth = 0.7,  yield = 1 },
    loose  = { name = "loosened soil", growth = 0.9,  yield = 2 },
    bed    = { name = "a raked bed",   growth = 1.0,  yield = 3 },
  },

  -- Energy: tools use some, a night's sleep fills it back up. Only real work costs
  -- any: walking, running, planting and filling in a hole are free, so she can always
  -- get home, get a seed in, and put right a hole (Hans, 2026-12-25; about half of
  -- what it was). A full day is about 60 to 100 jobs.
  energyMax = 100,
  energyCost = {
    mow = 1, loosen = 1.5, rake = 1, plant = 0, water = 0.5, sweep = 0.5,
    dig = 2, pile = 1, chop = 2,
    fillIn = 0,     -- putting the earth back in a hole
    pull = 0,       -- weeds out by hand
    clear = 1,      -- picking up a piece of clutter (data/clutter.lua)
    repair = 2,     -- mending something (data/repairs.lua)
  },
  forkBonus = 1,    -- how many more carrots or onions (crops with root = true) come up with the garden fork
  rowEffort = 0.5,  -- push tools: each tile after the first costs half the energy
  -- Grass left alone grows back: mowed grass turns tall after tallAfter
  -- days, and tall grass becomes a weedy wildflower meadow after
  -- meadowAfter days (counted from the last mowing). Nothing grows in winter.
  -- Mowing a meadow gives meadowFibre fibre.
  -- Bare earth outside the garden (a hole filled in, a mound) is grass again after
  -- healAfter mornings (Hans, 2026-12-25). Farmland stays open: beds never grow over.
  wild = { tallAfter = 4, meadowAfter = 10, meadowFibre = 2, healAfter = 3 },
  -- How fast a crop grows in each season, by what it likes (data/crops.lua
  -- "likes"). Warm crops (tomato, squash) crawl in cool spring and autumn;
  -- cool crops (lettuce-like greens, peas) slow down in summer heat.
  seasonFit = {
    warm = { spring = 0.5, summer = 1, autumn = 0.5, winter = 0 },
    cool = { spring = 1, summer = 0.6, autumn = 1, winter = 0 },
  },

  -- New farmland: the broadfork and rake only work on fields. To make a new
  -- field, hire the neighbour at the mailbox: Thea sets a stake at one corner
  -- and another at the opposite corner (Hans, 2026-12-09: drawn, not a fixed
  -- size), and next morning the neighbour's horses have ploughed everything
  -- between them (loosened, ready for the rake). The price is perTile dollars
  -- for each tile that gets ploughed (the old 4x4 field was $25, about $1.50 a
  -- tile), never less than minCost. maxSide = the longest side, in tiles.
  -- who = the neighbour whose horses plough (Hans, 2026-12-10; names may change)
  plough = { perTile = 1.5, minCost = 6, maxSide = 12, who = "Ms. Akres" },

  -- Trees: chops to fell one, wood it gives, days until the stump grows back
  tree = { chops = 3, wood = 3, regrowDays = 6,
  },

  -- The day: from 6 AM (sunrise and sunset change with the season, see
  -- data/calendar.lua), and at 10 PM Thea gets
  -- sleepy and goes to bed. secondsPerHour is real seconds per game hour
  -- at normal (1x) speed, so 40 makes a whole day (6 AM to 10 PM) last
  -- about 11 minutes (Hans found 20, about 5 minutes, too quick).
  -- R2 or V changes the speed (see speeds).
  dayStartHour = 6,
  bedtimeHour = 22,
  secondsPerHour = 40,
  speeds = { 0.5, 1, 1.5, 2, 3 },
  startSpeed = 2,      -- which of the speeds to start on (2 = 1x)
  -- Resting in Dad's armchair (src/rest.lua): 20 makes a game hour about 2 seconds
  restSpeed = 20,
  restUntil = 20,      -- she gets up at 8 PM, before bed (sitting down later is fine)
}

-- What a new field of n ploughed tiles costs, in whole dollars
function farming.ploughCost(n)
  return math.max(farming.plough.minCost, math.ceil(n * farming.plough.perTile))
end

-- The same time in real seconds, which is what the game counts in
farming.wetTime = farming.wetHours * farming.secondsPerHour

return farming
