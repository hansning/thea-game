-- src/hero_page.lua: who comes home? Pick Thea or Leo, a skin tone, hair
-- colour, haircut, shirt, and a name. Used by New Game (src/title.lua) and, while
-- testing, by "Change hero" in the pause menu (src/pause.lua).
--
-- Everything starts filled in, with the cursor on the last row, so one press
-- of A starts the game with the hero exactly as painted.

local screen = require("src.screen")
local palette = require("data.palette")
local hud = require("src.hud")
local sprites = require("src.sprites")
local heroes = require("data.heroes")
local looks = require("data.looks")
local wardrobe = require("src.wardrobe")

local page = {}

local HERO_ORDER = { "thea", "theo" }       -- IDs in data/heroes.lua
local NAME_LONGEST = 10                     -- letters; fits every place a name shows
local KEYS = { "ABCDEFG", "HIJKLMN", "OPQRSTU", "VWXYZ'-", { "Space", "Erase", "Done" } }
local ROWS = { "hero", "skin", "hair", "style", "shirt", "name", "done" }
local LABELS = { hero = "Hero", skin = "Skin", hair = "Hair", style = "Cut", shirt = "Top", name = "Name" }

-- A name safe to show: letters, spaces, ' and - only, not too long.
-- nil if nothing is left (then the hero's own name is used).
function page.cleanName(name)
  if type(name) ~= "string" then return nil end
  name = name:gsub("[^%a '%-]", ""):sub(1, NAME_LONGEST):gsub("^ +", ""):gsub(" +$", "")
  return name:find("%a") and name or nil
end

local function indexOf(list, id)
  for i, item in ipairs(list) do if (item.id or item) == id then return i end end
  return 1
end

local LISTS = { hero = HERO_ORDER, skin = looks.skin, hair = looks.hair }

-- The choices on a row. Clothes depend on the hero, and on whether this is a new
-- game (just the city tops) or "Change hero" (every top that fits them).
local function listOf(d, row)
  if row == "shirt" then return d.changing and wardrobe.clothesFor(HERO_ORDER[d.hero], "top") or wardrobe.cityTops() end
  if row == "style" then return wardrobe.stylesFor(HERO_ORDER[d.hero]) end
  return LISTS[row]
end

local function shownName(d)
  return page.cleanName(d.name) or heroes[HERO_ORDER[d.hero]].name
end

-- What was picked: { hero, skin, hair, shirt } as IDs, and name (nil = the default)
function page.choices(d)
  local name = page.cleanName(d.name)
  local hero = HERO_ORDER[d.hero]
  if name == heroes[hero].name then name = nil end
  return { hero = hero, name = name, shirt = listOf(d, "shirt")[d.shirt].id,
           look = { skin = looks.skin[d.skin].id, hair = looks.hair[d.hair].id, style = listOf(d, "style")[d.style].id } }
end

-- Dress the hero in what's picked so far
local function preview(d)
  local c = page.choices(d)
  wardrobe.dress(c.hero, wardrobe.with(d.changing and wardrobe.worn or wardrobe.arriveIn, c.shirt), c.look)
end

-- now (optional) = the hero being changed: { hero, name, shirt, look }
function page.open(state, now)
  now = now or {}
  local look = now.look or {}
  state.heroPage = {
    hero = indexOf(HERO_ORDER, now.hero), skin = indexOf(looks.skin, look.skin),
    hair = indexOf(looks.hair, look.hair),
    name = now.name or "", row = #ROWS, changing = now.hero ~= nil,
  }
  state.heroPage.shirt = indexOf(listOf(state.heroPage, "shirt"), now.shirt)
  state.heroPage.style = indexOf(listOf(state.heroPage, "style"), look.style)
  preview(state.heroPage)
end

-- ------------------------------------------------------------ typing a name
local function keyAt(d)
  local row = KEYS[d.keyRow]
  if type(row) == "table" then return row[d.keyCol] end
  local letter = row:sub(d.keyCol, d.keyCol)
  -- capitals only at the start of each word
  if d.name ~= "" and not d.name:find("[ '%-]$") then letter = letter:lower() end
  return letter
end

local function updateTyping(d, input)
  local pressed = input.wasPressed
  if pressed("pause") then d.typing = false; return end
  if pressed("back") then              -- B rubs out a letter, then goes back
    if d.name == "" then d.typing = false else d.name = d.name:sub(1, -2) end
    return
  end
  local down = (pressed("down") and 1 or 0) - (pressed("up") and 1 or 0)
  local across = (pressed("right") and 1 or 0) - (pressed("left") and 1 or 0)
  if down ~= 0 then
    -- the bottom row has fewer, wider keys: land on the one underneath
    local before = #KEYS[d.keyRow]
    d.keyRow = (d.keyRow - 1 + down) % #KEYS + 1
    d.keyCol = math.floor((d.keyCol - 0.5) * #KEYS[d.keyRow] / before) + 1
  end
  d.keyCol = (d.keyCol - 1 + across) % #KEYS[d.keyRow] + 1
  if not pressed("confirm") then return end
  local key = keyAt(d)
  if key == "Done" then
    d.typing, d.row = false, #ROWS
    d.name = page.cleanName(d.name) or ""
  elseif key == "Erase" then
    d.name = d.name:sub(1, -2)
  elseif #d.name < NAME_LONGEST then
    if key == "Space" then
      if d.name ~= "" and d.name:sub(-1) ~= " " then d.name = d.name .. " " end
    else
      d.name = d.name .. key
    end
  end
end

-- ------------------------------------------------------------ the page
-- onDone(choices) starts the game (or changes the hero); onBack() leaves.
function page.update(state, input, onDone, onBack)
  local d = state.heroPage
  if d.typing then updateTyping(d, input); return end
  if input.wasPressed("back") or input.wasPressed("pause") then
    state.heroPage = nil
    onBack()
    return
  end
  if input.wasPressed("up") then d.row = (d.row - 2) % #ROWS + 1 end
  if input.wasPressed("down") then d.row = d.row % #ROWS + 1 end
  local row, a = ROWS[d.row], input.wasPressed("confirm")
  if row == "done" then
    if a then
      local choices = page.choices(d)
      state.heroPage = nil
      onDone(choices)
    end
    return
  elseif row == "name" then
    if a then d.typing, d.keyRow, d.keyCol = true, 1, 1 end
    return
  end
  local step = 0
  if input.wasPressed("left") then step = -1 end
  if input.wasPressed("right") or a then step = 1 end
  if step ~= 0 then
    local wearing = listOf(d, "shirt")[d.shirt]
    d[row] = (d[row] - 1 + step) % #listOf(d, row) + 1
    if row == "hero" then                  -- the other hero's list is different: find the same clothes in it
      d.style, d.shirt = 1, 1              -- (or a shirt, if they don't fit)
      for i, o in ipairs(listOf(d, "shirt")) do if o == wearing then d.shirt = i end end
    end
    preview(d)
  end
end

local function drawTyping(d, x, y, w)
  love.graphics.setFont(hud.font)
  love.graphics.setColor(palette.get("cream"))
  love.graphics.rectangle("fill", x + 120, y + 96, w - 240, 56, 10)
  love.graphics.setColor(palette.get("ink"))
  love.graphics.printf(d.name ~= "" and d.name .. "_" or shownName(d), x, y + 106, w, "center")
  local rowH = 72
  for r, row in ipairs(KEYS) do
    local n = #row
    local keyW = (w - 80) / n
    for c = 1, n do
      local kx, ky = x + 40 + (c - 1) * keyW, y + 180 + (r - 1) * rowH
      local here = r == d.keyRow and c == d.keyCol
      love.graphics.setColor(palette.get(here and "wheat" or "sand_light", here and 1 or 0.6))
      love.graphics.rectangle("fill", kx + 4, ky, keyW - 8, rowH - 10, 10)
      love.graphics.setColor(palette.get("bark"))
      love.graphics.printf(type(row) == "table" and row[c] or row:sub(c, c), kx, ky + 12, keyW, "center")
    end
  end
end

function page.draw(state)
  local d = state.heroPage
  local x, y, w, h = 24, 24, screen.W - 48, screen.H - 48
  require("src.frame").page(x, y, w, h)
  love.graphics.setFont(hud.headFont)
  love.graphics.setColor(palette.get("bark"))
  love.graphics.printf(d.typing and "What's your name?" or "Who is coming home?", x, y + 22, w, "center")

  if d.typing then
    drawTyping(d, x, y, w)
  else
    -- the hero on the left, front and back
    local hero = heroes[HERO_ORDER[d.hero]]
    love.graphics.setColor(palette.get("grass_light", 0.6))
    love.graphics.ellipse("fill", x + 120, y + 345, 96, 26)
    love.graphics.ellipse("fill", x + 120, y + 575, 70, 20)
    love.graphics.setColor(1, 1, 1)
    local sheet = wardrobe.sheet() or hero.walk
    local tall = hero.size / heroes.thea.size          -- (Leo is a bit taller)
    sprites.drawPainted(sheet, "stand_front", 0, x + 120, y + 350, false, 4.6 * tall)
    sprites.drawPainted(sheet, "stand_back", 0, x + 120, y + 580, false, 3.4 * tall)

    local left, right, rowH = x + 234, x + w - 20, 71
    for i, row in ipairs(ROWS) do
      local ry = y + 100 + (i - 1) * rowH
      if i == d.row then
        love.graphics.setColor(palette.get("wheat", 0.55))
        love.graphics.rectangle("fill", left, ry, right - left, rowH - 14, 10)
      end
      love.graphics.setColor(palette.get("bark"))
      if row == "done" then
        love.graphics.setFont(hud.font)
        love.graphics.printf(d.changing and "That's me" or "Come home", left, ry + 9, right - left, "center")
      else
        love.graphics.setFont(hud.smallFont)
        love.graphics.print(LABELS[row], left + 16, ry + 13)
        local item = listOf(d, row) and listOf(d, row)[d[row]]
        local words = row == "hero" and hero.name or row == "name" and shownName(d) or item.name or item[HERO_ORDER[d.hero]]
        if row == "shirt" then words = words:gsub(" shirt$", "") end
        love.graphics.setColor(palette.get("ink"))
        love.graphics.printf(words, left + 100, ry + 13, right - left - 170, "right")
        if row == "skin" or row == "hair" then
          local c = item.colour or item.swatch
          love.graphics.setColor(c[1], c[2], c[3])
        elseif row == "shirt" then
          love.graphics.setColor(palette.get(item.swatch or "cream", item.swatch and 1 or 0))   -- (only the farm shirts have a colour to show)
        end
        if row == "skin" or row == "hair" or row == "shirt" then
          love.graphics.circle("fill", right - 36, ry + 28, 17)
        end
      end
    end
  end

  love.graphics.setFont(hud.smallFont)
  love.graphics.setColor(palette.get("driftwood"))
  love.graphics.printf(d.typing and "A type   B rub out" or "Up/Down choose   Left/Right change   B back",
    x, y + h - hud.smallFont:getHeight() - 16, w, "center")
end

return page
