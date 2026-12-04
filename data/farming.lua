-- data/farming.lua: numbers for working the soil, energy and the day.
-- Tweak freely.

return {
  wetTime = 30,       -- seconds a watered tile stays wet; crops only grow while wet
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
    grass  = { name = "mowed grass",   growth = 0.55, yield = 1 },
    hard   = { name = "packed soil",   growth = 0.7,  yield = 1 },
    loose  = { name = "loosened soil", growth = 0.9,  yield = 2 },
    bed    = { name = "a raked bed",   growth = 1.0,  yield = 3 },
  },

  -- Energy: tools use some, a night's sleep fills it back up
  energyMax = 100,
  energyCost = {
    mow = 2, loosen = 3, rake = 2, plant = 1, water = 1, sweep = 1,
  },

  -- The day: from 6 AM, the sun sets at 8 PM, and at 10 PM Thea gets
  -- sleepy and goes to bed. secondsPerHour is real seconds per game hour,
  -- so 30 makes a whole day (6 AM to 10 PM) last 8 minutes.
  dayStartHour = 6,
  sunsetHour = 20,
  bedtimeHour = 22,
  secondsPerHour = 30,
}
