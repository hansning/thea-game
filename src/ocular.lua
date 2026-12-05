-- src/ocular.lua: the round menu (X). Thea's ocular implant: a quiet field
-- journal that shows what she carries and knows (docs/design.md, section 2).
-- It's a ring of pages ("tabs"): Bag, Seeds and Craft for now. More pages
-- (species, map, relationships) can be added to TABS later.
--
-- Controls: L / R change page. Left / right (or up / down) move around the
-- ring. A uses the thing in the middle. B or X closes. The game waits while
-- it's open.
--
-- Each page is a list of "entries". The page's entries are worked out fresh
-- every frame from the bag, the crops and the recipes, so they're always
-- up to date (nothing here needs saving except which seed is chosen, which
-- lives in main.lua's state.seed).

local screen = require("src.screen")
local palette = require("data.palette")
local items = require("data.items")
local meals = require("data.meals")
local crops = require("data.crops")
local sprites = require("src.sprites")
local bag = require("src.bag")
local hud = require("src.hud")
local market = require("src.market")

local ocular = {}

local CX, CY = screen.W / 2, screen.H / 2   -- the middle of the ring, in screen pixels
local RING = 222               -- how far the slots sit from the middle
local MATERIALS = { "base.wood", "base.stone", "base.fibre", "base.earth", "base.mulch" }

-- Crops in their fixed order (their row of pictures)
local cropList = {}
for id, def in pairs(crops) do table.insert(cropList, { id = id, def = def }) end
table.sort(cropList, function(a, b) return a.def.row < b.def.row end)

-- ------------------------------------------------------------ the pages
-- Each entry: name, count (or nil), about (a line or two), action (the A
-- button word, or nil if A does nothing), and either icon (a picture in
-- tools.png) or crop (an ID: draw its ripe picture).
local function bagEntries(ctx)
  local list = {}
  if ctx.canPlaceHotel then
    table.insert(list, { name = "Bee hotel", icon = 11, about = "Ready to set down: carry it to an empty spot.",
      action = "Set down", kind = "place" })
  end
  -- scarecrows (and other deterrents) waiting in the bag
  for id, def in pairs(require("data.deterrents")) do
    if bag.count(id) > 0 then
      table.insert(list, { name = def.name, count = bag.count(id), icon = def.icon, about = def.about,
        action = "Set down", kind = "placeDeterrent", placeId = id })
    end
  end
  for _, meal in ipairs(meals) do
    local have = meal.raw and ctx.carrots or bag.count(meal.id)
    if have > 0 then
      table.insert(list, { name = meal.raw and "Carrots" or meal.name, count = have,
        crop = meal.raw and "base.carrot" or nil, icon = meal.icon,
        about = meal.about .. " +" .. meal.energy .. " energy.", action = "Eat", kind = "eat", meal = meal })
    end
  end
  for _, c in ipairs(cropList) do
    if c.id ~= "base.carrot" and bag.count(c.id) > 0 then
      table.insert(list, { name = c.def.name, count = bag.count(c.id), crop = c.id, about = items[c.id].about })
    end
  end
  for _, id in ipairs(MATERIALS) do
    if bag.count(id) > 0 then
      table.insert(list, { name = items[id].name, count = bag.count(id), icon = items[id].icon, about = items[id].about })
    end
  end
  return list
end

-- What the seed page says about a crop, in a few plain words
local function seedAbout(def)
  local lines = {}
  table.insert(lines, def.likes == "warm" and "Warm-season: loves summer, killed by frost."
    or "Cool-season: happiest in spring and autumn.")
  table.insert(lines, "Ready after about " .. def.growHours .. " hours in wet soil.")
  local h = def.habit or {}
  if h.spreads then table.insert(lines, "Its vines spread into the next tiles.") end
  if h.tall then table.insert(lines, "Grows tall. Plant it in a block.") end
  if h.trellis then table.insert(lines, "Climbs: likes a stake or trellis.") end
  if h.bolts then table.insert(lines, "Pick it before summer heat makes it flower.") end
  if def.harvest == "repeat" then table.insert(lines, "Keeps giving: pick it again and again.") end
  return table.concat(lines, " ")
end

local function seedEntries(ctx)
  local list = {}
  for _, c in ipairs(cropList) do
    table.insert(list, { name = c.def.name, crop = c.id, about = seedAbout(c.def), kind = "seed",
      count = market.seeds(c.id),
      action = ctx.seed == c.id and nil or "Choose", chosen = ctx.seed == c.id })
  end
  return list
end

local function craftEntries()
  local list = {}
  for _, r in ipairs(bag.recipes) do
    local built = r.once and bag.built[r.id]
    table.insert(list, { name = r.name, icon = r.icon, about = r.about, kind = "craft", recipe = r,
      needs = r.needs, built = built, action = (not built and bag.canCraft(r)) and "Make" or nil })
  end
  return list
end

local TABS = {
  { name = "Bag",   entries = bagEntries,   empty = "Your bag is empty. Mow, dig and pick to fill it." },
  { name = "Seeds", entries = seedEntries },
  { name = "Craft", entries = craftEntries },
}

local function entriesNow(state, ctx)
  local tab = TABS[state.tab] or TABS[1]
  return tab.entries(ctx), tab
end

-- ------------------------------------------------------------ buttons
-- ctx (from main.lua) has: carrots, seed, canPlaceHotel and the functions
-- onEat(meal), onCraft(recipe), onChooseSeed(id), onPlaceHotel(), onPlace(id)
function ocular.update(state, input, ctx)
  if input.wasPressed("back") or input.wasPressed("menu") then state.menu = nil; return end
  if input.wasPressed("prevPage") then state.tab = (state.tab - 2) % #TABS + 1; state.menuIndex = 1 end
  if input.wasPressed("nextPage") then state.tab = state.tab % #TABS + 1; state.menuIndex = 1 end
  local list = entriesNow(state, ctx)
  local n = #list
  if n == 0 then return end
  state.menuIndex = math.max(1, math.min(state.menuIndex, n))
  if input.wasPressed("right") or input.wasPressed("down") then state.menuIndex = state.menuIndex % n + 1 end
  if input.wasPressed("left") or input.wasPressed("up") then state.menuIndex = (state.menuIndex - 2) % n + 1 end
  if input.wasPressed("confirm") then
    local e = list[state.menuIndex]
    if not e.action then return end
    if e.kind == "eat" then ctx.onEat(e.meal)
    elseif e.kind == "seed" then ctx.onChooseSeed(e.crop)
    elseif e.kind == "place" then state.menu = nil; ctx.onPlaceHotel()
    elseif e.kind == "placeDeterrent" then state.menu = nil; ctx.onPlace(e.placeId)
    elseif e.kind == "craft" and bag.craft(e.recipe) then state.menu = nil; ctx.onCraft(e.recipe)
    end
  end
end

-- ------------------------------------------------------------ drawing
local function picture(e, x, y, scale)
  love.graphics.setColor(1, 1, 1)
  if e.crop then
    -- a crop's ripe picture is 24x24; centre it
    love.graphics.draw(sprites.cropsImage, sprites.crops[crops[e.crop].row][4],
      x - 12 * scale, y - 14 * scale, 0, scale, scale)
  elseif e.icon then
    love.graphics.draw(sprites.toolsImage, sprites.tools[e.icon], x - 8 * scale, y - 8 * scale, 0, scale, scale)
  end
end

function ocular.draw(state, ctx)
  local list, tab = entriesNow(state, ctx)
  -- dim the world, then the big round lens
  love.graphics.setColor(palette.get("ink", 0.4))
  love.graphics.rectangle("fill", 0, 0, screen.W, screen.H)
  love.graphics.setColor(palette.get("ink", 0.9))
  love.graphics.circle("fill", CX, CY, 300)
  love.graphics.setLineWidth(2)
  love.graphics.setColor(palette.get("wheat_dark"))
  love.graphics.circle("line", CX, CY, 300)
  love.graphics.setColor(palette.get("wheat_dark", 0.35))
  love.graphics.circle("line", CX, CY, RING)       -- the track the slots sit on
  love.graphics.circle("line", CX, CY, 160)

  -- the pages, across the top of the lens: L and R move between them
  love.graphics.setFont(hud.smallFont)
  local tabW = 90
  local left = CX - tabW * #TABS / 2
  for i, t in ipairs(TABS) do
    local x = left + (i - 1) * tabW
    local on = i == state.tab
    love.graphics.setColor(palette.get(on and "wheat_light" or "driftwood"))
    love.graphics.printf(t.name, x, 76, tabW, "center")
    if on then love.graphics.rectangle("fill", x + 25, 97, tabW - 50, 2) end
  end
  love.graphics.setColor(palette.get("driftwood"))
  love.graphics.print("L", left - 22, 76)
  love.graphics.print("R", left + tabW * #TABS + 12, 76)

  local n = #list
  if n == 0 then
    love.graphics.setFont(hud.font)
    love.graphics.setColor(palette.get("sand_light"))
    love.graphics.printf(tab.empty or "Nothing here yet.", CX - 130, CY - 20, 260, "center")
    return
  end
  local sel = math.max(1, math.min(state.menuIndex, n))

  -- the slots around the ring, starting at the top and going clockwise
  local slot = n > 14 and 24 or 30          -- smaller slots when there are lots
  for i, e in ipairs(list) do
    local angle = -math.pi / 2 + (i - 1) / n * math.pi * 2
    local x, y = CX + math.cos(angle) * RING, CY + math.sin(angle) * RING
    local on = i == sel
    love.graphics.setColor(palette.get(on and "bark" or "fur_dark", 0.95))
    love.graphics.circle("fill", x, y, on and slot + 6 or slot)
    love.graphics.setColor(palette.get(on and "wheat_light" or (e.chosen and "sprout" or "driftwood")))
    love.graphics.setLineWidth(on and 3 or 2)
    love.graphics.circle("line", x, y, on and slot + 6 or slot)
    picture(e, x, y, (on and 2.2 or 1.8) * slot / 30)
    if e.count then
      love.graphics.setFont(hud.smallFont)
      love.graphics.setColor(palette.get("cream"))
      love.graphics.print(tostring(e.count), math.floor(x + slot * 0.45), math.floor(y + slot * 0.3))
    end
  end

  -- the middle: the chosen thing, bigger, with its name and what it's for
  local e = list[sel]
  picture(e, CX, CY - 92, 3)
  love.graphics.setFont(hud.font)
  love.graphics.setColor(palette.get("wheat_light"))
  local title = e.name .. (e.count and ("  x" .. e.count) or "")
  if e.kind == "seed" then title = e.name .. ": " .. e.count .. " seeds" end
  love.graphics.printf(title, CX - 150, CY - 44, 300, "center")
  love.graphics.setFont(hud.smallFont)
  local y = CY - 12
  if e.needs then
    -- a recipe: what it needs, green when there's enough
    local parts = {}
    for _, need in ipairs(e.needs) do
      table.insert(parts, { need, bag.count(need[1]) >= need[2] })
    end
    local w = 0
    for _, p in ipairs(parts) do w = w + hud.smallFont:getWidth(items[p[1][1]].name .. " " .. bag.count(p[1][1]) .. "/" .. p[1][2]) + 18 end
    local x = CX - w / 2
    for _, p in ipairs(parts) do
      local text = items[p[1][1]].name .. " " .. bag.count(p[1][1]) .. "/" .. p[1][2]
      love.graphics.setColor(palette.get(p[2] and "sprout" or "apple"))
      love.graphics.print(text, math.floor(x), y)
      x = x + hud.smallFont:getWidth(text) + 18
    end
    y = y + 24
  end
  love.graphics.setColor(palette.get("sand_light"))
  love.graphics.printf(e.about or "", CX - 140, y, 280, "center")

  -- what A does (or why it doesn't)
  local hint = e.action and ("A  " .. e.action) or (e.chosen and "In your seed pouch")
    or (e.built and "Built") or (e.kind == "craft" and "Not enough yet") or nil
  love.graphics.setColor(palette.get(e.action and "wheat_light" or "driftwood"))
  if hint then love.graphics.printf(hint, CX - 150, CY + 112, 300, "center") end
  love.graphics.setColor(palette.get("driftwood"))
  love.graphics.printf("B close", CX - 150, CY + 250, 300, "center")
end

return ocular
