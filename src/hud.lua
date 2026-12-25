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

local frame = require("src.frame")
local ui = require("data.ui")

local hud = {}
local font, smallFont

-- The game's fonts, made once. Their sizes live in data/ui.lua so every
-- menu stays readable on the handheld and on a phone:
--   hud.smallFont  hints, second lines        hud.font       rows, names, messages
--   hud.headFont   page and panel titles      hud.titleFont  the game's name
-- Make a font from one of data/ui.lua's typefaces ("body" or "heading"),
-- or LÖVE's built-in font if the file isn't there
local function makeFont(kind, size)
  local file = ui.fonts and ui.fonts[kind]
  if file and love.filesystem.getInfo(file) then
    return love.graphics.newFont(file, size)
  end
  return love.graphics.newFont(size)
end
hud.makeFont = makeFont

function hud.load()
  font = makeFont("body", ui.text.body)
  smallFont = makeFont("body", ui.text.small)
  hud.font, hud.smallFont = font, smallFont
  hud.headFont = makeFont("heading", ui.text.heading)
  hud.titleFont = makeFont("heading", ui.text.title)
  -- the phone's on-screen buttons are drawn in real window pixels, sized to
  -- fit a 60-pixel button (data/touch.lua), so they keep their own size
  hud.touchFont = makeFont("body", ui.text.touch)
end

