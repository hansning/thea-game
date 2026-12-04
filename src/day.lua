-- src/day.lua: the clock. Time moves from 6 AM to 10 PM, then Thea sleeps
-- and a new day starts. Also works out how dark it is outside.

local farming = require("data.farming")

local day = {
  number = 1,
  hour = farming.dayStartHour,   -- 6.5 means 6:30 AM
}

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
  local total = farming.sunsetHour - farming.dayStartHour
  return math.max(0, math.min(1, (farming.sunsetHour - day.hour) / total))
end

-- How dark the world looks: 0 = bright day, about 0.55 = night
function day.darkness()
  local h = day.hour
  if h < 7 then return 0.25 * (7 - h) end                 -- dawn brightening
  if h < 18 then return 0 end
  if h < farming.sunsetHour then return 0.25 * (h - 18) / 2 end   -- golden hour
  return math.min(0.55, 0.25 + 0.3 * (h - farming.sunsetHour) / 1.5)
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
