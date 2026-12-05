-- data/farming.lua: numbers for working the soil, energy and the day.
-- Tweak freely.

local farming = {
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
  -- How it balances: a raked bed costs 7 energy to prepare (mow 2 + broadfork 3
  -- + rake 2) but grows at full speed and gives 3 carrots. Planting straight
  -- into tall grass costs nothing extra, but grows at less than half speed and
  -- gives 1. Loosened soil is the middle road: 2 carrots, a bit less work.
  soils = {
    fallow = { name = "tall grass",    growth = 0.4,  yield = 1 },
    meadow = { name = "wildflower meadow", growth = 0.4, yield = 1 },
    grass  = { name = "mowed grass",   growth = 0.55, yield = 1 },
    hard   = { name = "packed soil",   growth = 0.7,  yield = 1 },
    loose  = { name = "loosened soil", growth = 0.9,  yield = 2 },
    bed    = { name = "a raked bed",   growth = 1.0,  yield = 3 },
  },

  -- Energy: tools use some, a night's sleep fills it back up
  energyMax = 100,
  energyCost = {
    mow = 2, loosen = 3, rake = 2, plant = 1, water = 1, sweep = 1,
    dig = 4, pile = 2, chop = 3,
  },
  -- Grass left alone grows back: mowed grass turns tall after tallAfter
  -- days, and tall grass becomes a weedy wildflower meadow after
  -- meadowAfter days (counted from the last mowing). Nothing grows in winter.
  -- Mowing a meadow gives meadowFibre fibre.
  wild = { tallAfter = 4, meadowAfter = 10, meadowFibre = 2 },
  -- How fast a crop grows in each season, by what it likes (data/crops.lua
  -- "likes"). Warm crops (tomato, squash) crawl in cool spring and autumn;
  -- cool crops (lettuce-like greens, peas) slow down in summer heat.
  seasonFit = {
    warm = { spring = 0.5, summer = 1, autumn = 0.5, winter = 0 },
    cool = { spring = 1, summer = 0.6, autumn = 1, winter = 0 },
  },

  -- Trees: chops to fell one, wood it gives, days until the stump grows back
  tree = { chops = 3, wood = 3, regrowDays = 6,
  },

  -- The day: from 6 AM (sunrise and sunset change with the season, see
  -- data/calendar.lua), and at 10 PM Thea gets
  -- sleepy and goes to bed. secondsPerHour is real seconds per game hour
  -- at normal (1x) speed, so 20 makes a whole day (6 AM to 10 PM) last
  -- about 5 minutes. The Y button changes the speed (see speeds).
  dayStartHour = 6,
  bedtimeHour = 22,
  secondsPerHour = 20,
  speeds = { 0.5, 1, 1.5, 2, 3 },
  startSpeed = 2,      -- which of the speeds to start on (2 = 1x)
}

-- The same time in real seconds, which is what the game counts in
farming.wetTime = farming.wetHours * farming.secondsPerHour

return farming
