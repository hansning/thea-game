-- src/mirror.lua: the looking glass over the hero's dresser, upstairs at home.
--
-- Shows the clothes the hero owns (bought at the general store) beside a big
-- mirror, one kind at a time: tops, bottoms, one-piece, shoes, hats, accessories. The
-- last kind is hair: every haircut is free, any time.
-- Moving through the list tries each one on in the glass; A puts it on (or takes an
-- accessory off), and B closes, keeping what's on. L / R changes the kind, Left / Right
-- turns around.
local screen = require("src.screen")
local palette = require("data.palette")
local hud = require("src.hud")
local wardrobe = require("src.wardrobe")
local tryon = require("src.tryon")

local mirror = {}

-- The clothes of one kind this hero owns, in the shop's order
function mirror.clothes(heroId, slot)
  local list = {}
  for _, o in ipairs(wardrobe.clothesFor(heroId, slot)) do
    if wardrobe.owned[o.id] then list[#list + 1] = o end
  end
  return list
end

local tabs = {}
for i, slot in ipairs(wardrobe.slots) do tabs[i] = slot end
tabs[#tabs + 1] = { id = "hair", name = "Hair" }
mirror.tabs = tabs

local function heroOf(state) return state.hero or "thea" end
local function onHair(state) return tabs[state.mirror.tab].id == "hair" end
local function listOf(state)
  if onHair(state) then return wardrobe.stylesFor(heroOf(state)) end
  return mirror.clothes(heroOf(state), tabs[state.mirror.tab].id)
end

-- Is this piece, or this haircut, the one they have now?
local function isOn(state, o)
  if onHair(state) then return wardrobe.styleOf(wardrobe.look, heroOf(state)) == o end
  return wardrobe.isOn(o.id)
end

local function lookWith(style)
  return { skin = wardrobe.look.skin, hair = wardrobe.look.hair, style = style }
end

-- Show the chosen piece in the glass, with the rest of what's on
local function tryOn(state)
  local o = listOf(state)[state.mirror.row]
  local worn = wardrobe.worn
  if onHair(state) then tryon.show(heroOf(state), worn, lookWith(o.id)); return end
  if o and not wardrobe.isOn(o.id) then worn = wardrobe.with(worn, o.id) end
  tryon.show(heroOf(state), worn, wardrobe.look)
end

local function openTab(state, tab)
  local m = state.mirror
  m.tab, m.row = tab, 1
  for i, o in ipairs(listOf(state)) do if isOn(state, o) then m.row = i end end
  tryOn(state)
end

function mirror.open(state)
  local found = wardrobe.search()          -- the first look in the dresser finds Mum's apron
  state.menu, state.mirror = "mirror", { back = false, before = {}, found = found }
  for _, id in pairs(wardrobe.worn) do state.mirror.before[id] = true end
  local tab = 1
  if found then for i, t in ipairs(tabs) do if t.id == found.slot then tab = i end end end
  openTab(state, tab)
end

-- Other code can set this: called with each outfit ID that was put on, once the mirror has
-- closed (so a memory can play). Nothing the hero wears is ever needed for farm work.
mirror.onWorn = nil

function mirror.update(state, input)
  local m, list = state.mirror, listOf(state)
  -- New clothes on all the game's pictures take a while on the handheld: a little is done each
  -- frame while they look around, and the rest when they leave.
  if input.wasPressed("back") or input.wasPressed("pause") then m.leaving = true end
  local ready = wardrobe.work(m.leaving and 0.04 or 0.008)
  if m.leaving then
    if not ready then return end
    tryon.close()
    state.menu, state.mirror = nil, nil
    if mirror.onWorn then
      for _, id in pairs(wardrobe.worn) do if not m.before[id] then mirror.onWorn(id) end end
    end
    return
  end
  if input.wasPressed("left") or input.wasPressed("right") then m.back = not m.back end
  local turn = (input.wasPressed("nextPage") and 1 or 0) - (input.wasPressed("prevPage") and 1 or 0)
  if turn ~= 0 then openTab(state, (m.tab - 1 + turn) % #tabs + 1); return end
  if #list == 0 then return end
  if input.wasPressed("confirm") and onHair(state) then
    wardrobe.setLook(lookWith(list[m.row].id))
    wardrobe.applySlowly(heroOf(state))
    tryOn(state)
    return
  elseif input.wasPressed("confirm") then
    wardrobe.putOn(list[m.row].id)
    wardrobe.applySlowly(heroOf(state))
    tryon.show(heroOf(state), wardrobe.worn, wardrobe.look)
    return
  end
  local step = (input.wasPressed("down") and 1 or 0) - (input.wasPressed("up") and 1 or 0)
  if step ~= 0 and #list > 1 then
    m.row = (m.row - 1 + step) % #list + 1
    tryOn(state)
  end
end

function mirror.draw(state)
  local m, id = state.mirror, heroOf(state)
  local list, small = listOf(state), hud.smallFont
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
  tryon.draw(m.back, cx, cy + 162, 6.4)

  -- which kind, between the two shoulder buttons
  local left, right, rowH = x + 304, x + w - 20, 62
  love.graphics.setFont(small)
  love.graphics.setColor(palette.get("sand_light", 0.7))
  love.graphics.rectangle("fill", left, y + 84, right - left, 46, 10)
  love.graphics.setColor(palette.get("driftwood"))
  love.graphics.printf("L", left + 14, y + 91, 60, "left")
  love.graphics.printf("R", right - 74, y + 91, 60, "right")
  love.graphics.setColor(palette.get("bark"))
  love.graphics.printf(tabs[m.tab].name, left, y + 91, right - left, "center")

  -- the clothes, scrolling when there are more than fit
  local listTop, listBottom = y + 142, y + h - small:getHeight() * 2 - 28
  local view, total = listBottom - listTop, #list * rowH
  local scroll = math.floor(hud.scrollTo((m.row - 1) * rowH, m.row * rowH, total, view))
  screen.clip(left, listTop, right - left, view)
  for i, o in ipairs(list) do
    local ry = listTop + (i - 1) * rowH - scroll
    if i == m.row then
      love.graphics.setColor(palette.get("wheat", 0.55))
      love.graphics.rectangle("fill", left, ry, right - left, rowH - 8, 10)
    end
    love.graphics.setColor(palette.get("ink"))
    love.graphics.print(o.name or o[id], left + 14, ry + (rowH - 8 - small:getHeight()) / 2)
    if isOn(state, o) then                           -- a dot: it's on
      love.graphics.setColor(palette.get("leaf_dark"))
      love.graphics.circle("fill", right - 18, ry + (rowH - 8) / 2, 7)
    end
  end
  screen.clip()
  hud.scrollArrows(right - 8, listTop, listBottom, scroll > 0, scroll + view < total)
  local full = wardrobe.byId[wardrobe.worn.full or ""]
  if onHair(state) and full and full.ownHair then
    love.graphics.setColor(palette.get("driftwood"))
    love.graphics.printf("My headband keeps my hair up in these.", left + 14, listTop + #list * rowH + 10, right - left - 28)
  end
  if m.found and list[m.row] == m.found then
    love.graphics.setColor(palette.get("driftwood"))
    love.graphics.printf(m.found.found, left + 14, listTop + #list * rowH + 16, right - left - 28)
  elseif #list < 2 then
    love.graphics.setColor(palette.get("driftwood"))
    love.graphics.printf((#list == 0 and "I don't have any yet." or "Not much to choose from.")
      .. (#wardrobe.clothesFor(id, tabs[m.tab].id) > #list and " The general store in the Wick sells more." or ""), left + 14, listTop + #list * rowH + 16, right - left - 28)
  end

  local on = not onHair(state) and list[m.row] and wardrobe.comesOff(list[m.row]) and wardrobe.isOn(list[m.row].id)
  love.graphics.setColor(palette.get("driftwood"))
  if m.leaving then love.graphics.printf("Getting dressed...", x, listBottom + 10, w - 20, "center"); return end
  love.graphics.printf("Up/Down try on   Left/Right turn\n" .. (on and "A take it off" or onHair(state) and "A keep it" or "A wear it") .. "   B done", x, listBottom + 10, w - 20, "center")
end

return mirror
