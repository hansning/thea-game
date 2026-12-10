-- src/pause.lua: pause and the options page opened from it.

local screen = require("src.screen")
local palette = require("data.palette")
local hud = require("src.hud")
local title = require("src.title")

local pause = {}
local ITEMS = { "Resume", "Options", "Save and quit to title" }

function pause.update(state, input, ctx)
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

  local small = hud.smallFont
  local x, y, w, h = 90, 140, screen.W - 180, 440
  love.graphics.setColor(palette.get("cream", 0.96))
  love.graphics.rectangle("fill", x, y, w, h, 16)
  love.graphics.setColor(palette.get("wheat_dark"))
  love.graphics.setLineWidth(2)
  love.graphics.rectangle("line", x, y, w, h, 16)
  love.graphics.setFont(hud.headFont)
  love.graphics.setColor(palette.get("bark"))
  love.graphics.printf("Paused", x, y + 20, w, "center")

  for i, label in ipairs(ITEMS) do
    local rowY = y + 104 + (i - 1) * 70
    if i == state.menuIndex then
      love.graphics.setColor(palette.get("wheat", 0.55))
      love.graphics.rectangle("fill", x + 20, rowY - 9, w - 40, 58, 10)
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
