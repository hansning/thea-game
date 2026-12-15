-- src/day.lua: the clock and the calendar. Time moves from 6 AM to 10 PM,
-- then Thea sleeps and a new day starts. Also works out the season and
-- how dark it is outside.

local farming = require("data.farming")
local calendar = require("data.calendar")

local day = {
  number = 1,                    -- days since the farm began (1 = Spring 1, year 1)
  hour = farming.dayStartHour,   -- 6.5 means 6:30 AM
}

-- The season for any day number (the farm starts on Spring 1)
function day.seasonOf(n)
  local i = math.floor((n - 1) / calendar.daysPerSeason) % #calendar.seasons + 1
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

-- Which day of its season day n is (1 to daysPerSeason)
function day.dayOfSeason(n)
  return ((n or day.number) - 1) % calendar.daysPerSeason + 1
end

function day.year()
  return math.floor((day.number - 1) / (calendar.daysPerSeason * #calendar.seasons)) + 1
end

-- The day of the week for day n (1 = Monday ... 7 = Sunday; day 1 is a Monday)
function day.weekday(n)
  return ((n or day.number) - 1) % #calendar.weekdays + 1
end
function day.weekdayName(n) return calendar.weekdays[day.weekday(n)] end

-- "Sat, Spring 3"
function day.dateText()
  return day.weekdayName():sub(1, 3) .. ", " .. day.season().name .. " " .. day.dayOfSeason()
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
