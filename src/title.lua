-- src/title.lua: the title screen and the shared options page.

local screen = require("src.screen")
local palette = require("data.palette")
local hud = require("src.hud")
local sprites = require("src.sprites")
local heroes = require("data.heroes")

-- the heroes to pick from at New Game, in order (data/heroes.lua)
local HERO_ORDER = { "thea", "theo" }

local trial = require("src.companion_trial")
local title = {}

local function panel(x, y, w, h)
  love.graphics.setColor(palette.get("cream", 0.94))
  love.graphics.rectangle("fill", x, y, w, h, 18)
  love.graphics.setColor(palette.get("wheat_dark"))
  love.graphics.setLineWidth(2)
  love.graphics.rectangle("line", x, y, w, h, 18)
end

local function drawBackdrop()
  love.graphics.setColor(palette.get("sky"))
  love.graphics.rectangle("fill", 0, 0, screen.W, screen.H)
  love.graphics.setColor(palette.get("lake_light", 0.28))
  love.graphics.circle("fill", screen.W * 0.18, screen.H * 0.23, screen.W * 0.18)
  love.graphics.setColor(palette.get("grass_light", 0.35))
  love.graphics.ellipse("fill", screen.W * 0.2, screen.H * 0.88, screen.W * 0.65, screen.H * 0.2)
  love.graphics.setColor(palette.get("leaf", 0.25))
  love.graphics.ellipse("fill", screen.W * 0.87, screen.H * 0.82, screen.W * 0.56, screen.H * 0.24)
end

function title.load()
  -- (the fonts are made in hud.load; their sizes are in data/ui.lua)
end

local function menuItems(ctx)
  local items = {}
  if require("data.testing").on then table.insert(items, "Companion trial") end
  if ctx.hasSave then table.insert(items, "Continue") end
  table.insert(items, "New Game")
  table.insert(items, "Options")
  if ctx.showQuit then table.insert(items, "Quit") end
  return items
end

function title.updateOptions(state, input, ctx)
  -- in the game (not on the title) there's a fifth row: the speed tests
  local rows = ctx.onPerf and 5 or 4
  state.optionsIndex = math.max(1, math.min(state.optionsIndex or 1, rows))
  if input.wasPressed("back") then
    if ctx.onBack then ctx.onBack() else state.titlePage = "menu" end
    return
  end
  if input.wasPressed("up") then state.optionsIndex = (state.optionsIndex - 2) % rows + 1 end
  if input.wasPressed("down") then state.optionsIndex = state.optionsIndex % rows + 1 end

  local direction = 0
  if input.wasPressed("left") then direction = -1 end
  if input.wasPressed("right") then direction = 1 end
  if direction == 0 then return end

  local options = ctx.options
  if state.optionsIndex == 1 then
    options.music = math.max(0, math.min(10, options.music + direction))
  elseif state.optionsIndex == 2 then
    options.sound = math.max(0, math.min(10, options.sound + direction))
  elseif state.optionsIndex == 3 then
    options.showHints = not options.showHints
  elseif state.optionsIndex == 4 then
    options.showFps = not options.showFps     -- speed in the corner (handy on a phone)
  else
    ctx.onPerf()        -- next speed test (data/perf.lua); not saved
    return
  end
  if ctx.onOptionsChanged then ctx.onOptionsChanged(options) end
end

