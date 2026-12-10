-- src/hud.lua: everything drawn on top of the game at full 720x720 size,
-- so text stays sharp. Kept small and quiet so the farm is the star:
--   top left: carrots and a thin energy bar
--   top right: weather, time, date and a thin daylight bar
--   bottom: a short message, button hints, and the tool bar

local screen = require("src.screen")
local palette = require("data.palette")
local farming = require("data.farming")
local tools = require("data.tools")
local sprites = require("src.sprites")
local day = require("src.day")
local weather = require("src.weather")
local bag = require("src.bag")

local hud = {}
local font, smallFont

function hud.load()
  font = love.graphics.newFont(20)
  smallFont = love.graphics.newFont(15)
  hud.font, hud.smallFont = font, smallFont
end

-- A soft, see-through rounded box for text to sit on
local function pill(x, y, w, h, alpha)
  love.graphics.setColor(palette.get("ink", alpha or 0.55))
  love.graphics.rectangle("fill", x, y, w, h, h / 2)
end
hud.pill = pill

-- A thin bar that is `amount` full (0 to 1)
local function bar(x, y, w, h, amount, colour)
  love.graphics.setColor(palette.get("ink", 0.6))
  love.graphics.rectangle("fill", x, y, w, h, h / 2)
  local fill = math.floor(w * math.max(0, math.min(1, amount)))
  if fill > 0 then
    love.graphics.setColor(palette.get(colour))
    love.graphics.rectangle("fill", x, y, fill, h, h / 2)
  end
end

-- Small weather pictures made of circles and lines (no image needed)
function hud.weatherIcon(kind, x, y, r)
  local function cloud(cx, cy, col)
    love.graphics.setColor(palette.get(col))
    love.graphics.circle("fill", cx - r * 0.45, cy + r * 0.15, r * 0.45)
    love.graphics.circle("fill", cx + r * 0.1, cy - r * 0.15, r * 0.55)
    love.graphics.circle("fill", cx + r * 0.55, cy + r * 0.2, r * 0.4)
    love.graphics.rectangle("fill", cx - r * 0.45, cy + r * 0.1, r, r * 0.5)
  end
  if kind == "sun" or kind == "hot" then
    love.graphics.setColor(palette.get(kind == "hot" and "carrot" or "pumpkin"))
    love.graphics.circle("fill", x, y, r * 0.85)
    love.graphics.setColor(palette.get(kind == "hot" and "pumpkin" or "wheat_light"))
    love.graphics.circle("fill", x - 1, y - 1, r * 0.6)
  elseif kind == "moon" then
    love.graphics.setColor(palette.get("cream"))
    love.graphics.circle("fill", x, y, r * 0.75)
    love.graphics.setColor(palette.get("ink"))
    love.graphics.circle("fill", x + r * 0.4, y - r * 0.3, r * 0.6)
  elseif kind == "cloud" then
    cloud(x, y, "limestone")
  elseif kind == "rain" then
    cloud(x, y - r * 0.2, "driftwood")
    love.graphics.setColor(palette.get("lake_light"))
    for i = -1, 1 do love.graphics.rectangle("fill", x + i * r * 0.45, y + r * 0.6, 2, r * 0.4) end
  elseif kind == "wind" then
    -- three gusty lines with curled ends
    love.graphics.setColor(palette.get("limestone"))
    love.graphics.setLineWidth(2)
    for i = -1, 1 do
      local ly, len = y + i * r * 0.5, r * (1.2 - math.abs(i) * 0.3)
      love.graphics.line(x - r * 0.8, ly, x - r * 0.8 + len, ly)
      love.graphics.arc("line", "open", x - r * 0.8 + len, ly - r * 0.18, r * 0.18, math.pi / 2, -math.pi / 2)
    end
  elseif kind == "snow" or kind == "frost" then
    love.graphics.setColor(palette.get(kind == "snow" and "cream" or "lake_light"))
    love.graphics.setLineWidth(2)
    for i = 0, 2 do
      local a = i * math.pi / 3
      love.graphics.line(x - math.cos(a) * r * 0.8, y - math.sin(a) * r * 0.8,
                         x + math.cos(a) * r * 0.8, y + math.sin(a) * r * 0.8)
    end
  end
end

-- Top left: carrots, and Thea's energy as a thin bar
local function drawStatus(carrots, energy)
  -- Thea's energy, as a thin bar, and her money (what's in the bag lives in the menus)
  pill(8, 8, 132, 24, 0.45)
  local amount = energy / farming.energyMax
  local colour = amount > 0.5 and "sprout" or (amount > 0.2 and "wheat_light" or "apple")
  bar(20, 16, 108, 7, amount, colour)
  local market = require("src.market")
  local money = market.dollars(market.money)
  love.graphics.setFont(smallFont)
  pill(8, 36, smallFont:getWidth(money) + 20, 22, 0.45)
  love.graphics.setColor(palette.get("wheat_light"))
  love.graphics.print(money, 18, 38)
