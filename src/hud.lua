-- src/hud.lua: everything drawn on top of the game at full 720x720 size,
-- so text stays sharp: carrots and energy (top left), the clock (top right),
-- and along the bottom the message line, button hints and the tool bar.

local palette = require("data.palette")
local farming = require("data.farming")
local tools = require("data.tools")
local sprites = require("src.sprites")
local day = require("src.day")
local weather = require("src.weather")

local hud = {}
local hudFont, smallFont

function hud.load()
  hudFont = love.graphics.newFont(24)
  smallFont = love.graphics.newFont(18)
end

-- A dark rounded box that text and icons sit on
local function panel(x, y, w, h)
  love.graphics.setColor(palette.get("ink", 0.75))
  love.graphics.rectangle("fill", x, y, w, h, 8)
end

-- A bar that is `amount` full (0 to 1)
local function bar(x, y, w, h, amount, colour)
  love.graphics.setColor(palette.get("ink"))
  love.graphics.rectangle("fill", x, y, w, h, 3)
  love.graphics.setColor(palette.get("bark"))
  love.graphics.rectangle("fill", x + 2, y + 2, w - 4, h - 4, 2)
  local fill = math.floor((w - 4) * math.max(0, math.min(1, amount)))
  if fill > 0 then
    love.graphics.setColor(palette.get(colour))
    love.graphics.rectangle("fill", x + 2, y + 2, fill, h - 4, 2)
  end
end

-- Top left: how many carrots, and Thea's energy
local function drawStatus(carrots, energy)
  panel(8, 8, 210, 74)
  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(sprites.carrotImage, sprites.carrot[3], 10, 4, 0, 1.5, 1.5)
  love.graphics.setFont(hudFont)
  love.graphics.setColor(palette.get("cream"))
  love.graphics.print(tostring(carrots), 48, 12)
  -- energy: green when fresh, yellow when tired, red when almost out
  local amount = energy / farming.energyMax
  local colour = amount > 0.5 and "sprout" or (amount > 0.2 and "wheat_light" or "apple")
  love.graphics.setFont(smallFont)
  love.graphics.setColor(palette.get("cream"))
  love.graphics.print("Energy", 16, 50)
  bar(90, 52, 118, 18, amount, colour)
end

-- Top right: a sun (or moon), the day and time, and how much daylight is left
local function drawClock()
  local w = 252
  local x = 720 - 8 - w
  panel(x, 8, w, 104)
  local night = day.hour >= farming.sunsetHour
  if night then
    love.graphics.setColor(palette.get("cream"))
    love.graphics.circle("fill", x + 26, 30, 11)
    love.graphics.setColor(palette.get("ink", 0.75))
    love.graphics.circle("fill", x + 31, 26, 9)      -- the bite out of the moon
  else
    love.graphics.setColor(palette.get("pumpkin"))
    love.graphics.circle("fill", x + 26, 30, 12)
    love.graphics.setColor(palette.get("wheat_light"))
    love.graphics.circle("fill", x + 25, 29, 9)
  end
  love.graphics.setFont(hudFont)
  love.graphics.setColor(palette.get("cream"))
  love.graphics.print("Day " .. day.number .. "  " .. day.clockText(), x + 48, 14)
  -- daylight left: the bar shrinks through the day and turns orange near sunset
  local left = day.daylightLeft()
  bar(x + 12, 52, w - 24, 18, left, left > 0.2 and "wheat_light" or "pumpkin")
  -- today's weather and temperature
  local today = weather.today
  love.graphics.setFont(smallFont)
  love.graphics.setColor(palette.get(today.id == "base.hot" and "pumpkin" or "cream"))
  love.graphics.print(today.name .. ", " .. today.tempC .. "°C", x + 14, 80)
end

