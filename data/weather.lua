-- data/weather.lua: the kinds of weather a day can have.
-- dry = how fast wet ground dries (1 = normal: water about twice a day,
-- 2 = twice as fast, 0 = it doesn't dry at all).
-- rain = true waters every tile on the farm.
-- chance = how often it comes up, compared to the others.
-- tint = a colour washed over the world (from data/palette.lua), and how strong.

return {
  { id = "base.mild",   name = "Mild",   tempC = 22, dry = 1,   chance = 4 },
  { id = "base.hot",    name = "Hot",    tempC = 31, dry = 2,   chance = 2,
    tint = { "pumpkin", 0.07 },
    tip = "Hot today: the ground dries twice as fast." },
  { id = "base.cloudy", name = "Cloudy", tempC = 16, dry = 0.5, chance = 2,
    tint = { "fur_grey", 0.12 },
    tip = "Cloudy and cool: the ground stays wet longer." },
  { id = "base.rain",   name = "Rain",   tempC = 14, dry = 0,   chance = 2, rain = true,
    tint = { "lake_dark", 0.18 },
    tip = "Rain! Everything is watered today." },
}
