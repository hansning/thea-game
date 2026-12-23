-- src/mirror.lua: the looking glass over the hero's dresser, upstairs at home.
--
-- Lists the clothes the hero owns (bought at the general store) beside a big
-- mirror. Moving through the list tries each one on in the glass; A keeps it on,
-- B leaves them in what they had on. Left / Right turns around.
local screen = require("src.screen")
local palette = require("data.palette")
local hud = require("src.hud")
local sprites = require("src.sprites")
local heroes = require("data.heroes")
local wardrobe = require("src.wardrobe")

local mirror = {}

-- The clothes this hero owns, in the shop's order
function mirror.clothes(heroId)
  local list = {}
  for _, o in ipairs(wardrobe.outfitsFor(heroId)) do
    if wardrobe.owned[o.id] then list[#list + 1] = o end
  end
  return list
end

local function heroOf(state) return state.hero or "thea" end

-- Show the chosen clothes in the glass, without putting them on yet
local function tryOn(state)
  local o = mirror.clothes(heroOf(state))[state.mirror.row]
  wardrobe.dress(heroOf(state), o.id, wardrobe.look, true)
end

function mirror.open(state)
  state.menu, state.mirror = "mirror", { row = 1, back = false }
  for i, o in ipairs(mirror.clothes(heroOf(state))) do
    if o.id == wardrobe.worn then state.mirror.row = i end
  end
  tryOn(state)
end

function mirror.update(state, input)
  local m, list = state.mirror, mirror.clothes(heroOf(state))
  local wear = input.wasPressed("confirm")
  if wear or input.wasPressed("back") or input.wasPressed("pause") then
    if wear then wardrobe.worn = list[m.row].id end
    wardrobe.apply(heroOf(state))
    state.menu, state.mirror = nil, nil
    return
  end
  if input.wasPressed("left") or input.wasPressed("right") then m.back = not m.back end
  local step = (input.wasPressed("down") and 1 or 0) - (input.wasPressed("up") and 1 or 0)
  if step ~= 0 and #list > 1 then
    m.row = (m.row - 1 + step) % #list + 1
    tryOn(state)
  end
end

function mirror.draw(state)
  local m, id = state.mirror, heroOf(state)
  local list, small = mirror.clothes(id), hud.smallFont
  love.graphics.setColor(palette.get("ink", 0.68))
  love.graphics.rectangle("fill", 0, 0, screen.W, screen.H)
  local x, y, w, h = 24, 24, screen.W - 48, screen.H - 48
  require("src.frame").page(x, y, w, h)
  love.graphics.setFont(hud.headFont)
  love.graphics.setColor(palette.get("bark"))
  love.graphics.print("My clothes", x + 24, y + 18)

  -- the mirror: a wooden frame, the glass, a slanting shine, and the hero in it
  local cx, cy = x + 158, y + 330
  love.graphics.setColor(palette.get("bark"))
  love.graphics.ellipse("fill", cx, cy, 132, 238)
  love.graphics.setColor(palette.get("driftwood"))
  love.graphics.ellipse("fill", cx, cy, 124, 230)
  love.graphics.setColor(palette.get("cream"))
  love.graphics.ellipse("fill", cx, cy, 115, 221)
  love.graphics.setColor(palette.get("lake_light", 0.35))
  love.graphics.ellipse("fill", cx, cy, 115, 221)
  love.graphics.setColor(palette.get("cream", 0.6))
  love.graphics.setLineWidth(10)
  love.graphics.line(cx - 84, cy - 60, cx - 20, cy - 180)
  love.graphics.setLineWidth(4)
  love.graphics.line(cx - 86, cy - 20, cx + 4, cy - 188)
  love.graphics.setLineWidth(1)
  love.graphics.setColor(palette.get("driftwood", 0.4))
  love.graphics.ellipse("fill", cx, cy + 156, 72, 16)
  love.graphics.setColor(1, 1, 1)
  local sheet = wardrobe.sheetOf(list[m.row].id, id) or heroes[id].walk
  sprites.drawPainted(sheet, m.back and "stand_back" or "stand_front", 0, cx, cy + 162, false, 6.4)

  -- the clothes, scrolling when there are more than fit
  local left, right, rowH = x + 308, x + w - 20, 62
  local listTop, listBottom = y + 92, y + h - small:getHeight() * 2 - 28
  local view, total = listBottom - listTop, #list * rowH
  local scroll = math.floor(hud.scrollTo((m.row - 1) * rowH, m.row * rowH, total, view))
  love.graphics.setFont(small)
  screen.clip(left, listTop, right - left, view)
  for i, o in ipairs(list) do
    local ry = listTop + (i - 1) * rowH - scroll
    if i == m.row then
      love.graphics.setColor(palette.get("wheat", 0.55))
      love.graphics.rectangle("fill", left, ry, right - left, rowH - 8, 10)
    end
    love.graphics.setColor(palette.get("ink"))
    love.graphics.print(o.name, left + 14, ry + (rowH - 8 - small:getHeight()) / 2)
    if o.id == wardrobe.worn then                    -- a dot: this is what they came in
      love.graphics.setColor(palette.get("leaf_dark"))
      love.graphics.circle("fill", right - 18, ry + (rowH - 8) / 2, 7)
    end
  end
  screen.clip()
  hud.scrollArrows(right - 8, listTop, listBottom, scroll > 0, scroll + view < total)
  if #list == 1 then
    love.graphics.setColor(palette.get("driftwood"))
    love.graphics.printf("Not much to choose from. The general store in the Wick sells clothes.",
      left + 14, listTop + rowH + 16, right - left - 28)
  end

  love.graphics.setColor(palette.get("driftwood"))
  love.graphics.printf("Up/Down try on   Left/Right turn\nA wear it   B leave it", x, listBottom + 10, w - 20, "center")
end

return mirror