-- A button hint like (A) Plant
local function drawButtonHint(x, y, letter, text, colour)
  love.graphics.setColor(palette.get("ink"))
  love.graphics.circle("fill", x + 16, y + 16, 17)
  love.graphics.setColor(palette.get(colour))
  love.graphics.circle("fill", x + 16, y + 16, 14)
  love.graphics.setColor(palette.get("ink"))
  love.graphics.setFont(smallFont)
  love.graphics.printf(letter, x, y + 6, 32, "center")
  love.graphics.setFont(hudFont)
  local w = hudFont:getWidth(text) + 16
  panel(x + 36, y + 1, w, 30)
  love.graphics.setColor(palette.get("cream"))
  love.graphics.print(text, x + 44, y + 3)
  return x + 36 + w + 12   -- where the next hint can start
end

-- Bottom left: what A (and B) will do right now
local function drawHints(target, y)
  local x = 10
  if target.label then x = drawButtonHint(x, y, "A", target.label, "wheat_light") end
  if target.kind == "raccoon" then
    drawButtonHint(x, y, "B", "Sweep", "lake_light")
  elseif target.note then
    love.graphics.setFont(smallFont)
    local w = smallFont:getWidth(target.note) + 16
    panel(x, y + 3, w, 28)
    love.graphics.setColor(palette.get("cream"))
    love.graphics.print(target.note, x + 8, y + 7)
  end
end

-- Bottom right: every tool, the one in hand outlined, with L and R either side.
-- The can shows how much water is left.
local function drawToolbar(toolIndex, water, y)
  local size, gap = 44, 6
  local x0 = 720 - 34 - #tools * (size + gap) + gap
  -- L and R shoulder-button labels
  love.graphics.setFont(smallFont)
  for _, side in ipairs({ { "L", x0 - 30 }, { "R", 720 - 30 } }) do
    panel(side[2], y + 10, 24, 24)
    love.graphics.setColor(palette.get("cream"))
    love.graphics.printf(side[1], side[2], y + 12, 24, "center")
  end
  for i, tool in ipairs(tools) do
    local x = x0 + (i - 1) * (size + gap)
    local selected = i == toolIndex
    panel(x, y, size, size)
    if selected then
      love.graphics.setColor(palette.get("wheat_light"))
      love.graphics.setLineWidth(3)
      love.graphics.rectangle("line", x - 1, y - 1, size + 2, size + 2, 8)
    end
    love.graphics.setColor(1, 1, 1, selected and 1 or 0.55)
    love.graphics.draw(sprites.toolsImage, sprites.tools[tool.icon], x + 6, y + 6, 0, 2, 2)
    if tool.id == "base.watering_can" then
      local w = math.floor((size - 8) * water / farming.canCapacity)
      love.graphics.setColor(palette.get("ink"))
      love.graphics.rectangle("fill", x + 4, y + size - 7, size - 8, 4)
      love.graphics.setColor(palette.get("lake_light"))
      love.graphics.rectangle("fill", x + 4, y + size - 7, w, 4)
    end
  end
  return x0 - 30   -- the left edge of the tool bar
end

-- state: the table main.lua keeps (message, target, toolIndex, water...)
function hud.draw(state, carrots, energy)
  drawStatus(carrots, energy)
  drawClock()

  local y = 720 - 10 - 44             -- the bottom row
  drawToolbar(state.toolIndex, state.water, y)
  drawHints(state.target, y + 6)

  if state.messageTimer > 0 then
    love.graphics.setFont(hudFont)
    love.graphics.setColor(palette.get("ink", 0.7))
    love.graphics.rectangle("fill", 0, y - 50, 720, 40)
    love.graphics.setColor(palette.get("cream"))
    love.graphics.printf(state.message, 0, y - 44, 720, "center")
  end

  if state.showFps then
    love.graphics.setFont(hudFont)
    love.graphics.setColor(palette.get("wheat_light"))
    love.graphics.print("FPS " .. love.timer.getFPS(), 300, 14)
  end
end

return hud