-- How many seconds a message stays up: longer lines stay longer
function hud.messageSeconds(text)
  local m = ui.message
  return math.max(m.min, m.extra + #(text or "") / m.charsPerSecond)
end

-- Wrap text to a width: returns the lines and their total height
function hud.wrap(f, text, width)
  local _, lines = f:getWrap(text or "", width)
  return lines, #lines * f:getHeight()
end

-- A little parchment label for text to sit on (src/frame.lua)
local chip = frame.chip

-- Little arrows at the right edge of a list that scrolls: up at the top when
-- there's more above, down at the bottom when there's more below
function hud.scrollArrows(x, top, bottom, moreAbove, moreBelow, colour)
  love.graphics.setColor(palette.get(colour or "bark"))
  if moreAbove then love.graphics.polygon("fill", x - 12, top + 14, x + 12, top + 14, x, top) end
  if moreBelow then love.graphics.polygon("fill", x - 12, bottom - 14, x + 12, bottom - 14, x, bottom) end
end

-- How far to scroll a list so the chosen part (from `a` to `b`, measured
-- from the list's top) shows in a window `view` tall. `total` = the
-- list's whole height. Keeps the chosen part near the middle.
function hud.scrollTo(a, b, total, view)
  if total <= view then return 0 end
  local offset = (a + b) / 2 - view / 2
  return math.max(0, math.min(offset, total - view))
end

-- A thin bar that is `amount` full (0 to 1)
local function bar(x, y, w, h, amount, colour, alpha)
  love.graphics.setColor(palette.get("ink", 0.6 * (alpha or 1)))
  love.graphics.rectangle("fill", x, y, w, h, h / 2)
  local fill = math.floor(w * math.max(0, math.min(1, amount)))
  if fill > 0 then
    love.graphics.setColor(palette.get(colour, alpha))
    love.graphics.rectangle("fill", x, y, fill, h, h / 2)
  end
end

-- Small weather pictures made of circles and lines (no image needed)
function hud.weatherIcon(kind, x, y, r)
  local sheet = require("src.sprites").painted["base.weather_icons"]       -- Gemini's paintings
  local pose = sheet and sheet.def.poses[kind]
  if pose then
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(sheet.image, sheet.quads[pose.row][pose.frames[1]], x, y, 0, r * 3.3 / 64, nil, 32, 32)
    return
  end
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

-- Top left: Thea's energy as a bar, and her money under it
-- The tool bar, the clock and the money hide until Thea switches tools or
-- changes the time speed (Hans, 2026-12-15: cleaner). They show for
-- PEEK_SHOW seconds, then fade out over PEEK_FADE seconds. The energy bar
-- always stays.
local PEEK_SHOW, PEEK_FADE = 2.5, 0.4
local CLOCK_EVENING_HOURS = 2   -- the clock shows itself this long before bedtime
local toolbarKey, peekedAt = nil, -100

-- Show the tool bar, clock and money for a moment (main.lua calls this for R2)
function hud.peek() peekedAt = love.timer.getTime() end

-- How visible the hiding parts are now (0 hidden .. 1 shown). A change of
-- the tool in hand (L / R, or picked for her) counts as a peek.
local function peekAlpha(state)
  local hand = state.hand or tools
  local held = hand[state.toolIndex]
  local key = tostring(state.toolIndex) .. ":" .. tostring(held and held.id) .. ":" .. #hand
  if key ~= toolbarKey then toolbarKey = key; hud.peek() end
  local left = PEEK_SHOW + PEEK_FADE - (love.timer.getTime() - peekedAt)
  return math.max(0, math.min(1, left / PEEK_FADE))
end

local function drawStatus(carrots, energy, fade)
  -- (what's in the bag lives in the menus)
  -- (the bar grows with Thea's Endurance)
  local most = require("src.stats").energyMax()
  local length = 152 * most / farming.energyMax
  chip(8, 8, length + 28, 30)
  local amount = energy / most
  local colour = amount > 0.5 and "sprout" or (amount > 0.2 and "wheat_light" or "apple")
  bar(22, 18, length, 10, amount, colour)
  if fade <= 0 then return end   -- the money hides until a peek
  local market = require("src.market")
  local money = market.dollars(market.money)
  love.graphics.setFont(smallFont)
  local h = smallFont:getHeight() + 6
  chip(8, 44, smallFont:getWidth(money) + 28, h, fade)
  love.graphics.setColor(palette.get("bark", fade))
  love.graphics.print(money, 22, 47)
end

-- Top right, small: weather icon, time and date. Hidden until a peek.
-- Each morning it opens for FORECAST_SHOW seconds with today's weather on
-- a second line ("Spring: rain, 13°C"), then closes back to one line (Hans,
-- 2026-12-15). The time speed isn't shown here: its message says it.
-- Returns how far down it reaches, so other things can sit below it.
local FORECAST_SHOW, FORECAST_CLOSE = 5, 0.4
local forecastDay, forecastLeft = nil, 0

local function drawClock(fade)
  -- a new day (or a loaded game): open the forecast. It only counts down
  -- while the HUD is on screen, so a cutscene or menu doesn't use it up.
  if day.number ~= forecastDay then forecastDay, forecastLeft = day.number, FORECAST_SHOW + FORECAST_CLOSE end
  if forecastLeft > 0 then
    forecastLeft = forecastLeft - love.timer.getDelta()
    if forecastLeft <= 0 then hud.peek() end   -- closed: the one-line clock lingers, then hides
  end
  local open = math.max(0, math.min(1, forecastLeft / FORECAST_CLOSE))   -- 1 open .. 0 closed
  if open > 0 then fade = 1 end
  if fade <= 0 then return 8 end

  local text = day.clockText() .. "  " .. day.dateText()
  local forecast = day.season().name .. ": " .. weather.today.name:lower() .. ", " .. weather.today.tempC .. "°C"
  love.graphics.setFont(smallFont)
  local lineH = smallFont:getHeight()
  local h = lineH + 8 + math.floor(lineH * open)   -- the second line folds away
  local textW = smallFont:getWidth(text)
  if open > 0 then textW = math.max(textW, smallFont:getWidth(forecast)) end
  local iconW = lineH + 8
  local w = iconW + textW + 16
  local x = screen.W - 8 - w
  chip(x, 8, w, h, fade)
  local icon = weather.today.icon
  if day.isNight() and (icon == "sun" or icon == "hot") then icon = "moon" end
  -- (the icon's colours can't fade, so it leaves as the fade starts)
  if fade >= 1 then
    -- a round window of sky behind it, so pale clouds show on the parchment
    local ix, iy = x + iconW / 2 + 3, 8 + h / 2
    -- (the painted ones have their own outline and need none)
    if not sprites.hasPainted("base.weather_icons") then
      love.graphics.setColor(palette.get(day.isNight() and "ink" or "lake_dark"))
      love.graphics.circle("fill", ix, iy, 14)
    end
    hud.weatherIcon(icon, ix, iy, 10)
  end
  love.graphics.setColor(palette.get("ink", fade))
  love.graphics.print(text, x + iconW + 4, 12)
  if open > 0 then
    love.graphics.setColor(palette.get("bark", open))
    love.graphics.print(forecast, x + iconW + 4, 12 + lineH)
  end
  return 8 + h
end

-- A button hint like (A) Plant. The label is as tall as the words.
local HINT_H = 42
local function drawButtonHint(x, y, letter, text, colour)
  local r = HINT_H / 2
  love.graphics.setColor(palette.get("ink"))
  love.graphics.circle("fill", x + r, y + r, r)
  love.graphics.setColor(palette.get(colour))
  love.graphics.circle("fill", x + r, y + r, r - 3)
  love.graphics.setColor(palette.get("ink"))
  love.graphics.setFont(smallFont)
  love.graphics.printf(letter, x, y + r - smallFont:getHeight() / 2, HINT_H, "center")
  love.graphics.setFont(font)
  local w = font:getWidth(text) + 24
  chip(x + HINT_H + 4, y, w, HINT_H)
  love.graphics.setColor(palette.get("ink"))
  love.graphics.print(text, x + HINT_H + 16, y + (HINT_H - font:getHeight()) / 2)
  return x + HINT_H + 4 + w + 10   -- where the next hint can start
end

-- Bottom left: what A (and B) will do right now. `right` is where the tool
-- bar starts; a note that won't fit beside the hints goes on the row above.
-- Returns the top of what it drew.
local function drawHints(target, y, right, talking)
  local x = 10
  if target.label then x = drawButtonHint(x, y, "A", target.label, "wheat_light") end
  if target.kind == "raccoon" then
    drawButtonHint(x, y, "B", "Sweep", "lake_light")
    return y
  end
  if target.bHint then x = drawButtonHint(x, y, "B", target.bHint, "lake_light") end
  -- (Thea's thought hides while a message bubble is up: one bit of talk at a time)
  local note = require("src.player").tooTired and "Too tired to run" or target.note
  if target.rivalLevel then
    if require("src.encounter").active then return y end
    note = "Lv "..target.rivalLevel.."  "..(note or "Raccoon")
    if target.bHint and target.effort>0 then note = note.."  ·  Costs "..target.effort.." extra stamina" end
  end
  if not note or talking then return y end
  love.graphics.setFont(smallFont)
  local w = smallFont:getWidth(note) + 24
  local h = smallFont:getHeight() + 8
  local top = y + (HINT_H - h) / 2
  local lines = { note }
  if x + w > right then
    -- Not enough room beside the hints: go on the row above, and wrap a long
    -- thought onto more lines (Thea's notes are little sentences)
    local maxW = screen.W - 20 - 24
    lines = hud.wrap(smallFont, note, maxW)
    w = 0
    for _, line in ipairs(lines) do w = math.max(w, smallFont:getWidth(line)) end
    w = w + 24
    h = #lines * smallFont:getHeight() + 8
    x, top = 10, y - h - 8
  end
  chip(x, top, w, h)
  love.graphics.setColor(palette.get("bark"))
  for i, line in ipairs(lines) do
    love.graphics.print(line, x + 12, top + 4 + (i - 1) * smallFont:getHeight())
  end
  return math.min(y, top)
end

-- Bottom right: the tools, the one in hand raised and outlined.
-- The can shows how much water is left; mulch shows how many you have.
-- Returns where the bar starts on the left.
local TOOL = 50
local function drawToolbar(state, y, fade)
  if fade <= 0 then return screen.W - 10 end   -- hidden: the hints can use the whole row
  local size, gap = TOOL, 5
  local hand = state.hand or tools          -- what Thea has in hand right now
  if #hand == 0 then return screen.W - 10 end   -- away from the farm: no tools, no bar
  -- at most 8 at once, sliding along with the one in hand, so the bar never
  -- covers the A hint (testing mode carries every tool)
  local shown = math.min(#hand, 8)
  local first = math.max(1, math.min(state.toolIndex - 4, #hand - shown + 1))
  local x0 = screen.W - 10 - shown * (size + gap) + gap
  -- the parchment slots first (one drawing call), then what's on them
  frame.slots(x0, y, shown, size, size + gap, state.toolIndex - first + 1, 8, fade)
  for i = first, first + shown - 1 do
    local tool = hand[i]
    local selected = i == state.toolIndex
    local x = x0 + (i - first) * (size + gap)
    local ty = selected and y - 8 or y
    if selected then
      love.graphics.setColor(palette.get("barn_red", fade))
      love.graphics.setLineWidth(3)
      love.graphics.rectangle("line", x + 1, ty + 1, size - 2, size - 2, 10)
      love.graphics.setLineWidth(1)
    end
    love.graphics.setColor(1, 1, 1, (selected and 1 or 0.8) * fade)
    sprites.drawToolIcon(tool.icon, x + 1, ty + 1, 0, 3, 3)
    if tool.action == "water" then
      bar(x + 5, ty + size - 7, size - 10, 4, state.water / state.canCapacity, "lake_light", fade)
    elseif tool.item then
      love.graphics.setFont(smallFont)
      local n = tostring(bag.count(tool.item))
      love.graphics.setColor(palette.get("cream", fade))
      love.graphics.print(n, x + size - smallFont:getWidth(n) - 1, ty + size - smallFont:getHeight() + 5)
      love.graphics.setColor(palette.get("ink", fade))
      love.graphics.print(n, x + size - smallFont:getWidth(n) - 2, ty + size - smallFont:getHeight() + 4)
    end
  end
  return x0 - 8
end

-- state: the table main.lua keeps (message, target, toolIndex, water...)
-- Top middle, while Thea's market stall is up: her four crates (what's in
-- each, how many, and a dot for how fresh: green just picked, yellow fresh,
-- orange tired), the barrow, today's takings, reputation, and how long the
-- first customer will wait
local function drawStall(top)
  local fm = require("src.farmers_market")
  local stall = fm.stall
  if not stall then return end
  local fresh = require("src.freshness")
  local crops = require("data.crops")
  local data = require("data.farmers_market")
  local size, gap = 64, 8
  local lines = { "Barrow " .. #fm.barrow .. "   Took $" .. stall.earned,
                  "Reputation " .. math.floor(fm.reputation + 0.5) }
  local textW = math.max(smallFont:getWidth(lines[1]), smallFont:getWidth(lines[2]), 160)
  local w = data.crates * (size + gap) + textW + 24
  local x, y = math.floor(screen.W / 2 - w / 2), top + 8
  chip(x, y, w, size + 16)
  local DOT = { ["just picked"] = "sprout", fresh = "wheat_light", tired = "pumpkin", spoiled = "apple" }
  love.graphics.setFont(smallFont)
  for i, c in ipairs(stall.crates) do
    local cx = x + 8 + (i - 1) * (size + gap)
    love.graphics.setColor(palette.get("bark", 0.85))
    love.graphics.rectangle("fill", cx, y + 8, size, size, 6)
    if c.crop and #c.units > 0 then
      love.graphics.setColor(1, 1, 1)
      sprites.drawProduce(c.crop, cx + 4, y + 2, 2.3)
      love.graphics.setColor(palette.get(DOT[fresh.unitLabel(c.units[1], day.number)] or "cream"))
      love.graphics.circle("fill", cx + size - 9, y + 17, 6)
      love.graphics.setColor(palette.get("cream"))
      love.graphics.print(#c.units .. "/" .. data.crateHolds, cx + 4, y + size + 8 - smallFont:getHeight())
    else
      love.graphics.setColor(palette.get("driftwood"))
      love.graphics.printf("empty", cx, y + 8 + (size - smallFont:getHeight()) / 2, size, "center")
    end
  end
  local tx = x + 8 + data.crates * (size + gap)
  love.graphics.setColor(palette.get("ink"))
  love.graphics.print(lines[1], tx, y + 6)
  love.graphics.print(lines[2], tx, y + 6 + smallFont:getHeight())
  local front = fm.front()
  if front then
    bar(tx, y + size + 2, textW, 6, front.patience / data.patience, front.patience > data.patience / 3 and "sprout" or "pumpkin")
  end
end

-- The latest message (and what villagers say), wrapped onto as many lines
-- as it needs, with its bottom edge at `bottom`. Also drawn on top of an
-- open menu, so "Bought ..." still shows in the shops.
function hud.drawMessage(state, bottom)
  if state.messageTimer <= 0 then return end
  love.graphics.setFont(font)
  local maxW = screen.W - 40
  -- One oval bubble only (Hans, 2026-12-15). Its round ends grow with its
  -- height, so the more lines, the more room at the sides keeps the words
  -- clear of the curve.
  local lineH = font:getHeight()
  local side = 16
  local lines, textH = hud.wrap(font, state.message, maxW - side * 2)
  if #lines > 1 then
    side = math.floor((textH + 14) * 0.35)
    lines, textH = hud.wrap(font, state.message, maxW - side * 2)
  end
  local w = 0
  for _, l in ipairs(lines) do w = math.max(w, font:getWidth(l)) end
  w = math.min(maxW, w + side * 2)
  local h = textH + 14
  local alpha = math.min(1, state.messageTimer * 2)   -- fades out at the end
  local my = bottom - h
  frame.bubble(screen.W / 2 - w / 2, my, w, h, alpha)
  love.graphics.setColor(palette.get("ink", alpha))
  for i, l in ipairs(lines) do
    love.graphics.printf(l, screen.W / 2 - w / 2, my + 7 + (i - 1) * lineH, w, "center")
  end
end

function hud.draw(state, carrots, energy)
  local fade = peekAlpha(state)
  drawStatus(carrots, energy, fade)
  -- (the clock also stays up for the last two hours before bedtime, so the
  -- evening doesn't sneak up on her; Hans, 2026-12-15)
  local late = day.hour >= farming.bedtimeHour - CLOCK_EVENING_HOURS
  -- (and while she rests in the armchair, to watch the hours go by)
  local clockBottom = drawClock((late or require("src.player").resting) and 1 or fade)
  if state.scene == "place" then drawStall(clockBottom) end

  local y = screen.H - 12 - TOOL           -- the bottom row
  local encounter = require("src.encounter").active
  local toolsLeft = (encounter or state.target.outcome) and screen.W or drawToolbar(state, y, fade)
  if encounter then
    local warning = (encounter.enemy=="warn" or encounter.enemy=="rush") and "Rush!"
      or encounter.enemy=="rest" and "Resting" or "Footing"
    local text = warning .. "  " .. encounter.resolve .. "/3"
    local w = smallFont:getWidth(text)+28
    chip(screen.W-w-12,y,w,HINT_H)
    love.graphics.setFont(smallFont)
    love.graphics.setColor(palette.get("ink"))
    love.graphics.print(text,screen.W-w+2,y+5)
  end
  local top = y
  if encounter then
    local text = "Lv "..encounter.level.." vs "..encounter.wild.level.."   "..(state.target.note or require("src.companion_skills").hint(encounter))   -- (note: X swings)
    local w = smallFont:getWidth(text)+28
    top = y-HINT_H-6
    chip(10,top,w,HINT_H)
    love.graphics.setFont(smallFont)
    love.graphics.setColor(palette.get("bark"))
    love.graphics.print(text,24,top+5)
  end
  if not state.options or state.options.showHints then
    local hints = drawHints(state.target, y + (TOOL - HINT_H) / 2, toolsLeft, state.messageTimer > 0)
    top = encounter and math.min(top,hints) or hints
  end

  hud.drawMessage(state, top - 10)

  -- "Game saved." for a few seconds after waking up
  if state.saveNoteTimer and state.saveNoteTimer > 0 then
    love.graphics.setFont(smallFont)
    local w = smallFont:getWidth(state.saveNote) + 28
    local alpha = math.min(1, state.saveNoteTimer)
    chip(screen.W / 2 - w / 2, clockBottom + 8, w, smallFont:getHeight() + 8, alpha)
    love.graphics.setColor(palette.get("bark", alpha))
    love.graphics.printf(state.saveNote, screen.W / 2 - w / 2, clockBottom + 12, w, "center")
  end

  local testing = require("data.testing")
  if state.showFps or (state.options and state.options.showFps) or (testing.on and testing.showInfo) then
    love.graphics.setFont(smallFont)   -- (under the money, clear of the clock)
    chip(6, 86, 345, 3 * smallFont:getHeight() + 8, 0.8)      -- (readable over pale grass and in rooms)
    love.graphics.setColor(palette.get("bark"))
    love.graphics.print(string.format("FPS %d  cpu %.0f+%.0f  wait %.0f ms", love.timer.getFPS(),
      state.perfUpdate or 0, state.perfDraw or 0, state.perfWait or 0), 14, 90)
    -- which speed test, the real window size and the world's sharpness
    local ww, wh = love.graphics.getDimensions()
    love.graphics.print(string.format("%s  %dx%d  res %d", require("data.perf").name or "", ww, wh, require("src.iso").res or 0), 14, 90 + smallFont:getHeight())
    -- drawing batches so far this frame, and where Thea is (for bug reports)
    local player = require("src.player")
    love.graphics.print(string.format("batches %d  %s  tile %d,%d", love.graphics.getStats().drawcalls,
      state.scene == "overworld" and "map" or tostring(require("src.map").regionAt(player.feetTile())),
      player.feetTile()), 14, 90 + 2 * smallFont:getHeight())
    -- on the area map: how many map chunks are loaded, and memory in use
    if state.scene == "overworld" then
      local chunks = require("src.chunks")
      love.graphics.print(string.format("chunks %d  %.1f MB", chunks.count, collectgarbage("count") / 1024), 14, 90 + 3 * smallFont:getHeight())
    end
  end
end

return hud
