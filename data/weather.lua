-- data/weather.lua: the kinds of weather a day can have.
-- dry = how fast wet ground dries (1 = normal: water about twice a day,
--   2 = twice as fast, 0 = it doesn't dry at all).
-- grow = how fast crops grow (1 = normal). Frost slows them down.
-- wind = true makes the trees sway and drop branches (see src/pickups.lua).
-- rain = true waters every tile on the farm. snow = true draws snowflakes.
-- chance = how often it comes up in each season, compared to the others
--   (0 = never in that season).
-- tint = a colour washed over the world (from data/palette.lua), and how strong.

return {
  { id = "base.mild",   name = "Mild",   tempC = 21, dry = 1,   icon = "sun",
    chance = { spring = 4, summer = 3, autumn = 3, winter = 0 } },
  { id = "base.hot",    name = "Hot",    tempC = 31, dry = 2,   icon = "hot",
    chance = { spring = 1, summer = 4, autumn = 0, winter = 0 },
    tint = { "pumpkin", 0.07 },
    tip = "Hot today. The ground will dry out twice as fast... I'd better keep the can handy." },
  { id = "base.cloudy", name = "Cloudy", tempC = 15, dry = 0.5, icon = "cloud",
    chance = { spring = 2, summer = 1, autumn = 3, winter = 2 },
    tint = { "fur_grey", 0.12 },
    tip = "Cloudy and cool. The ground should stay wet longer." },
  { id = "base.rain",   name = "Rain",   tempC = 13, dry = 0,   icon = "rain", rain = true,
    chance = { spring = 3, summer = 2, autumn = 3, winter = 0 },
    tint = { "lake_dark", 0.18 },
    tip = "Rain! No watering for me today." },
  { id = "base.windy",  name = "Windy",  tempC = 14, dry = 1.5, icon = "wind", wind = true,
    chance = { spring = 2, summer = 1, autumn = 3, winter = 1 },
    tip = "Windy! There'll be branches down under the trees." },
  { id = "base.frost",  name = "Frost",  tempC = 1,  dry = 0.5, icon = "frost", grow = 0.5,
    chance = { spring = 0, summer = 0, autumn = 1, winter = 3 },
    tint = { "lake_light", 0.12 },
    tip = "A frosty morning. Crops will be slow in this cold." },
  { id = "base.snow",   name = "Snow",   tempC = -6, dry = 0,   icon = "snow", snow = true,
    chance = { spring = 0, summer = 0, autumn = 0, winter = 4 },
    tint = { "cream", 0.15 },
    tip = "Snow! The farm's resting under a white blanket." },
}
