-- src/menus.lua: the crafting menu (X) and the calendar (Start).
-- While one is open the game waits. Up/down choose, A makes, B closes.

local palette = require("data.palette")
local items = require("data.items")
local calendar = require("data.calendar")
local animals = require("data.animals")
local sprites = require("src.sprites")
local bag = require("src.bag")
local day = require("src.day")
local weather = require("src.weather")
local insects = require("src.insects")
local hud = require("src.hud")

local menus = {}
local wipeAsked = false   -- true after the first Y press in the calendar

-- onCraft(recipe) is called in main.lua after something is made.
-- onNewFarm() wipes the save and starts again (asked twice, to be safe).
function menus.update(state, input, onCraft, onNewFarm)
  if input.wasPressed("b") or (state.menu == "craft" and input.wasPressed("x"))
     or (state.menu == "calendar" and input.wasPressed("start")) then
    state.menu = nil
    wipeAsked = false
    return
  end
  if state.menu == "calendar" and input.wasPressed("y") then
    if wipeAsked then onNewFarm() else wipeAsked = true end
  end
  if state.menu == "craft" then
    local n = #bag.recipes
    if input.wasPressed("up") then state.menuIndex = (state.menuIndex - 2) % n + 1 end
    if input.wasPressed("down") then state.menuIndex = state.menuIndex % n + 1 end
    if input.wasPressed("a") then
      local recipe = bag.recipes[state.menuIndex]
      if bag.craft(recipe) then
        state.menu = nil
        onCraft(recipe)
      end
    end
  end
end

local function panel(x, y, w, h)
  love.graphics.setColor(palette.get("ink", 0.88))
  love.graphics.rectangle("fill", x, y, w, h, 14)
  love.graphics.setColor(palette.get("wheat_dark"))
  love.graphics.setLineWidth(2)
  love.graphics.rectangle("line", x, y, w, h, 14)
end

local function icon(n, x, y, scale)
  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(sprites.toolsImage, sprites.tools[n], x, y, 0, scale or 2, scale or 2)
end

local function drawCraft(state)
  local x, y, w, h = 70, 90, 580, 500
  panel(x, y, w, h)
  love.graphics.setFont(hud.font)
  love.graphics.setColor(palette.get("wheat_light"))
  love.graphics.print("Crafting", x + 24, y + 16)
  -- what's in the bag
  local bx = x + 180
  for _, id in ipairs({ "base.wood", "base.stone", "base.fibre", "base.mulch" }) do
    icon(items[id].icon, bx, y + 14, 1.75)
    love.graphics.setColor(palette.get("cream"))
    love.graphics.print(tostring(bag.count(id)), bx + 32, y + 16)
    bx = bx + 90
  end
  -- the recipes
  for i, r in ipairs(bag.recipes) do
    local ry = y + 66 + (i - 1) * 120
    local selected = i == state.menuIndex
    local done = r.once and bag.built[r.id]
    if selected then
      love.graphics.setColor(palette.get("bark", 0.9))
      love.graphics.rectangle("fill", x + 14, ry, w - 28, 108, 10)
      love.graphics.setColor(palette.get("wheat_light"))
      love.graphics.rectangle("line", x + 14, ry, w - 28, 108, 10)
    end
    icon(r.icon, x + 30, ry + 14, 3)
    love.graphics.setFont(hud.font)
    love.graphics.setColor(palette.get(done and "driftwood" or "cream"))
    love.graphics.print(r.name .. (done and "  (built)" or ""), x + 96, ry + 10)
    love.graphics.setFont(hud.smallFont)
    love.graphics.setColor(palette.get("sand_light"))
    love.graphics.print(r.about, x + 96, ry + 38)
    -- what it needs: green when you have enough, red when you don't
    local nx = x + 96
    for _, need in ipairs(r.needs) do
      local have = bag.count(need[1])
      icon(items[need[1]].icon, nx, ry + 66, 1.5)
      love.graphics.setColor(palette.get(have >= need[2] and "sprout" or "apple"))
      love.graphics.print(have .. " / " .. need[2], nx + 28, ry + 70)
      nx = nx + 110
    end
  end
  love.graphics.setFont(hud.smallFont)
  love.graphics.setColor(palette.get("sand_light"))
  love.graphics.printf("Up / Down choose    A make    B close", x, y + h - 30, w, "center")
