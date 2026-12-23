-- data/bees.lua: the numbers for keeping honeybees (Hans, 2026-12-11).
--
-- The smallest version: Thea crafts a hive (or buys one at the hardware
-- store), sets it down, and orders a colony of bees by mail in spring or
-- early summer. The bees fill the hive with honey from flowers within
-- reach, and help nearby crops that need bees. Thea takes the honey above
-- the bees' own winter share, so the colony never starves: no fail state.
--
-- Real-life basis (research/farm_animals.lua base.honeybee has the sources):
--   * Ontario hives made about 32 kg (70 lb) of honey each in 2023.
--   * A colony should weigh at least 32 kg going into winter: it lives on
--     its own honey until spring.
--   * Beeswax is a small by-product, about 1 to 2 % of the honey.
-- The game shrinks that to jars: one jar is 500 g. A hive in a good spot
-- fills 25 to 40 jars over a year, and keeps about 10 for itself.

return {
  reach = 6,          -- tiles: flowers this close feed the hive (real bees fly kilometres)
  hotelReach = 3,     -- tiles: the wild bees from a bee hotel stay close to home
  -- honey a day, in jars, for each flowering tile in reach, before the season
  perFlower = 0.04,
  maxPerDay = 2.5,    -- even a sea of flowers can't fill it faster than this
  -- how busy the bees are each season (spring flowers are few, summer is the flow)
  season = { spring = 0.5, summer = 1, autumn = 0.4, winter = 0 },
  holds = 40,         -- jars: when it's this full the bees stop storing
  share = 10,         -- jars: the bees' winter share. Thea only takes what's above it
  winterEat = 1,      -- jars the bees eat each winter day (and spring brings them back up)
  waxEvery = 8,       -- one block of beeswax for every 8 jars taken
  -- What counts as a flowering tile in reach:
  --   the wildflower meadow, a crop past half grown (in flower), and the
  --   trees and shrubs of data/plants.lua that list bees = true (double: a
  --   flowering shrub is a big bunch of flowers).
  flowers = { meadow = 1, crop = 1, shrub = 2 },
  -- the colony, ordered at the mailbox (comes in the post the next morning,
  -- as real package bees do in spring). { 1, 5 } = parts of the season, out of ten (data/calendar.lua)
  colony = { price = 30, seasons = { spring = true, summer = { 1, 5 } } },
  -- crops that need bees (data/crops.lua habit.needsBees) give this many more
  -- when a hive or a bee hotel is close enough
  pollinated = 1,
}
