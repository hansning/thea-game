-- src/pause.lua: pause and the options page opened from it.

local screen = require("src.screen")
local palette = require("data.palette")
local hud = require("src.hud")
local frame = require("src.frame")
local title = require("src.title")

local browser = require("src.sprite_browser")
local trial = require("src.companion_trial")
local heroPage = require("src.hero_page")
local testing = require("data.testing")

local critters = require("src.critters")
local bond = require("src.bond")
local names = require("src.companion_names")
local pause = {}
local ITEMS = { "Resume", "Options", "Watch the intro", "Save and quit to title", "Companion bell" }
-- in testing mode one more row opens the sprite browser (src/sprite_browser.lua)
if testing.on then ITEMS[#ITEMS + 1] = "Sprites (testing)" end
-- and one more hops between the test scenes (data/places.lua test = true)
if testing.on then ITEMS[#ITEMS + 1] = "Test scenes" end
-- and one jumps to the next season (day.skipSeason)
if testing.on then ITEMS[#ITEMS + 1] = "Change season" end

-- the fox and raccoon fight to try out (src/companion_trial.lua)
if testing.on then ITEMS[#ITEMS + 1] = "Companion trial" end
-- and the New Game page, to change the hero without starting a new farm
if testing.on then ITEMS[#ITEMS + 1] = "Change hero" end

function pause.update(state, input, ctx, dt)
  if state.menu == "hero" then
    heroPage.update(state, input,
      function(choices) state.menu = nil; ctx.onHero(choices) end,
      function() state.menu = "pause"; ctx.onHero(nil) end)
    return
  end
  if state.naming then return names.update(state,input) end
  if state.bellIndex then
    local n = #critters.list
    if input.wasPressed("back") or input.wasPressed("pause") or n == 0 then
      state.bellIndex = nil
      return
    end
    if input.wasPressed("up") then state.bellIndex = (state.bellIndex-2)%n+1 end
    if input.wasPressed("down") then state.bellIndex = state.bellIndex%n+1 end
    if input.wasPressed("prevPage") then
      require("src.stages").toggle(critters.list[state.bellIndex])
      return
    end
    if input.wasPressed("nextPage") then names.open(state,critters.list[state.bellIndex]); return end
    if input.wasPressed("confirm") and critters.ring(critters.list[state.bellIndex]) then
      state.bellIndex, state.menu = nil, nil
    end
    return
  end
  if state.menu == "trial" then
    if trial.update(state.trial, input, dt) then state.trial, state.menu = nil, "pause" end
    return
  end
  if state.menu == "sprites" then
    browser.update(state, input, function() state.menu = not state.spritesFromGame and "pause" or nil end)
    return
  end
  if state.menu == "options" then
    title.updateOptions(state, input, {
      options = ctx.options,
      onOptionsChanged = ctx.onOptionsChanged,
      onPerf = ctx.onPerf,
      onBack = function() state.menu = "pause" end,
    })
    return
  end

  if input.wasPressed("pause") or input.wasPressed("back") then
    state.menu = nil
    return
  end
  state.menuIndex = math.max(1, math.min(state.menuIndex or 1, #ITEMS))
  if input.wasPressed("up") then state.menuIndex = (state.menuIndex - 2) % #ITEMS + 1 end
  if input.wasPressed("down") then state.menuIndex = state.menuIndex % #ITEMS + 1 end
  if not input.wasPressed("confirm") then return end

  -- (picked by name, so rows can be added without renumbering)
  local item = ITEMS[state.menuIndex]
  if item == "Resume" then
    state.menu = nil
  elseif item == "Companion bell" then
    if #critters.list > 0 then
      state.bellIndex = 1
      for i,a in ipairs(critters.list) do
        if a.state == "follow" or critters.bell == a.id then state.bellIndex = i end
      end
    end
  elseif item == "Options" then
    state.menu, state.optionsIndex = "options", 1
  elseif item == "Watch the intro" then
    state.menu = nil
    if ctx.onIntro then ctx.onIntro() end
  elseif item == "Sprites (testing)" then
    browser.open(state)
  elseif item == "Companion trial" then
    state.trial, state.menu = trial.new(ctx.hero), "trial"
  elseif item == "Change hero" then
    state.menu = "hero"
    heroPage.open(state, ctx.hero)
  elseif item == "Test scenes" then
    if ctx.onScene then ctx.onScene() end
  elseif item == "Change season" then
    if ctx.onSeason then ctx.onSeason() end
  else
    ctx.onSaveQuit()
  end
end

function pause.draw(state, ctx)
  love.graphics.setColor(palette.get("ink", 0.68))
  love.graphics.rectangle("fill", 0, 0, screen.W, screen.H)

  if state.naming then return names.draw(state.naming) end
  if state.menu == "options" then
    title.drawOptions(state, ctx)
    return
  end
  if state.menu == "sprites" then
    browser.draw(state)
    return
  end

  if state.menu == "hero" then
    heroPage.draw(state)
    return
  end
  if state.menu == "trial" then
    frame.page(20, 24, screen.W - 40, screen.H - 48)
    trial.draw(state.trial)
    return
  end

  local small = hud.smallFont
  local ROW = math.min(56, math.floor((screen.H - 250) / #ITEMS))   -- one row of the list, top to top
  local w, h = screen.W - 180, state.bellIndex and 590 or 230 + #ITEMS * ROW
  local x, y = 90, (screen.H - h) / 2
  frame.page(x, y, w, h)
  love.graphics.setFont(hud.headFont)
  love.graphics.setColor(palette.get("bark"))
  if state.bellIndex then
    love.graphics.printf("Companion bell", x, y+32, w, "center")
    for i,a in ipairs(critters.list) do
      local top = y+100+(i-1)*86
      if state.bellIndex == i then
        love.graphics.setColor(palette.get("wheat",0.55))
        love.graphics.rectangle("fill",x+20,top-12,w-40,82,10)
      end
      love.graphics.setFont(hud.font)
      love.graphics.setColor(palette.get("ink"))
      local label=a.nickname or a.def.name
      local scale=a.nickname and math.min(1,(w-224)/hud.font:getWidth(label)) or 1
      love.graphics.print(label,x+36,top,0,scale,scale)
      require("src.journal").hearts(bond.hearts(a),5,x+w-176,top+6)
      local progress = bond.points(a)%20
      if progress > 0 then
        love.graphics.setColor(palette.get("limestone"))
        love.graphics.rectangle("fill",x+w-176,top+38,126,5,2)
        love.graphics.setColor(palette.get("apple"))
        love.graphics.rectangle("fill",x+w-176,top+38,126*progress/20,5,2)
      end
      local mode = critters.petMode(a)
      local selected = mode == "follow" or mode == "come"
      love.graphics.setFont(small)
      love.graphics.setColor(palette.get("bark"))
      local mood = a.profile and require("src.personality").name(a.profile).."  ·  " or ""
      local action = not a.tame and "Needs two hearts" or (selected and "A  Send home" or "A  Call")
      love.graphics.print(mood..action, x+36,top+36)
    end
    love.graphics.setColor(palette.get("bark"))
    local pet = critters.list[state.bellIndex]
    local moves = pet and require("data.companion_skills").companions[pet.id]
    local detail = "Pet, practise and walk together to grow closer."
    if moves and pet.tame then
      detail = (pet.nickname and pet.def.name or moves.role).."   ·   Lv "..require("src.companion_skills").level(pet).."   ·   "..moves.move
    end
    love.graphics.printf(detail,x+12,y+h-139,w-24,"center")
    if pet and pet.stage == "grand" then
      local choice = pet.look == "grand" and "Grown" or "Grand"
      local prompt = require("src.encounter").active and "Change looks after the fight" or "L (Q)   Switch to "..choice
      love.graphics.printf(prompt,x,y+h-102,w,"center")
    end
    local hint=pet and pet.tame and "A ring   R (E) name   B back" or "Up/Down choose   B back"
    love.graphics.printf(hint,x,y+h-62,w,"center")
    return
  end
  love.graphics.printf("Paused", x, y + 20, w, "center")

  for i, label in ipairs(ITEMS) do
    local rowY = y + 90 + (i - 1) * ROW
    if i == state.menuIndex then
      love.graphics.setColor(palette.get("wheat", 0.55))
      love.graphics.rectangle("fill", x + 20, rowY - 9, w - 40, 54, 10)
    end
    love.graphics.setFont(hud.font)
    love.graphics.setColor(palette.get("bark"))
    love.graphics.printf(label, x + 24, rowY, w - 48, "center")
  end
  love.graphics.setFont(small)
  if state.pauseNote then
    love.graphics.setColor(palette.get("apple"))
    love.graphics.printf(state.pauseNote, x + 20, y + h - 2 * small:getHeight() - 16, w - 40, "center")
  else
    love.graphics.setColor(palette.get("driftwood"))
    love.graphics.printf("Up/Down choose   A pick   B back",
      x + 10, y + h - small:getHeight() - 18, w - 20, "center")
  end
end

return pause
