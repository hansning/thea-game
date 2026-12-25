-- src/title.lua: the title screen and the shared options page.

local screen = require("src.screen")
local palette = require("data.palette")
local hud = require("src.hud")
local heroPage = require("src.hero_page")
local jobPage = require("src.job_page")
local petPage = require("src.pet_page")
local dollars = require("src.market").dollars

local title = {}

local panel = require("src.frame").page      -- a parchment page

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

-- The menu pages are all lists: the page's name (state.titlePage) -> its rows.
-- Each row is { id = , label = , detail = small text underneath }.
--   menu     Play, Testing mode, Options, Quit
--   spots    the three save spots
--   spot     a spot with a farm in it: carry on, or start over
--   confirm  sure about starting over?
--   testing  the testing farm: a fresh one, or carry on
-- (options, hero and job are pages of their own)
local PROBLEM = {
  newer = "Saved by a newer Thea",
  broken = "This farm can't be read",
}

local function spotRow(i, spot)
  if spot.status == "empty" then return { id = i, label = i .. ".  Empty", detail = "Start from the beginning" } end
  if spot.status ~= "saved" then return { id = i, label = i .. ".  ?", detail = PROBLEM[spot.status] } end
  local s = spot.summary
  local detail = s.date and s.date .. ", year " .. s.year .. "   " .. dollars(s.money) or "Saved farm"
  return { id = i, label = i .. ".  " .. (s.name or "Thea"), detail = detail }
end

