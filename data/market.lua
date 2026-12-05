-- data/market.lua: money. Selling at the farm stand and buying seeds by mail.
--
-- The farm stand works like the honour-box stands along County roads: Thea
-- puts produce out, and overnight passers-by take what they want and leave
-- money in the box. For now everything on the stand sells each night.
--
-- Seeds come by mail order: order from the mailbox, and the packets arrive
-- the next morning. Prices are in dollars, rough County farm-stand prices
-- for one picking (a bunch, a head, an ear...). Tweak them freely.
--   sell   = what one picked crop earns at the stand
--   packet = what a seed packet costs, and seeds = how many seeds are in it

return {
  startMoney = 20,
  startSeeds = { ["base.carrot"] = 10 },   -- a new farm starts with these

  crops = {
    ["base.carrot"]      = { sell = 2, packet = 3, seeds = 10 },
    ["base.bok_choy"]    = { sell = 3, packet = 4, seeds = 8 },
    ["base.cauliflower"] = { sell = 5, packet = 5, seeds = 6 },
    ["base.gai_lan"]     = { sell = 4, packet = 4, seeds = 8 },
    ["base.tomato"]      = { sell = 2, packet = 5, seeds = 6 },
    ["base.green_bean"]  = { sell = 3, packet = 4, seeds = 10 },
    ["base.snow_pea"]    = { sell = 4, packet = 4, seeds = 10 },
    ["base.pepper"]      = { sell = 2, packet = 5, seeds = 6 },
    ["base.onion"]       = { sell = 2, packet = 3, seeds = 10 },
    ["base.green_onion"] = { sell = 3, packet = 3, seeds = 10 },
    ["base.cilantro"]    = { sell = 3, packet = 3, seeds = 10 },
    ["base.corn"]        = { sell = 1, packet = 4, seeds = 10 },
    ["base.squash"]      = { sell = 5, packet = 4, seeds = 6 },
  },
}