function title.update(state, input, ctx, dt)
  if state.trial then
    if trial.update(state.trial, input, dt) then state.trial = nil end
    return
  end
  state.titlePage = state.titlePage or "menu"
  if state.titlePage == "options" then
    title.updateOptions(state, input, {
      options = ctx.options,
      onOptionsChanged = ctx.onOptionsChanged,
      onBack = function() state.titlePage = "menu" end,
    })
    return
  end

  -- New Game: who comes home to the farm? Left / Right picks, A starts.
  if state.titlePage == "hero" then
    state.heroIndex = state.heroIndex or 1
    if input.wasPressed("back") then state.titlePage = "menu"; return end
    if input.wasPressed("left") or input.wasPressed("right") or input.wasPressed("up") or input.wasPressed("down") then
      state.heroIndex = state.heroIndex % #HERO_ORDER + 1
    end
    if input.wasPressed("confirm") then
      state.titlePage = "menu"
      ctx.onNewGame({ hero = HERO_ORDER[state.heroIndex] })
    end
    return
  end

  if state.titlePage == "confirm" then
    state.confirmIndex = state.confirmIndex or 2
    if input.wasPressed("back") then state.titlePage = "menu"; return end
    if input.wasPressed("up") or input.wasPressed("down") then
      state.confirmIndex = state.confirmIndex == 1 and 2 or 1
    end
    if input.wasPressed("confirm") then
      if state.confirmIndex == 1 then
        state.titlePage, state.heroIndex = "hero", 1
      else
        state.titlePage = "menu"
      end
    end
    return
  end

  local items = menuItems(ctx)
  state.titleIndex = math.max(1, math.min(state.titleIndex or 1, #items))
  if input.wasPressed("up") then state.titleIndex = (state.titleIndex - 2) % #items + 1 end
  if input.wasPressed("down") then state.titleIndex = state.titleIndex % #items + 1 end
  if input.wasPressed("back") then return end
  if not input.wasPressed("confirm") then return end

  local selected = items[state.titleIndex]
  if selected == "Companion trial" then
    state.trial = trial.new()
  elseif selected == "Continue" then
    ctx.onContinue()
  elseif selected == "New Game" then
    if ctx.hasSave then
      state.titlePage, state.confirmIndex = "confirm", 2
    else
      state.titlePage, state.heroIndex = "hero", 1
    end
  elseif selected == "Options" then
    state.titlePage, state.optionsIndex = "options", 1
  elseif selected == "Quit" then
    ctx.onQuit()
  end
end

function title.drawOptions(state, ctx)
  local small = hud.smallFont
  local x, y, w, h = 40, 50, screen.W - 80, 620
  panel(x, y, w, h)
  love.graphics.setFont(hud.headFont)
  love.graphics.setColor(palette.get("bark"))
  love.graphics.printf("Options", x, y + 20, w, "center")

  local names = { "Music volume", "Sound volume", "Show button hints", "Show speed (fps)" }
  if ctx.inGame then names[5] = "Speed test" end
  local ROW = 70           -- one row of the list, top to top
  for i, name in ipairs(names) do
    local rowY = y + 100 + (i - 1) * ROW
    if i == state.optionsIndex then
      love.graphics.setColor(palette.get("wheat", 0.55))
      love.graphics.rectangle("fill", x + 20, rowY - 9, w - 40, ROW - 12, 10)
    end
    love.graphics.setFont(hud.font)
    love.graphics.setColor(palette.get("ink"))
    love.graphics.print(name, x + 40, rowY)
    local value
    if i == 1 then value = state.options.music .. " / 10"
    elseif i == 2 then value = state.options.sound .. " / 10"
    elseif i == 3 then value = state.options.showHints and "On" or "Off"
    elseif i == 4 then value = state.options.showFps and "On" or "Off"
    else value = state.perfMode > 0 and (require("data.perf").name or "") or "Off" end
    love.graphics.setColor(palette.get("bark"))
    love.graphics.printf(value, x + w - 220, rowY, 180, "right")
  end

  love.graphics.setFont(small)
  if ctx.optionsNote then
    love.graphics.setColor(palette.get("apple"))
    love.graphics.printf(ctx.optionsNote, x + 20, y + h - 2 * small:getHeight() - 70, w - 40, "center")
  end
  love.graphics.setColor(palette.get("driftwood"))
  love.graphics.printf("Up/Down choose   Left/Right change   B back",
    x + 10, y + h - small:getHeight() - 18, w - 20, "center")
end

function title.draw(state, ctx)
  drawBackdrop()                -- the whole width (a phone held sideways is wide)
  screen.beginSquare()          -- the panels in the middle square, as on the R36
  if state.trial then
    panel(20, 24, screen.W - 40, screen.H - 48)
    trial.draw(state.trial)
  elseif state.titlePage == "options" then
    title.drawOptions(state, ctx)
  else
    title.drawMenu(state, ctx)
  end
  screen.endSquare()
end

function title.drawMenu(state, ctx)
  local small, body = hud.smallFont, hud.font
  local x, y, w, h = 90, 60, screen.W - 180, 600
  panel(x, y, w, h)
  love.graphics.setFont(hud.titleFont)
  love.graphics.setColor(palette.get("bark"))
  love.graphics.printf("Thea", x, y + 18, w, "center")
  local top = y + 30 + hud.titleFont:getHeight()

  if state.titlePage == "hero" then
    love.graphics.setFont(body)
    love.graphics.setColor(palette.get("ink"))
    love.graphics.printf("Who is coming home?", x + 20, top - 6, w - 40, "center")
    for i, id in ipairs(HERO_ORDER) do
      local hero = heroes[id]
      local cx = x + w * (i == 1 and 0.3 or 0.7)
      if i == state.heroIndex then
        love.graphics.setColor(palette.get("wheat", 0.55))
        love.graphics.rectangle("fill", cx - 90, top + 44, 180, 270, 12)
      end
      -- their standing picture, big (the anchor is at their feet)
      love.graphics.setColor(1, 1, 1)
      sprites.drawPainted(hero.walk, "stand_front", 0, cx, top + 250, false, 3.5)
      love.graphics.setColor(palette.get("bark"))
      love.graphics.printf(hero.name, cx - 90, top + 262, 180, "center")
    end
  elseif state.titlePage == "confirm" then
    love.graphics.setFont(body)
    love.graphics.setColor(palette.get("ink"))
    love.graphics.printf("Start a new farm? Your saved farm will be replaced.",
      x + 30, top + 10, w - 60, "center")
    for i, label in ipairs({ "Yes", "No" }) do
      local rowY = top + 150 + (i - 1) * 66
      if i == state.confirmIndex then
        love.graphics.setColor(palette.get("wheat", 0.55))
        love.graphics.rectangle("fill", x + 60, rowY - 9, w - 120, 54, 10)
      end
      love.graphics.setColor(palette.get("bark"))
      love.graphics.printf(label, x + 60, rowY, w - 120, "center")
    end
  else
    local items = menuItems(ctx)
    for i, label in ipairs(items) do
      local rowY = top + 20 + (i - 1) * 66
      if i == state.titleIndex then
        love.graphics.setColor(palette.get("wheat", 0.55))
        love.graphics.rectangle("fill", x + 60, rowY - 9, w - 120, 54, 10)
      end
      love.graphics.setFont(body)
      love.graphics.setColor(palette.get("bark"))
      love.graphics.printf(label, x + 60, rowY, w - 120, "center")
    end
  end

  love.graphics.setFont(small)
  if ctx.titleNote then
    love.graphics.setColor(palette.get("apple"))
    love.graphics.printf(ctx.titleNote, x + 20, y + h - 3 * small:getHeight() - 24, w - 40, "center")
  end
  love.graphics.setColor(palette.get("driftwood"))
  love.graphics.printf(state.titlePage == "hero" and "Left/Right choose   A start   B back"
    or "Up/Down choose   A confirm", x, y + h - small:getHeight() - 16, w, "center")
end

return title