end

-- Top right: weather icon, time, date (and speed if not 1x), daylight bar
local function drawClock(speed)
  local w, x = 204, screen.W - 8 - 204
  pill(x, 8, w, 52, 0.45)
  local icon = weather.today.icon
  if day.isNight() and (icon == "sun" or icon == "hot") then icon = "moon" end
  hud.weatherIcon(icon, x + 24, 28, 13)
  love.graphics.setFont(font)
  love.graphics.setColor(palette.get("cream"))
  love.graphics.print(day.clockText(), x + 46, 10)
  love.graphics.setFont(smallFont)
  love.graphics.setColor(palette.get("sand_light"))
  local line = day.dateText() .. "  " .. weather.today.tempC .. "°C"
  if speed ~= 1 then line = line .. "  " .. speed .. "x" end
  love.graphics.print(line, x + 46, 33)
  local left = day.daylightLeft()
  bar(x + 14, 52, w - 28, 3, left, left > 0.2 and "wheat_light" or "pumpkin")
end

-- A button hint like (A) Plant
local function drawButtonHint(x, y, letter, text, colour)
  love.graphics.setColor(palette.get("ink"))
  love.graphics.circle("fill", x + 13, y + 13, 13)
  love.graphics.setColor(palette.get(colour))
  love.graphics.circle("fill", x + 13, y + 13, 11)
  love.graphics.setColor(palette.get("ink"))
  love.graphics.setFont(smallFont)
  love.graphics.printf(letter, x, y + 4, 26, "center")
  love.graphics.setFont(font)
  local w = font:getWidth(text) + 20
  pill(x + 30, y, w, 26)
  love.graphics.setColor(palette.get("cream"))
  love.graphics.print(text, x + 40, y + 1)
  return x + 30 + w + 10   -- where the next hint can start
end

-- Bottom left: what A (and B) will do right now
local function drawHints(target, y)
  local x = 10
  if target.label then x = drawButtonHint(x, y, "A", target.label, "wheat_light") end
  if target.kind == "raccoon" then
    drawButtonHint(x, y, "B", "Sweep", "lake_light")
  else
    if target.bHint then x = drawButtonHint(x, y, "B", target.bHint, "lake_light") end
    if not target.note then return end
    love.graphics.setFont(smallFont)
    local w = smallFont:getWidth(target.note) + 20
    pill(x, y + 2, w, 22)
    love.graphics.setColor(palette.get("sand_light"))
    love.graphics.print(target.note, x + 10, y + 4)
  end
end

