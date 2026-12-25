-- src/pet_page.lua: New Game's last page, after the old job (src/job_page.lua):
-- who's waiting on the farmhouse porch, a kitten or a puppy? The one picked is
-- the first animal the hero meets, and lives on the farm (critters.starter).

local screen = require("src.screen")
local palette = require("data.palette")
local hud = require("src.hud")
local sprites = require("src.sprites")

local page = {}

-- pet = its ID in data/animals.lua, pose = its picture on "base.pet_portraits"
page.choices = {
  { pet = "base.barn_cat", pose = "kitten", name = "A kitten", text = "Quiet and curious. Keeps the mice off my seeds." },
  { pet = "base.farm_dog", pose = "puppy", name = "A puppy", text = "Loyal and cheerful. Barks at the raccoon now and then." },
}

-- Call when the page is shown (it's drawn once before its first update)
function page.open(state) state.petIndex = state.petIndex or 1 end

-- onDone(animal ID) starts the game; onBack() returns to the job page
function page.update(state, input, onDone, onBack)
  if input.wasPressed("back") or input.wasPressed("pause") then onBack(); return end
  if input.wasPressed("left") or input.wasPressed("right")
      or input.wasPressed("up") or input.wasPressed("down") then
    state.petIndex = 3 - state.petIndex                -- (there are two)
  end
  if input.wasPressed("confirm") then onDone(page.choices[state.petIndex].pet) end
end

function page.draw(state)
  local x, y, w, h = 24, 24, screen.W - 48, screen.H - 48
  require("src.frame").page(x, y, w, h)
  love.graphics.setFont(hud.headFont)
  love.graphics.setColor(palette.get("bark"))
  love.graphics.printf("Who's waiting on the porch?", x, y + 22, w, "center")

  local cardW, cardH, top = 300, 390, y + 100
  for i, c in ipairs(page.choices) do
    local cx = x + w / 2 + (i == 1 and -cardW - 8 or 8)
    local picked = i == state.petIndex
    love.graphics.setColor(palette.get(picked and "wheat" or "sand_light", picked and 0.7 or 0.5))
    love.graphics.rectangle("fill", cx, top, cardW, cardH, 14)
    if picked then
      love.graphics.setColor(palette.get("bark"))
      love.graphics.setLineWidth(3)
      love.graphics.rectangle("line", cx, top, cardW, cardH, 14)
      love.graphics.setLineWidth(1)
    end
    love.graphics.setColor(1, 1, 1, picked and 1 or 0.6)
    sprites.drawPainted("base.pet_portraits", c.pose, 0, cx + cardW / 2, top + 310, false, 1.8)
    love.graphics.setFont(hud.font)
    love.graphics.setColor(palette.get("ink"))
    love.graphics.printf(c.name, cx, top + 332, cardW, "center")
  end

  local small = hud.smallFont
  love.graphics.setFont(small)
  love.graphics.setColor(palette.get("bark"))
  love.graphics.printf(page.choices[state.petIndex].text, x + 24, top + cardH + 24, w - 48, "center")
  love.graphics.setColor(palette.get("driftwood"))
  love.graphics.printf("Left/Right choose   A start   B back", x, y + h - small:getHeight() - 16, w, "center")
end

return page
