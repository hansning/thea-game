-- src/letter.lua: a page of paper on top of the game, for letters, a task
-- someone asks of Thea, or a page of Mum's diary (src/quests.lua inbox).
-- The game waits while it's showing.
-- Drawn from plain shapes, like the journal, in the 720x720 logical screen.
--
-- The words are big (data/ui.lua), so a long letter doesn't fit at once:
-- it scrolls. Up / Down scroll, A shows the next part (or puts the letter
-- away at the end), B puts it away.

local screen = require("src.screen")
local palette = require("data.palette")
local hud = require("src.hud")

local letter = {}

local W = 640
local PAD = 36
local X = (screen.H - W) / 2  -- (menus draw in the middle square, screen.H wide)

local function ink(name, alpha) love.graphics.setColor(palette.get(name or "ink", alpha)) end

-- Where everything goes on the paper, worked out from the letter's words.
-- Returns a table with the paper's box, the text box and how far it scrolls.
local function measure(page)
  local f = hud.font
  local _, textH = hud.wrap(f, page.text or "", W - PAD * 2)
  local header = PAD - 6 + hud.headFont:getHeight() + 14
  if page.sender and page.sender ~= "" then header = header + hud.smallFont:getHeight() + 10 end
  local footer = hud.smallFont:getHeight() + 28
  local H = math.min(screen.H - 40, math.max(300, header + textH + footer + 10))
  local Y = math.floor((screen.H - H) / 2)
  -- (a whole number of lines shows, so no line is cut in half)
  local lineH = f:getHeight()
  local view = math.floor((H - header - footer) / lineH) * lineH
  return { Y = Y, H = H, textY = Y + header, view = view, textH = textH,
           maxScroll = math.max(0, textH - view) }
end

-- state.letter = { title, sender, text } while one is showing
function letter.update(state, input)
  local page = state.letter
  if not page then state.menu = nil return end
  local m = measure(page)
  local step = hud.font:getHeight() * 2
  page.scroll = page.scroll or 0
  if input.wasPressed("down") then page.scroll = math.min(m.maxScroll, page.scroll + step) end
  if input.wasPressed("up") then page.scroll = math.max(0, page.scroll - step) end
  if input.wasPressed("confirm") and page.scroll < m.maxScroll then
    -- the next part: a page less one line, so the reader keeps their place
    page.scroll = math.min(m.maxScroll, page.scroll + m.view - hud.font:getHeight())
  elseif input.wasPressed("confirm") or input.wasPressed("back") then
    state.letter, state.menu = nil, nil
    if page.confirm and input.wasPressed("confirm") and not input.wasPressed("back") then page.confirm() end
  end
end

function letter.draw(state)
  local page = state.letter
  if not page then return end
  local m = measure(page)
  local scroll = math.min(page.scroll or 0, m.maxScroll)
  ink("ink", 0.6)
  love.graphics.rectangle("fill", 0, 0, screen.W, screen.H)
  -- the paper, with a soft shadow
  ink("ink", 0.35)
  love.graphics.rectangle("fill", X + 8, m.Y + 10, W, m.H, 10)
  require("src.frame").page(X, m.Y, W, m.H)

  local x, y, w = X + PAD, m.Y + PAD - 6, W - PAD * 2
  love.graphics.setFont(hud.headFont)
  ink("bark")
  love.graphics.printf(page.title or "", x, y, w, "left")
  y = y + hud.headFont:getHeight() + 4
  ink("wheat_dark")
  love.graphics.rectangle("fill", x, y, math.min(w, hud.headFont:getWidth(page.title or "")), 3)
  y = y + 10
  if page.sender and page.sender ~= "" then
    love.graphics.setFont(hud.smallFont)
    ink("driftwood")
    love.graphics.printf(page.sender, x, y, w, "left")
  end

  -- the words, scrolled
  love.graphics.setFont(hud.font)
  ink("ink")
  screen.clip(X, m.textY, W, m.view)
  love.graphics.printf(page.text or "", x, m.textY - scroll, w, "left")
  screen.clip()
  hud.scrollArrows(X + W - 16, m.textY, m.textY + m.view, scroll > 0, scroll < m.maxScroll)

  love.graphics.setFont(hud.smallFont)
  ink("driftwood")
  local more = scroll < m.maxScroll
  love.graphics.printf(more and "A  more     B  put it away" or (page.choice and "A  "..page.choice.."     B  leave it" or "A  put it away"), X, m.Y + m.H - hud.smallFont:getHeight() - 16, W, "center")
end

return letter