local function rowsFor(state, ctx)
  local page = state.titlePage
  if page == "spots" then
    local rows = {}
    for i, spot in ipairs(ctx.spots) do rows[i] = spotRow(i, spot) end
    return rows
  elseif page == "spot" then
    -- (a farm that can't be read can only be started over)
    local over = { id = "over", label = "Start over" }
    if ctx.spots[state.spot].status ~= "saved" then return { over } end
    return { { id = "continue", label = "Continue" }, over }
  elseif page == "confirm" then
    return { { id = "yes", label = "Yes, start over" }, { id = "no", label = "No, keep it" } }
  elseif page == "testing" then
    return { { id = "fresh", label = "Fresh testing farm" }, { id = "continue", label = "Carry on testing" } }
  end
  local rows = {
    { id = "play", label = "Play" }, { id = "testing", label = "Testing mode" }, { id = "options", label = "Options" },
  }
  if ctx.showQuit then rows[#rows + 1] = { id = "quit", label = "Quit" } end
  return rows
end

local function goTo(state, page, index)
  state.titlePage, state.titleIndex, state.titleNote = page, index or 1, nil
end

local function chooseHero(state)
  state.titlePage = "hero"
  heroPage.open(state)
end

-- Where B goes from each page
local BACK = { spots = "menu", spot = "spots", confirm = "spots", testing = "menu" }

-- A on a row
local function choose(state, id, ctx)
  local page = state.titlePage
  if page == "menu" then
    if id == "play" then
      ctx.readSpots()
      goTo(state, "spots", state.spot)
    elseif id == "testing" then
      ctx.readSpots()
      if ctx.spots.testing.status == "saved" then goTo(state, "testing") else ctx.onNewGame("testing") end
    elseif id == "options" then
      state.titlePage, state.optionsIndex = "options", 1
    else
      ctx.onQuit()
    end
  elseif page == "spots" then
    state.spot = id
    local status = ctx.spots[id].status
    if status == "empty" then chooseHero(state)
    elseif status == "newer" then state.titleNote = "Update the game to play this farm."
    else goTo(state, "spot") end
  elseif page == "spot" then
    if id == "continue" then ctx.onContinue(state.spot) else goTo(state, "confirm", 2) end
  elseif page == "confirm" then
    if id == "yes" then chooseHero(state) else goTo(state, "spots", state.spot) end
  elseif page == "testing" then
    if id == "continue" then ctx.onContinue("testing") else ctx.onNewGame("testing") end
  end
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

function title.update(state, input, ctx)
  state.titlePage = state.titlePage or "menu"
  if state.titlePage == "options" then
    title.updateOptions(state, input, {
      options = ctx.options,
      onOptionsChanged = ctx.onOptionsChanged,
      onBack = function() state.titlePage = "menu" end,
    })
    return
  end

  -- A new game: who comes home to the farm? (src/hero_page.lua)
  if state.titlePage == "hero" then
    local filledIn = state.heroPage       -- (kept, in case they come back from the job page)
    heroPage.update(state, input,
      function(choices)
        state.titlePage, state.newHero, state.newHeroPage = "job", choices, filledIn
        jobPage.open(state)
      end,
      function() goTo(state, "spots", state.spot) end)
    return
  end
  -- and what did they do in the city? (src/job_page.lua)
  if state.titlePage == "job" then
    jobPage.update(state, input,
      function(job)
        state.titlePage, state.newHero.job = "pet", job
        petPage.open(state)
      end,
      function() state.titlePage, state.heroPage = "hero", state.newHeroPage end)
    return
  end
  -- and are they a cat person or a dog person? (src/pet_page.lua)
  if state.titlePage == "pet" then
    petPage.update(state, input,
      function(pet)
        state.titlePage, state.newHero.pet = "menu", pet
        ctx.onNewGame(state.spot, state.newHero)
      end,
      function() state.titlePage = "job" end)
    return
  end

  local rows = rowsFor(state, ctx)
  state.titleIndex = math.max(1, math.min(state.titleIndex or 1, #rows))
  if input.wasPressed("up") then state.titleIndex = (state.titleIndex - 2) % #rows + 1 end
  if input.wasPressed("down") then state.titleIndex = state.titleIndex % #rows + 1 end
  if input.wasPressed("back") then
    local page = BACK[state.titlePage]
    if page then goTo(state, page, page == "spots" and state.spot or 1) end
    return
  end
  if input.wasPressed("confirm") then choose(state, rows[state.titleIndex].id, ctx) end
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
  if not ctx.optionsNote then
    love.graphics.setColor(palette.get("bark"))
    love.graphics.printf("Push the stick further to run (D-pad: hold Y)\nR2 / V changes time speed",
      x + 10, y + h - 3 * small:getHeight() - 28, w - 20, "center")
  end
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
  if state.titlePage == "options" then
    title.drawOptions(state, ctx)
  elseif state.titlePage == "hero" then
    heroPage.draw(state)
  elseif state.titlePage == "job" then
    jobPage.draw(state)
  elseif state.titlePage == "pet" then
    petPage.draw(state)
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

  local page = state.titlePage
  local heading = page == "spots" and "Pick a save spot"
    or page == "spot" and "Save spot " .. state.spot
    or page == "confirm" and "Start over? The farm in spot " .. state.spot .. " will be gone for good."
    or page == "testing" and "Testing mode"
  if heading then
    love.graphics.setFont(body)
    love.graphics.setColor(palette.get("ink"))
    love.graphics.printf(heading, x + 30, top + 4, w - 60, "center")
    local _, lines = body:getWrap(heading, w - 60)
    top = top + #lines * body:getHeight() + 6
  end
  for i, row in ipairs(rowsFor(state, ctx)) do
    local rowH = row.detail and 92 or 66
    local rowY = top + 20 + (i - 1) * rowH
    if i == state.titleIndex then
      love.graphics.setColor(palette.get("wheat", 0.55))
      love.graphics.rectangle("fill", x + 60, rowY - 9, w - 120, rowH - 12, 10)
    end
    love.graphics.setFont(body)
    love.graphics.setColor(palette.get("bark"))
    love.graphics.printf(row.label, x + 60, rowY, w - 120, "center")
    if row.detail then
      love.graphics.setFont(small)
      love.graphics.setColor(palette.get("ink"))
      love.graphics.printf(row.detail, x + 60, rowY + 34, w - 120, "center")
    end
  end

  love.graphics.setFont(small)
  if ctx.titleNote then
    love.graphics.setColor(palette.get("apple"))
    love.graphics.printf(ctx.titleNote, x + 20, y + h - 3 * small:getHeight() - 24, w - 40, "center")
  end
  love.graphics.setColor(palette.get("driftwood"))
  love.graphics.printf(page == "menu" and "Up/Down choose   A pick" or "A pick   B back", x, y + h - small:getHeight() - 16, w, "center")
end

return title
