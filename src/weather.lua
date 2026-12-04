-- src/weather.lua: picks each day's weather and draws the rain.
-- The pick comes from the day number (not a random roll), so both
-- handhelds in a two-player game always agree on the weather.

local kinds = require("data.weather")
local palette = require("data.palette")

local weather = {}

local function byId(id)
  for _, w in ipairs(kinds) do if w.id == id then return w end end
end

-- The weather for day n. Day 1 is always mild, so the start is easy.
function weather.forDay(n)
  if n <= 1 then return byId("base.mild") end
  local total = 0
  for _, w in ipairs(kinds) do total = total + w.chance end
  -- a simple scrambled number from 0 to total-1 that changes day to day
  local roll = (n * 7919 + 13) % 97 % total
  for _, w in ipairs(kinds) do
    if roll < w.chance then return w end
    roll = roll - w.chance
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
  if today.tint then
    love.graphics.setColor(palette.get(today.tint[1], today.tint[2]))
    love.graphics.rectangle("fill", x, y, w, h)
  end
  if not today.rain then return end
  local t = love.timer.getTime()
  love.graphics.setColor(palette.get("lake_light", 0.55))
  for i = 1, 70 do
    local sx = (i * 53 + math.floor(t * 40)) % math.floor(w)
    local sy = (i * 97 + math.floor(t * 260)) % math.floor(h)
    love.graphics.rectangle("fill", math.floor(x + sx), math.floor(y + sy), 1, 5)
  end
end

return weather
