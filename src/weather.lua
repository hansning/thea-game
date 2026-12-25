-- src/weather.lua: picks each day's weather and draws the rain.
-- The pick comes from the day number (not a random roll), so both
-- handhelds in a two-player game always agree on the weather.

local kinds = require("data.weather")
local palette = require("data.palette")
local day = require("src.day")

local weather = {}

local function byId(id)
  for _, w in ipairs(kinds) do if w.id == id then return w end end
end

-- The weather for day n, using the chances for that day's season.
-- Day 1 is always mild, so the start is easy.
function weather.forDay(n)
  if n <= 1 and day.shift == 0 then return byId("base.mild") end    -- (not after "Change season")
  local season = day.seasonOf(n).key
  local total = 0
  for _, w in ipairs(kinds) do total = total + w.chance[season] end
  -- a simple scrambled number from 0 to total-1 that changes day to day
  local roll = (n * 7919 + 13) % 97 % total
  for _, w in ipairs(kinds) do
    if roll < w.chance[season] then return w end
    roll = roll - w.chance[season]
  end
  return kinds[1]
end

weather.today = weather.forDay(1)

function weather.setDay(n)
  weather.today = weather.forDay(n)
end

-- Rain streaks over the view (x, y, w, h in game pixels). The pattern is
-- worked out from the time, so there's nothing to update or store.
function weather.draw(x, y, w, h)
  local today = weather.today
  local season = day.season()
  if season.tint then
    love.graphics.setColor(palette.get(season.tint[1], season.tint[2]))
    love.graphics.rectangle("fill", x, y, w, h)
  end
  if today.tint then
    love.graphics.setColor(palette.get(today.tint[1], today.tint[2]))
    love.graphics.rectangle("fill", x, y, w, h)
  end
  local t = love.timer.getTime()
  if today.rain then
    love.graphics.setColor(palette.get("lake_light", 0.55))
    for i = 1, 70 do
      local sx = (i * 53 + math.floor(t * 40)) % math.floor(w)
      local sy = (i * 97 + math.floor(t * 260)) % math.floor(h)
      love.graphics.rectangle("fill", math.floor(x + sx), math.floor(y + sy), 1, 5)
    end
  elseif today.snow then
    -- snowflakes drift down slowly and sway side to side
    love.graphics.setColor(palette.get("cream", 0.9))
    for i = 1, 60 do
      local sway = math.sin(t * 1.5 + i) * 6
      local sx = (i * 53 + math.floor(sway)) % math.floor(w)
      local sy = (i * 97 + math.floor(t * 30)) % math.floor(h)
      love.graphics.rectangle("fill", math.floor(x + sx), math.floor(y + sy), 2, 2)
    end
  end
end

return weather
