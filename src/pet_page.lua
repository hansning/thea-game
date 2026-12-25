-- src/pet_page.lua: New Game's last page, after the old job (src/job_page.lua):
-- a cat person or a dog person? It's a question about who the hero is (Hans,
-- 2026-12-24), so the page doesn't say what the answer does: a kitten or a puppy
-- is waiting at the farm, the first animal they meet (critters.starter).

local screen = require("src.screen")
local palette = require("data.palette")
local hud = require("src.hud")

local page = {}

-- pet = the animal's ID in data/animals.lua
page.choices = {
  { pet = "base.barn_cat", name = "Cat person",
    text = "Quiet mornings, my own company, and always curious what's behind a closed door." },
  { pet = "base.farm_dog", name = "Dog person",
    text = "First one out the door, whatever the weather, and glad of company on the way." },
}

-- Call when the page is shown (it's drawn once before its first update)
function page.open(state) state.petIndex = state.petIndex or 1 end

-- onDone(animal ID) starts the game; onBack() returns to the job page
function page.update(state, input, onDone, onBack)
  if input.wasPressed("back") or input.wasPressed("pause") then onBack(); return end
  if input.wasPressed("up") or input.wasPressed("down") then
    state.petIndex = 3 - state.petIndex                -- (there are two)
  end
  if input.wasPressed("confirm") then onDone(page.choices[state.petIndex].pet) end
end

function page.draw(state)
  local x, y, w, h = 24, 24, screen.W - 48, screen.H - 48
  require("src.frame").page(x, y, w, h)
  love.graphics.setFont(hud.headFont)
  love.graphics.setColor(palette.get("bark"))
  love.graphics.printf("I've always been a...", x, y + 22, w, "center")

  local rowH, top = 72, y + 170
  for i, c in ipairs(page.choices) do
    local ry = top + (i - 1) * rowH
    if i == state.petIndex then
      love.graphics.setColor(palette.get("wheat", 0.55))
      love.graphics.rectangle("fill", x + 120, ry, w - 240, rowH - 10, 10)
    end
    love.graphics.setFont(hud.font)
    love.graphics.setColor(palette.get("ink"))
    love.graphics.printf(c.name, x, ry + (rowH - 10 - hud.font:getHeight()) / 2, w, "center")
  end

  local small = hud.smallFont
  love.graphics.setFont(small)
  love.graphics.setColor(palette.get("bark"))
  love.graphics.printf(page.choices[state.petIndex].text, x + 70, top + 2 * rowH + 30, w - 140, "center")
  love.graphics.setColor(palette.get("driftwood"))
  love.graphics.printf("Up/Down choose   A start   B back", x, y + h - small:getHeight() - 16, w, "center")
end

return page
