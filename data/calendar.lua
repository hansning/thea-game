-- data/calendar.lua: Thea's own calendar (Hans, 2026-12-22): a week is five
-- days, and a year is eight months, two to a season, starting in winter. A new
-- farm starts on the first day of spring, the third month.
-- To change how long a month is, change daysPerMonth and nothing else. Keep it
-- a multiple of five, so every month starts on a Onesday. Saves remember the
-- length they were made with, and carry on at the same point of the same
-- season (src/day.lua).
--
-- In "seasons" below:
-- sunrise and sunset are hours (20.5 = 8:30 PM), roughly like Prince Edward
-- County: long summer evenings, short winter days.
-- grow = how fast crops grow this season (1 = normal, 0 = not at all).
-- frozen = the ground is frozen: no digging, raking or planting.

local calendar = {
  daysPerMonth = 15,
  -- In order from the start of the year (names: Hans, 2026-12-22). The two months
  -- of a season share an ending. They only ever show as text, so they're safe to change.
  months = { "Frostuary", "Snowuary", "Mudpril", "Seedpril",
             "Bloomgust", "Berrygust", "Goldember", "Harvember" },
  startMonth = 3,   -- the month a new farm begins in (its first day)
  -- Weeks run straight on from day 1 (a Onesday), across months and seasons.
  weekdays = { "Onesday", "Twosday", "Threesday", "Foursday", "Fivesday" },
  weekend = 5,      -- Fivesday: market day (data/farmers_market.lua), and town is busiest (data/town_crowd.lua)

  -- Times of year in the data files (when berries ripen, when fireflies are
  -- out) count a season as ten parts: { "autumn", 1 } is its start and
  -- { "autumn", 10 } its end. So they still fit when daysPerMonth changes.
  parts = 10,

  seasons = {     -- in order from the start of the year
    { id = "base.winter", key = "winter", name = "Winter", sunrise = 7.5, sunset = 17,   grow = 0,
      frozen = true, tint = { "cream", 0.22 } },
    { id = "base.spring", key = "spring", name = "Spring", sunrise = 6.5, sunset = 20,   grow = 1 },
    { id = "base.summer", key = "summer", name = "Summer", sunrise = 5.5, sunset = 21,   grow = 1 },
    { id = "base.autumn", key = "autumn", name = "Autumn", sunrise = 7,   sunset = 18.5, grow = 0.8,
      tint = { "pumpkin", 0.06 } },
  },
}

-- Worked out from the settings above
calendar.daysPerSeason = calendar.daysPerMonth * #calendar.months / #calendar.seasons
calendar.daysPerYear = calendar.daysPerMonth * #calendar.months

-- How far into the year a new farm begins, in days
calendar.startOffset = (calendar.startMonth - 1) * calendar.daysPerMonth

-- The first and the last day of a season's part (1 to 10): with 30-day
-- seasons, part 2 is days 4 to 6
function calendar.partStart(part) return math.floor((part - 1) * calendar.daysPerSeason / calendar.parts) + 1 end
function calendar.partEnd(part) return math.floor(part * calendar.daysPerSeason / calendar.parts) end

return calendar
