-- src/day.lua: the clock and the calendar. Time moves from 6 AM to 10 PM,
-- then Thea sleeps and a new day starts. Also works out the season and
-- how dark it is outside.

local farming = require("data.farming")
local calendar = require("data.calendar")

local day = {
  number = 1,                    -- days since the farm began (1 = the first day of spring, year 1)
  hour = farming.dayStartHour,   -- 6.5 means 6:30 AM
}

-- Day numbers only ever count up. A farm saved with an older calendar (10-day
-- seasons) keeps its day numbers, because crops, deterrents and friendships
-- remember them; shift is how many days its date is ahead of its day number.
-- 0 on a new farm. Always ask these functions for a date, and never work
-- one out from the day number elsewhere.
day.shift = 0

-- Day n counted from the first day of the farm (1), by today's calendar
function day.farmDay(n) return (n or day.number) + day.shift end
-- Day n counted from the first day of year 1 (the farm starts partway in)
function day.calendarDay(n) return day.farmDay(n) + calendar.startOffset end

-- The season for any day number (a new farm starts on the first day of spring)
function day.seasonOf(n)
  local i = math.floor((day.calendarDay(n) - 1) / calendar.daysPerSeason) % #calendar.seasons + 1
  return calendar.seasons[i]
end

function day.season()
  -- (a test scene can show one season whatever the date: day.forceSeason =
  -- "autumn", set by main.lua while Thea is there)
  if day.forceSeason then
    for _, s in ipairs(calendar.seasons) do if s.key == day.forceSeason then return s end end
  end
  return day.seasonOf(day.number)
end

-- Testing ("Change season" in the pause menu): the same day of the next season.
-- Only the date moves on. The day number stays, so crops, animals and
-- friendships don't think months have gone by.
function day.skipSeason() day.shift = day.shift + calendar.daysPerSeason end

-- Which day of its season day n is (1 to daysPerSeason)
function day.dayOfSeason(n)
  return (day.calendarDay(n) - 1) % calendar.daysPerSeason + 1
end

-- Which day of the year day n is (1 = the first day of winter)
function day.dayOfYear(n)
  return (day.calendarDay(n) - 1) % calendar.daysPerYear + 1
end

function day.year(n)
  return math.floor((day.calendarDay(n) - 1) / calendar.daysPerYear) + 1
end

-- Has the farm got to this year yet? For jobs that aren't a beginner's (year = 2 in
-- data/recipes.lua and data/repairs.lua; nil = any time). Testing mode doesn't wait.
function day.reached(year)
  return not year or require("data.testing").on or day.year(day.number) >= year
end

function day.monthName(n)
  return calendar.months[math.floor((day.dayOfYear(n) - 1) / calendar.daysPerMonth) + 1]
end
-- Which set of pictures the trees, shrubs and meadows wear (data/painted.lua
-- "looks"): the season, but "early" in the first month of spring, when the leaves
-- have only just begun
function day.look()
  local key = day.season().key
  if key == "spring" and day.dayOfSeason() <= calendar.daysPerMonth then return "early" end
  return key
end

-- Which day of its month day n is (1 to daysPerMonth)
function day.dayOfMonth(n)
  return (day.calendarDay(n) - 1) % calendar.daysPerMonth + 1
end

-- The day of the week for day n (1 = Onesday ... 5 = Fivesday)
function day.weekday(n)
  return (day.calendarDay(n) - 1) % #calendar.weekdays + 1
end
function day.weekdayName(n) return calendar.weekdays[day.weekday(n)] end
function day.isWeekend(n) return day.weekday(n) == calendar.weekend end

-- "Fivesday, Mudpril 5", or "Fivesday, Mudpril 5, Spring" with the season
-- (the clock in the corner has no room for it: it goes on the line below)
function day.dateText(withSeason)
  local text = day.weekdayName() .. ", " .. day.monthName() .. " " .. day.dayOfMonth()
  if withSeason then text = text .. ", " .. day.season().name end
  return text
end

-- Saved with the farm: how long a season was, and the shift
function day.saveData()
  return { daysPerSeason = calendar.daysPerSeason, shift = day.shift }
end

-- number = the saved day number; saved = saveData's table, or nil for farms from
-- before the eight months (10-day seasons). If seasons were another length,
-- the farm carries on in the same year and season, as far through it as before.
function day.loadData(number, saved)
  day.number = number
  local was = saved or { daysPerSeason = 10, shift = 0 }
  day.shift = was.shift
  if was.daysPerSeason ~= calendar.daysPerSeason then
    local n = number + was.shift - 1                         -- days since the start, from 0
    local seasons = math.floor(n / was.daysPerSeason)        -- whole seasons gone by
    local into = (n % was.daysPerSeason) / was.daysPerSeason -- 0 to 1 through this one
    -- (both calendars start a farm on the first day of spring)
    local now = seasons * calendar.daysPerSeason + math.floor(into * calendar.daysPerSeason) + 1
    day.shift = now - number
  end
end

function day.sunset() return day.season().sunset end
function day.isNight()
  return day.hour >= day.season().sunset or day.hour < day.season().sunrise
end

-- Returns true once, at the moment it gets to bedtime
function day.update(dt)
  day.hour = day.hour + dt / farming.secondsPerHour
  return day.hour >= farming.bedtimeHour
end

function day.nextMorning()
  day.number = day.number + 1
  day.hour = farming.dayStartHour
end

-- How much daylight is left, from 1 (sunrise) to 0 (sunset)
function day.daylightLeft()
  local s = day.season()
  local total = s.sunset - s.sunrise
  return math.max(0, math.min(1, (s.sunset - day.hour) / total))
end

-- How dark the world looks: 0 = bright day, about 0.55 = night
function day.darkness()
  local h, s = day.hour, day.season()
  if h < s.sunrise then return math.min(0.55, 0.15 + 0.3 * (s.sunrise - h)) end   -- before dawn
  if h < s.sunrise + 0.5 then return 0.15 * (s.sunrise + 0.5 - h) / 0.5 end      -- dawn brightening
  if h < s.sunset - 2 then return 0 end
  if h < s.sunset then return 0.25 * (h - (s.sunset - 2)) / 2 end                -- golden hour
  return math.min(0.55, 0.25 + 0.3 * (h - s.sunset) / 1.5)
end

-- "9:30 AM"
function day.clockText()
  local h = math.floor(day.hour)
  local m = math.floor((day.hour - h) * 60 / 10) * 10   -- to the nearest 10 minutes
  local suffix = h < 12 and "AM" or "PM"
  local h12 = h % 12
  if h12 == 0 then h12 = 12 end
  return string.format("%d:%02d %s", h12, m, suffix)
end

return day
