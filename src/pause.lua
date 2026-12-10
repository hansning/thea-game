-- src/pause.lua: pause and the options page opened from it.

local screen = require("src.screen")
local palette = require("data.palette")
local hud = require("src.hud")
local title = require("src.title")

local browser = require("src.sprite_browser")
local testing = require("data.testing")

local pause = {}
local ITEMS = { "Resume", "Options", "Save and quit to title" }
-- in testing mode a fourth row opens the sprite browser (src/sprite_browser.lua)
if testing.on then ITEMS[4] = "Sprites (testing)" end

function pause.update(state, input, ctx)
  if state.menu == "sprites" then
    browser.update(state, input, function() state.menu = "pause" end)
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

  if state.menuIndex == 1 then
    state.menu = nil
  elseif state.menuIndex == 2 then
    state.menu, state.optionsIndex = "options", 1
  elseif state.menuIndex == 4 then
    browser.open(state)
  else
    ctx.onSaveQuit()
  end
end

function pause.draw(state, ctx)
  love.graphics.setColor(palette.get("ink", 0.68))
  love.graphics.rectangle("fill", 0, 0, screen.W, screen.H)

  if state.menu == "options" then
    title.drawOptions(state, ctx)
    return
  end
  if state.menu == "sprites" then
    browser.draw(state)
    return
  end

  local x, y, w, h = 132, 192 - (#ITEMS - 3) * 31, screen.W - 264, 336 + (#ITEMS - 3) * 62
  love.graphics.setColor(palette.get("cream", 0.96))
  love.graphics.rectangle("fill", x, y, w, h, 16)
  love.graphics.setColor(palette.get("wheat_dark"))
  love.graphics.setLineWidth(2)
  love.graphics.rectangle("line", x, y, w, h, 16)
  love.graphics.setFont(hud.font)
  love.graphics.setColor(palette.get("bark"))
  love.graphics.printf("Paused", x, y + 22, w, "center")

  for i, label in ipairs(ITEMS) do
    local rowY = y + 92 + (i - 1) * 62
    if i == state.menuIndex then
      love.graphics.setColor(palette.get("wheat", 0.55))
      love.graphics.rectangle("fill", x + 24, rowY - 5, w - 48, 48, 9)
    end
    love.graphics.setFont(hud.font)
    love.graphics.setColor(palette.get("bark"))
    love.graphics.printf(label, x + 32, rowY, w - 64, "center")
  end
  if state.pauseNote then
    love.graphics.setFont(hud.smallFont)
    love.graphics.setColor(palette.get("apple"))
    love.graphics.printf(state.pauseNote, x + 20, y + h - 38, w - 40, "center")
  else
    love.graphics.setFont(hud.smallFont)
    love.graphics.setColor(palette.get("driftwood"))
    love.graphics.printf("Up / Down choose    A confirm    B resume",
      x + 10, y + h - 34, w - 20, "center")
  end
end

return pause
