-- src/backpack.lua: Thea's backpack (X). It has three pockets ("tabs"):
-- Bag (food, produce, materials, things to set down), Seeds and Craft.
-- (It replaced the round menu, Hans 2026-12-06. What Thea knows, rather
-- than carries, is in her journal: src/journal.lua, on Start.)
--
-- Controls: L / R change pocket. The D-pad moves around the grid of slots.
-- A uses the chosen thing. B or X closes. The game waits while it's open.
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
local frame = require("src.frame")
local market = require("src.market")

local backpack = {}

-- The grid of slots, in screen pixels (720x720 logical screen)
-- (fewer rows than before: the front pocket's words are bigger, data/ui.lua)
local COLS, ROWS = 6, 3        -- slots across and down (more scroll)
local SLOT, GAP = 80, 10
local GRID_W = COLS * SLOT + (COLS - 1) * GAP
local GRID_X = math.floor((screen.H - GRID_W) / 2)   -- (menus draw in the middle square, screen.H wide)
local GRID_Y = 142
local PACK_X, PACK_Y, PACK_W, PACK_H = 16, 34, screen.H - 32, screen.H - 50
local MATERIALS = { "base.wood", "base.stone", "base.fibre", "base.earth", "base.mulch", "base.compost" }

-- Foraged items (data/items.lua forage = true) that aren't food you eat as
-- found (those are listed with the meals), in a fixed order by icon
local FORAGED = {}
do
  local food = {}
  for _, meal in ipairs(meals) do food[meal.id] = true end
  for id, def in pairs(items) do
    if def.forage and not food[id] then table.insert(FORAGED, id) end
  end
  table.sort(FORAGED, function(a, b) return items[a].icon < items[b].icon end)
end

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
  if not ctx.placing then
    for _,id in ipairs(require("src.decor").order) do
      if bag.count(id)>0 then
        table.insert(list,{name=items[id].name,icon=items[id].icon,about=items[id].about,count=bag.count(id),
          action="Set down",kind="placeDeterrent",placeId=id})
      end
    end
    for _,id in ipairs(require("data.paints").order) do
      if bag.count(id)>0 then
        table.insert(list, {name=items[id].name, count=bag.count(id), icon=items[id].icon,
          about=items[id].about, action="Hold", kind="placeDeterrent", placeId=id})
      end
    end
  end
  if not ctx.placing and bag.count("base.trellis")>0 then
    local id = "base.trellis"
    table.insert(list,{name=items[id].name,icon=items[id].icon,about=items[id].about,count=bag.count(id),
      action="Set down",kind="placeDeterrent",placeId=id})
  end
  if ctx.canPlaceToad then
    table.insert(list,{name="Toad house",icon="base.toad_house",about="Set on open ground. B moves it. A toad may come to the new spot.",
      action="Set down",kind="placeDeterrent",placeId="base.toad_house"})
  end
  if ctx.canPlaceCellar then
    table.insert(list,{name="Cold cellar",icon="base.cellar",about="Set on open ground. Move it with B while empty.",
      action="Set down",kind="placeDeterrent",placeId="base.cellar"})
  end
  if ctx.canPlaceBin then
    table.insert(list,{name="Compost bin",icon="base.compost_bin",about="Set on open ground. Move it with B while empty.",
      action="Set down",kind="placeDeterrent",placeId="base.compost_bin"})
  end
  if not ctx.placing and bag.count("base.finished_compost")>0 then
    local id = "base.finished_compost"
    table.insert(list,{name=items[id].name,icon=items[id].icon,about=items[id].about,count=bag.count(id),
      action="Spread",kind="placeDeterrent",placeId=id})
  end
  if ctx.canPlaceHotel then
    table.insert(list, { name = "Bee hotel", icon = 11, about = "Ready to set down: carry it to an empty spot.",
      action = "Set down", kind = "place" })
  end
  if ctx.canPlaceCoop then
    table.insert(list, {name="Hen coop", icon="base.coop", about="Set it on open ground.",
      action="Set down", kind="placeDeterrent", placeId="base.coop"})
  end
  for _,id in ipairs({"base.egg","base.blue_egg"}) do
    if bag.count(id)>0 then
      table.insert(list, {name=items[id].name, count=bag.count(id), icon=id, about=items[id].about})
    end
  end
  if ctx.canPlaceHive then
    table.insert(list, { name = "Beehive", icon = 118, about = "Ready to set down: near flowers is best.",
      action = "Set down", kind = "placeDeterrent", placeId = "base.beehive" })
  end
  -- scarecrows (and other deterrents) waiting in the bag
  for id, def in pairs(require("data.deterrents")) do
    if bag.count(id) > 0 then
      table.insert(list, { name = def.name, count = bag.count(id), icon = def.icon, about = def.about,
        action = "Set down", kind = "placeDeterrent", placeId = id })
    end
  end
  for _, id in ipairs({ "base.cold_frame", "base.tunnel", "base.insect_net", "base.poly_tunnel" }) do      -- (data/covers.lua)
    if bag.count(id) > 0 then
      local def = require("data.covers")[id]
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
      -- how fresh the newest ones are (src/freshness.lua), for the market
      local best = require("src.freshness").best(c.id, require("src.day").number)
      local fresh = best and (" Newest: " .. best .. ".") or ""
      table.insert(list, { name = c.def.name, count = bag.count(c.id), crop = c.id, about = items[c.id].about .. fresh })
    end
  end
  for _, id in ipairs(MATERIALS) do
    if bag.count(id) > 0 then
      table.insert(list, { name = items[id].name, count = bag.count(id), icon = items[id].icon, about = items[id].about })
    end
  end
  -- foraged things that aren't eaten as they are: sap, spice, sprigs, taps
  for _, id in ipairs(FORAGED) do
    if bag.count(id) > 0 then
      table.insert(list, { name = items[id].name, count = bag.count(id), icon = items[id].icon, crop = items[id].seedlingOf and id, about = items[id].about })
    end
  end
  return list
end

-- What the seed page says about a crop, in a few plain words
local function seedAbout(def)
  local lines = {}
  table.insert(lines, def.flower and "A cut flower, sold in bunches. " .. (def.likes == "warm" and "Loves summer." or "Happiest in spring and autumn.")
    or def.likes == "warm" and "Warm-season: loves summer, killed by frost."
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
      action = ctx.seed ~= c.id and "Choose" or nil, chosen = ctx.seed == c.id })
  end
  return list
