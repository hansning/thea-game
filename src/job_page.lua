-- src/job_page.lua: New Game's second page, after the hero (src/hero_page.lua):
-- what did they do in the city? The old job sets the first stats (data/stats.lua).

local screen = require("src.screen")
local palette = require("data.palette")
local hud = require("src.hud")
local data = require("data.stats")

local page = {}

-- Call when the page is shown (it's drawn once before its first update)
function page.open(state) state.jobIndex = state.jobIndex or 1 end

-- onDone(job ID) goes on to the last page (src/pet_page.lua); onBack() returns to the hero page
function page.update(state, input, onDone, onBack)
  local n = #data.jobs
  if input.wasPressed("back") or input.wasPressed("pause") then onBack(); return end
  if input.wasPressed("up") then state.jobIndex = (state.jobIndex - 2) % n + 1 end
  if input.wasPressed("down") then state.jobIndex = state.jobIndex % n + 1 end
  if input.wasPressed("confirm") then onDone(data.jobs[state.jobIndex].id) end
end

function page.draw(state)
  local x, y, w, h = 24, 24, screen.W - 48, screen.H - 48
  require("src.frame").page(x, y, w, h)
  love.graphics.setFont(hud.headFont)
  love.graphics.setColor(palette.get("bark"))
  love.graphics.printf("Before the farm, I was a...", x, y + 22, w, "center")

  local rowH = 56
  for i, job in ipairs(data.jobs) do
    local ry = y + 88 + (i - 1) * rowH
    if i == state.jobIndex then
      love.graphics.setColor(palette.get("wheat", 0.55))
      love.graphics.rectangle("fill", x + 120, ry, w - 240, rowH - 6, 10)
    end
    love.graphics.setFont(hud.font)
    love.graphics.setColor(palette.get("ink"))
    love.graphics.printf(job.name, x, ry + (rowH - 6 - hud.font:getHeight()) / 2, w, "center")
  end

  -- the chosen job: its line, and the head start it gives
  local job = data.jobs[state.jobIndex]
  local words = {}
  for _, s in ipairs(data.stats) do
    if job.start[s.id] then words[#words + 1] = s.name .. " " .. job.start[s.id] end
  end
  local small = hud.smallFont
  local ty = y + 88 + #data.jobs * rowH + 14
  love.graphics.setFont(small)
  love.graphics.setColor(palette.get("bark"))
  love.graphics.printf(job.text, x + 24, ty, w - 48, "center")
  love.graphics.setColor(palette.get("leaf_dark"))
  love.graphics.printf(table.concat(words, "   "), x + 16, ty + small:getHeight() + 6, w - 32, "center")
  love.graphics.setColor(palette.get("driftwood"))
  love.graphics.printf("Up/Down choose   A next   B back", x, y + h - small:getHeight() - 16, w, "center")
end

return page