end

local function drawCalendar()
  local x, y, w, h = 70, 80, 580, 540
  panel(x, y, w, h)
  local season = day.season()
  love.graphics.setFont(hud.font)
  love.graphics.setColor(palette.get("wheat_light"))
  love.graphics.print(season.name .. ", year " .. day.year(), x + 24, y + 16)
  love.graphics.setFont(hud.smallFont)
  love.graphics.setColor(palette.get("sand_light"))
  local left = calendar.daysPerSeason - day.dayOfSeason()
  local nextSeason = day.seasonOf(day.number + left + 1).name
  love.graphics.printf(left == 0 and (nextSeason .. " starts tomorrow")
    or (nextSeason .. " in " .. left .. " days"), x, y + 22, w - 24, "right")

  -- the days of this season: past days show their weather, today is
  -- outlined, and the next two days show the forecast
  local first = day.number - day.dayOfSeason() + 1
  local cell, gap = 96, 10
  for i = 0, calendar.daysPerSeason - 1 do
    local n = first + i
    local cx = x + 30 + (i % 5) * (cell + gap)
    local cy = y + 60 + math.floor(i / 5) * (cell + gap)
    love.graphics.setColor(palette.get(n == day.number and "bark" or "fur_dark", 0.9))
    love.graphics.rectangle("fill", cx, cy, cell, cell, 10)
    if n == day.number then
      love.graphics.setColor(palette.get("wheat_light"))
      love.graphics.rectangle("line", cx, cy, cell, cell, 10)
    end
    love.graphics.setColor(palette.get("cream", n > day.number and 0.5 or 1))
    love.graphics.print(tostring(i + 1), cx + 8, cy + 6)
    if n <= day.number + 2 then
      local wx = weather.forDay(n)
      hud.weatherIcon(wx.icon, cx + cell / 2, cy + cell / 2 + 4, 18)
      love.graphics.setColor(palette.get("sand_light", n > day.number and 0.6 or 1))
      love.graphics.printf(n > day.number and "forecast" or wx.name, cx, cy + cell - 22, cell, "center")
    end
  end

  -- who's about this season, and when
  local ty = y + 290
  love.graphics.setFont(hud.font)
  love.graphics.setColor(palette.get("wheat_light"))
  love.graphics.print("Out and about this " .. season.name:lower(), x + 24, ty)
  love.graphics.setFont(hud.smallFont)
  local lines = {}
  for _, def in ipairs(insects.thisSeason()) do
    table.insert(lines, def.name .. ": " .. def.about)
  end
  local r = animals["base.raccoon"]
  table.insert(lines, r.name .. ": comes at night, at most once. Stays in its den on snowy or frosty nights.")
  if #lines == 1 and season.frozen then
    table.insert(lines, 1, "No insects: they're sleeping through the winter.")
  end
  for i, text in ipairs(lines) do
    love.graphics.setColor(palette.get("cream"))
    love.graphics.printf("- " .. text, x + 24, ty + 8 + i * 34, w - 48)
  end
  if season.frozen then
    love.graphics.setColor(palette.get("lake_light"))
    love.graphics.printf("The ground is frozen: crops rest until spring.", x + 24, y + h - 56, w - 48)
  end
  love.graphics.setColor(palette.get("sand_light"))
  if wipeAsked then
    love.graphics.setColor(palette.get("apple"))
    love.graphics.printf("Start a brand-new farm? This farm will be gone. Y again: yes   B: no",
      x + 20, y + h - 30, w - 40, "center")
  else
    love.graphics.printf("B close      Y start a new farm", x, y + h - 30, w, "center")
  end
end

function menus.draw(state)
  love.graphics.setColor(palette.get("ink", 0.35))
  love.graphics.rectangle("fill", 0, 0, 720, 720)
  if state.menu == "craft" then drawCraft(state) else drawCalendar() end
end

return menus