end

local function craftEntries()
  local list = {}
  for _, r in ipairs(bag.known()) do
    local built = r.once and bag.built[r.id]
    table.insert(list, { name = r.name, icon = r.icon, crop = r.crop, about = r.about, kind = "craft", recipe = r,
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
function backpack.update(state, input, ctx)
  if input.wasPressed("back") or input.wasPressed("menu") then state.menu = nil; return end
  if input.wasPressed("prevPage") then state.tab = (state.tab - 2) % #TABS + 1; state.menuIndex = 1 end
  if input.wasPressed("nextPage") then state.tab = state.tab % #TABS + 1; state.menuIndex = 1 end
  local list = entriesNow(state, ctx)
  local n = #list
  if n == 0 then return end
  local i = math.max(1, math.min(state.menuIndex, n))
  -- left / right step through the slots; up / down jump a row
  if input.wasPressed("right") then i = i % n + 1 end
  if input.wasPressed("left") then i = (i - 2) % n + 1 end
  if input.wasPressed("down") and i + COLS <= n then i = i + COLS end
  if input.wasPressed("up") and i - COLS >= 1 then i = i - COLS end
  state.menuIndex = i
  if input.wasPressed("confirm") then
    local e = list[i]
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
    sprites.drawProduce(e.crop, x - 12 * scale, y - 14 * scale, scale)
  elseif e.icon then
    sprites.drawToolIcon(e.icon, x - 8 * scale, y - 8 * scale, 0, scale, scale)
  end
end

-- A row of small stitches along a line (the backpack's seams)
local function stitches(x1, y, x2)
  love.graphics.setColor(palette.get("wheat_light", 0.6))
  for x = x1, x2, 12 do love.graphics.rectangle("fill", x, y, 6, 2) end
end

-- The backpack itself: a canvas pack with a leather flap and two buckles.
-- Drawn from plain shapes for now; ChatGPT may paint a proper one later.
local function drawPack()
  local x, y, w, h = PACK_X, PACK_Y, PACK_W, PACK_H
  -- straps peeking out at the top
  love.graphics.setColor(palette.get("fence_dark"))
  love.graphics.rectangle("fill", x + 90, y - 30, 26, 60, 6)
  love.graphics.rectangle("fill", x + w - 116, y - 30, 26, 60, 6)
  -- the canvas body
  love.graphics.setColor(palette.get("driftwood"))
  love.graphics.rectangle("fill", x, y, w, h, 36)
  love.graphics.setColor(palette.get("bark"))
  love.graphics.setLineWidth(4)
  love.graphics.rectangle("line", x, y, w, h, 36)
  -- the inside, where the slots sit
  love.graphics.setColor(palette.get("ink", 0.55))
  love.graphics.rectangle("fill", GRID_X - 14, GRID_Y - 14, GRID_W + 28, ROWS * (SLOT + GAP) + 18, 14)
  -- the leather flap across the top, with the pocket names on it
  love.graphics.setColor(palette.get("fence_dark"))
  love.graphics.rectangle("fill", x + 14, y + 10, w - 28, 80, 26)
  stitches(x + 40, y + 18, x + w - 46)
  stitches(x + 40, y + 80, x + w - 46)
  -- two buckles
  for _, bx in ipairs({ x + 44, x + w - 44 }) do
    love.graphics.setColor(palette.get("wheat_dark"))
    love.graphics.rectangle("line", bx - 12, y + 58, 24, 20, 4)
  end
end

function backpack.draw(state, ctx)
  local small, body = hud.smallFont, hud.font
  local list, tab = entriesNow(state, ctx)
  love.graphics.setColor(palette.get("ink", 0.45))
  love.graphics.rectangle("fill", 0, 0, screen.W, screen.H)
  drawPack()

  -- the pockets, across the flap: L and R move between them
  love.graphics.setFont(body)
  local tabW = 150
  local left = screen.W / 2 - tabW * #TABS / 2
  local tabY = PACK_Y + 50 - body:getHeight() / 2
  for i, t in ipairs(TABS) do
    local x = left + (i - 1) * tabW
    local on = i == state.tab
    love.graphics.setColor(palette.get(on and "wheat_light" or "fence_light", on and 1 or 0.7))
    love.graphics.printf(t.name, x, tabY, tabW, "center")
    if on then love.graphics.rectangle("fill", x + 35, tabY + body:getHeight() + 1, tabW - 70, 3) end
  end
  love.graphics.setFont(small)
  love.graphics.setColor(palette.get("fence_light"))
  love.graphics.print("L", left - 30, tabY + 4)
  love.graphics.print("R", left + tabW * #TABS + 14, tabY + 4)

  local n = #list
  if n == 0 then
    love.graphics.setFont(body)
    love.graphics.setColor(palette.get("sand_light"))
    love.graphics.printf(tab.empty or "Nothing here yet.", GRID_X + 20, GRID_Y + 80, GRID_W - 40, "center")
    return
  end
  local sel = math.max(1, math.min(state.menuIndex, n))

  -- the slots, in rows; long lists scroll so the chosen row shows
  local selRow = math.floor((sel - 1) / COLS)
  local firstRow = math.max(0, selRow - ROWS + 1)
  for i, e in ipairs(list) do
    local r = math.floor((i - 1) / COLS) - firstRow
    if r >= 0 and r < ROWS then
      local c = (i - 1) % COLS
      local x, y = GRID_X + c * (SLOT + GAP), GRID_Y + r * (SLOT + GAP)
      local on = i == sel
      frame.chip(x, y, SLOT, SLOT)
      if on or e.chosen then      -- red: chosen now; green: the seed in her pouch
        love.graphics.setColor(palette.get(on and "barn_red" or "leaf"))
        love.graphics.setLineWidth(4)
        love.graphics.rectangle("line", x + 1, y + 1, SLOT - 2, SLOT - 2, 11)
      end
      picture(e, x + SLOT / 2, y + SLOT / 2 - 4, on and 2.8 or 2.4)
      if e.count then
        love.graphics.setFont(small)
        local cy = y + SLOT - small:getHeight() - 1
        love.graphics.setColor(palette.get("cream"))      -- a pale edge, so it reads over the picture
        love.graphics.printf(tostring(e.count), x + 1, cy + 1, SLOT - 6, "right")
        love.graphics.setColor(palette.get("ink"))
        love.graphics.printf(tostring(e.count), x, cy, SLOT - 6, "right")
      end
    end
  end
  local lastRow = math.floor((n - 1) / COLS)
  hud.scrollArrows(GRID_X + GRID_W + 34, GRID_Y, GRID_Y + ROWS * (SLOT + GAP) - GAP,
    firstRow > 0, firstRow + ROWS - 1 < lastRow, "wheat_light")

  -- the front pocket: the chosen thing, its name and what it's for
  local e = list[sel]
  local px, py = PACK_X + 24, GRID_Y + ROWS * (SLOT + GAP) + 22
  local pw, ph = PACK_W - 48, PACK_Y + PACK_H - 14 - py
  frame.chip(px, py, pw, ph)
  picture(e, px + 44, py + 62, 3.2)
  love.graphics.setFont(body)
  love.graphics.setColor(palette.get("ink"))
  local title = e.name .. (e.count and ("  x" .. e.count) or "")
  if e.kind == "seed" then title = e.name .. ": " .. e.count .. " seeds" end
  local tx, tw = px + 92, pw - 92 - 18
  love.graphics.print(title, tx, py + 16)
  love.graphics.setFont(small)
  local y = py + 18 + body:getHeight()
  local hintY = py + ph - small:getHeight() - 12
  if e.needs then
    -- a recipe: what it needs, green when there's enough
    local t = {}
    for i, need in ipairs(e.needs) do
      if i > 1 then table.insert(t, { palette.get("bark") }); table.insert(t, ",  ") end
      table.insert(t, { palette.get(bag.have(need[1]) >= need[2] and "leaf_dark" or "barn_red") })
      table.insert(t, items[need[1]].name .. " " .. bag.have(need[1]) .. "/" .. need[2])
    end
    love.graphics.setColor(1, 1, 1)      -- (the words carry their own colours)
    love.graphics.printf(t, tx, y, tw)
    local words = {}
    for i = 2, #t, 2 do table.insert(words, t[i]) end
    local _, needsH = hud.wrap(small, table.concat(words), tw)
    y = y + needsH + 4
  end
  -- what it's for (cut off at the hint line if it's very long)
  love.graphics.setColor(palette.get("bark"))
  screen.clip(px, y, pw, hintY - y - 2)
  love.graphics.printf(e.about or "", tx, y, tw)
  screen.clip()

  -- what A does (or why it doesn't), and how to close
  local hint = e.action and ("A  " .. e.action) or (e.chosen and "In your seed pouch")
    or (e.built and "Built") or (e.kind == "craft" and "Not enough yet") or nil
  love.graphics.setColor(palette.get(e.action and "barn_red" or "driftwood"))
  if hint then love.graphics.print(hint, tx, hintY) end
  love.graphics.setColor(palette.get("driftwood"))
  love.graphics.printf("B close", px, hintY, pw - 22, "right")
end

return backpack
