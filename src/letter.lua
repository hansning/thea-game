-- src/letter.lua: a page of paper on top of the game, for letters, a task
-- someone asks of Thea, or a page of Mum's diary (src/quests.lua inbox).
-- A or B puts it away. The game waits while it's showing.
-- Drawn from plain shapes, like the journal, in the 720x720 logical screen.

local screen = require("src.screen")
local palette = require("data.palette")
local hud = require("src.hud")

local letter = {}

local W = 520
local PAD = 34
local X = (screen.W - W) / 2

local function ink(name, alpha) love.graphics.setColor(palette.get(name or "ink", alpha)) end

-- state.letter = { title, sender, text } while one is showing
function letter.update(state, input)
  if input.wasPressed("confirm") or input.wasPressed("back") then
    state.letter, state.menu = nil, nil
  end
end

function letter.draw(state)
  local page = state.letter
  if not page then return end
  -- the paper is as tall as its words need (and never taller than the screen)
  local _, wrapped = hud.smallFont:getWrap(page.text or "", W - PAD * 2)
  local textH = #wrapped * hud.smallFont:getHeight()
  local H = math.min(screen.H - 80, math.max(260, textH + 190))
  local Y = (screen.H - H) / 2 - 10
  ink("ink", 0.6)
  love.graphics.rectangle("fill", 0, 0, screen.W, screen.H)
  -- the paper, with a soft shadow
  ink("ink", 0.35)
  love.graphics.rectangle("fill", X + 8, Y + 10, W, H, 10)
  ink("cream")
  love.graphics.rectangle("fill", X, Y, W, H, 10)

  local x, y, w = X + PAD, Y + PAD - 6, W - PAD * 2
  love.graphics.setFont(hud.font)
  ink("bark")
  love.graphics.printf(page.title or "", x, y, w, "left")
  y = y + 36
  ink("wheat_dark")
  love.graphics.rectangle("fill", x, y, math.min(w, hud.font:getWidth(page.title or "")), 2)
  y = y + 10
  love.graphics.setFont(hud.smallFont)
  if page.sender and page.sender ~= "" then
    ink("driftwood")
    love.graphics.printf(page.sender, x, y, w, "left")
    y = y + hud.smallFont:getHeight() + 12
  end
  ink("ink")
  love.graphics.printf(page.text or "", x, y, w, "left")

  ink("driftwood")
  love.graphics.printf("A  put it away", X, Y + H - 36, W, "center")
end

return letter
