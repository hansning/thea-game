-- data/calendar.lua: the seasons. A year is four seasons, each daysPerSeason
-- days long. The farm starts on Spring 1.
-- sunrise and sunset are hours (20.5 = 8:30 PM), roughly like Prince Edward
-- County: long summer evenings, short winter days.
-- grow = how fast crops grow this season (1 = normal, 0 = not at all).
-- frozen = the ground is frozen: no digging, raking or planting.

return {
  daysPerSeason = 10,
  -- A week is seven days, counted on from day 1 (a Monday), straight across
  -- the seasons. Saturday is market day in Bramblewick (data/farmers_market.lua).
  weekdays = { "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday" },
  seasons = {
    { id = "base.spring", key = "spring", name = "Spring", sunrise = 6.5, sunset = 20,   grow = 1 },
    { id = "base.summer", key = "summer", name = "Summer", sunrise = 5.5, sunset = 21,   grow = 1 },
    { id = "base.autumn", key = "autumn", name = "Autumn", sunrise = 7,   sunset = 18.5, grow = 0.8,
      tint = { "pumpkin", 0.06 } },
    { id = "base.winter", key = "winter", name = "Winter", sunrise = 7.5, sunset = 17,   grow = 0,
      frozen = true, tint = { "cream", 0.22 } },
  },
}