-- Bottom right: the tools, the one in hand raised and outlined.
-- The can shows how much water is left; mulch shows how many you have.
local function drawToolbar(state, y)
  local size, gap = 34, 4
  local hand = state.hand or tools          -- what Thea has in hand right now
  local x0 = screen.W - 10 - #hand * (size + gap) + gap
  pill(x0 - 8, y - 4, #hand * (size + gap) + 12, size + 8, 0.35)
  for i, tool in ipairs(hand) do
    local selected = i == state.toolIndex
    local x = x0 + (i - 1) * (size + gap)
    local ty = selected and y - 6 or y
    if selected then
      love.graphics.setColor(palette.get("ink", 0.75))
      love.graphics.rectangle("fill", x, ty, size, size, 6)
      love.graphics.setColor(palette.get("wheat_light"))
      love.graphics.setLineWidth(2)
      love.graphics.rectangle("line", x, ty, size, size, 6)
    end
    love.graphics.setColor(1, 1, 1, selected and 1 or 0.6)
    sprites.drawToolIcon(tool.icon, x + 1, ty + 1, 0, 2, 2)
    if tool.action == "water" then
      bar(x + 4, ty + size - 5, size - 8, 3, state.water / state.canCapacity, "lake_light")
    elseif tool.item then
      love.graphics.setFont(smallFont)
      love.graphics.setColor(palette.get("cream"))
      love.graphics.print(tostring(bag.count(tool.item)), x + size - 10, ty + size - 16)
    end
  end
end

-- state: the table main.lua keeps (message, target, toolIndex, water...)
-- Top middle, while Thea's market stall is up: her four crates (what's in
-- each, how many, and a dot for how fresh: green just picked, yellow fresh,
-- orange tired), the barrow, today's takings, reputation, and how long the
-- first customer will wait
local function drawStall()
  local fm = require("src.farmers_market")
  local stall = fm.stall
  if not stall then return end
  local fresh = require("src.freshness")
  local crops = require("data.crops")
  local data = require("data.farmers_market")
  local size, gap = 56, 8
  local w = data.crates * (size + gap) + 190
  local x, y = screen.W / 2 - w / 2, 66
  pill(x, y, w, size + 16, 0.55)
  local DOT = { ["just picked"] = "sprout", fresh = "wheat_light", tired = "pumpkin", spoiled = "apple" }
  for i, c in ipairs(stall.crates) do
    local cx = x + 8 + (i - 1) * (size + gap)
    love.graphics.setColor(palette.get("bark", 0.85))
    love.graphics.rectangle("fill", cx, y + 8, size, size, 6)
    if c.crop and #c.units > 0 then
      love.graphics.setColor(1, 1, 1)
      love.graphics.draw(sprites.cropsImage, sprites.crops[crops[c.crop].row][4], cx + 4, y + 6, 0, 2, 2)
      love.graphics.setColor(palette.get(DOT[fresh.label(c.crop, c.units[1], day.number)] or "cream"))
      love.graphics.circle("fill", cx + size - 8, y + 16, 5)
      love.graphics.setFont(smallFont)
      love.graphics.setColor(palette.get("cream"))
      love.graphics.print(#c.units .. "/" .. data.crateHolds, cx + 4, y + size - 12)
    else
      love.graphics.setFont(smallFont)
      love.graphics.setColor(palette.get("driftwood"))
      love.graphics.printf("empty", cx, y + size / 2, size, "center")
    end
  end
  local tx = x + 8 + data.crates * (size + gap)
  love.graphics.setFont(smallFont)
  love.graphics.setColor(palette.get("cream"))
  love.graphics.print("Barrow " .. #fm.barrow .. "   Took $" .. stall.earned, tx, y + 8)
  love.graphics.print("Reputation " .. math.floor(fm.reputation + 0.5), tx, y + 28)
  local front = fm.front()
  if front then
    bar(tx, y + 54, 160, 5, front.patience / data.patience, front.patience > data.patience / 3 and "sprout" or "pumpkin")
  end
end

function hud.draw(state, carrots, energy)
  drawStatus(carrots, energy)
  if state.scene == "place" then drawStall() end
  drawClock(farming.speeds[state.speedIndex])

  local y = screen.H - 10 - 30           -- the bottom row
  drawToolbar(state, y)
  if not state.options or state.options.showHints then drawHints(state.target, y + 2) end

  if state.messageTimer > 0 then
    love.graphics.setFont(font)
    local w = math.min(screen.W - 20, font:getWidth(state.message) + 32)
    local alpha = math.min(1, state.messageTimer * 2)   -- fades out at the end
    pill(screen.W / 2 - w / 2, y - 44, w, 30, 0.6 * alpha)
    love.graphics.setColor(palette.get("cream", alpha))
    love.graphics.printf(state.message, screen.W / 2 - w / 2, y - 41, w, "center")
  end

  -- "Game saved." for a few seconds after waking up
  if state.saveNoteTimer and state.saveNoteTimer > 0 then
    love.graphics.setFont(smallFont)
    local w = smallFont:getWidth(state.saveNote) + 24
    local alpha = math.min(1, state.saveNoteTimer)
    pill(screen.W / 2 - w / 2, 14, w, 24, 0.55 * alpha)
    love.graphics.setColor(palette.get("sand_light", alpha))
    love.graphics.printf(state.saveNote, screen.W / 2 - w / 2, 18, w, "center")
  end

  local testing = require("data.testing")
  if state.showFps or (state.options and state.options.showFps) or (testing.on and testing.showInfo) then
    love.graphics.setFont(font)
    love.graphics.setColor(palette.get("wheat_light"))
    love.graphics.print(string.format("FPS %d  cpu %.0f+%.0f  wait %.0f ms", love.timer.getFPS(),
      state.perfUpdate or 0, state.perfDraw or 0, state.perfWait or 0), 160, 14)
    -- which speed test, the real window size and the world's sharpness
    local ww, wh = love.graphics.getDimensions()
    love.graphics.print(string.format("%s  %dx%d  res %d", require("data.perf").name or "", ww, wh, require("src.iso").res or 0), 160, 40)
    -- drawing batches so far this frame, and where Thea is (for bug reports)
    local player = require("src.player")
    love.graphics.print(string.format("batches %d  %s  tile %d,%d", love.graphics.getStats().drawcalls,
      state.scene == "overworld" and "map" or tostring(require("src.map").regionAt(player.feetTile())),
      player.feetTile()), 160, 92)
    -- on the area map: how many map chunks are loaded, and memory in use
    if state.scene == "overworld" then
      local chunks = require("src.chunks")
      love.graphics.print(string.format("chunks %d  %.1f MB", chunks.count, collectgarbage("count") / 1024), 160, 66)
    end
  end
end

return hud
