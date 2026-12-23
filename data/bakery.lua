-- data/bakery.lua: the bakery in the village (building 4, Ambrose's).
-- Thea can buy food that gives energy back, and sell a few vegetables for
-- the day's baking. Open while Ambrose is at work (data/villagers.lua).
--   breads = what's on the shelf: a meal ID (data/meals.lua) and its price
--   buys   = the crops Ambrose bakes with, in the order shown
--   perDay = how many bunches (or baskets, or squash) he takes in a day.
--            The farm stand is still the place to sell a big harvest.
--   pay    = what he pays, compared with the farm stand's price
--            (1.25 = a quarter more, since it saves him a walk)

return {
  breads = {
    { meal = "base.butter_tart", price = 4 },
    { meal = "base.rye_loaf",    price = 6 },
    { meal = "base.onion_pie",   price = 12 },
  },
  buys = { "base.carrot", "base.onion", "base.green_onion", "base.squash" },
  perDay = 3,
  pay = 1.25,
}
