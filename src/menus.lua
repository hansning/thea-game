-- src/menus.lua: the stove (cook), the tool rack, the farm stand, the
-- mailbox, the general store and the hardware store. While one is open the game waits. (The bag
-- and crafting are in the backpack, src/backpack.lua; the calendar is in the
-- journal, src/journal.lua. The old "craft" list here is no longer opened.)
-- Up/down choose, A picks, B closes.

local screen = require("src.screen")
local palette = require("data.palette")
local items = require("data.items")
local meals = require("data.meals")
local calendar = require("data.calendar")
local animals = require("data.animals")
local sprites = require("src.sprites")
local bag = require("src.bag")
local day = require("src.day")
local weather = require("src.weather")
local insects = require("src.insects")
local hud = require("src.hud")
local crops = require("data.crops")
local market = require("src.market")
local hardware = require("data.hardware")
local wardrobe = require("src.wardrobe")
local freshness = require("src.freshness")
local farmersMarket = require("src.farmers_market")
local marketData = require("data.farmers_market")

-- crops in their fixed order (data/crops.lua row)
local cropIds = {}
for id in pairs(crops) do table.insert(cropIds, id) end
table.sort(cropIds, function(a, b) return crops[a].row < crops[b].row end)

local menus = {}

-- The rows of the bag menu: food you can eat right now, then the recipes.
-- ctx.carrots = carrots picked so far.
local function bagRows(ctx)
  local rows = {}
  if ctx.canPlaceHotel then table.insert(rows, { kind = "place", label = "Set down the bee hotel" }) end
  for _, meal in ipairs(meals) do
    local have = meal.raw and ctx.carrots or bag.count(meal.id)
    if have > 0 then table.insert(rows, { kind = "eat", meal = meal, have = have }) end
  end
  for _, r in ipairs(bag.recipes) do table.insert(rows, { kind = "craft", recipe = r }) end
  return rows
end

-- The rows of the stove menu: everything that needs cooking
local function stoveRows()
  local rows = {}
  for _, meal in ipairs(meals) do
    if not meal.raw then table.insert(rows, { kind = "cook", meal = meal }) end
  end
  return rows
end

function menus.rows(state, ctx)
  if state.menu == "craft" then return bagRows(ctx) end
  if state.menu == "stand" then
    -- produce Thea has picked: carrots are counted on their own
    local rows = {}
    for _, id in ipairs(cropIds) do
      local have = id == "base.carrot" and ctx.carrots or bag.count(id)
      if have > 0 then table.insert(rows, { kind = "stand", crop = id, have = have }) end
    end
    -- with a wheelbarrow: load it for Saturday market (src/farmers_market.lua)
    if ctx.hasBarrow then
      for _, id in ipairs(cropIds) do
        local have = id == "base.carrot" and ctx.carrots or bag.count(id)
        if have > 0 then table.insert(rows, { kind = "load", crop = id, have = have }) end
      end
      if #farmersMarket.barrow > 0 then table.insert(rows, { kind = "unload", label = "Unload the wheelbarrow" }) end
    end
    return rows
  end
  if state.menu == "mail" or state.menu == "shop" then
    local rows = {}
    local kind = state.menu == "shop" and "buy" or "order"
    -- by mail you can also hire the neighbour to plough a new field
    if state.menu == "mail" then table.insert(rows, { kind = "plough", label = "Plough a new field" }) end
    for _, id in ipairs(cropIds) do table.insert(rows, { kind = kind, crop = id }) end
    -- the general store also sells clothes (data/outfits.lua, src/wardrobe.lua)
    if state.menu == "shop" then
      for _, o in ipairs(wardrobe.outfits) do table.insert(rows, { kind = "outfit", outfit = o }) end
    end
    return rows
  end
  if state.menu == "hardware" then
    local rows = {}
    for _, stock in ipairs(hardware.stock) do
      table.insert(rows, { kind = stock.item and "material" or "readymade", stock = stock })
    end
    return rows
  end
  if state.menu == "cook" then return stoveRows() end
  if state.menu == "rack" then
    -- the big tools: Thea carries two at a time
    local rows = {}
    for _, t in ipairs(ctx.tools) do
      if t.size == "big" and (not ctx.owned or ctx.owned(t)) then
        local carried = false
        for _, id in ipairs(ctx.carried) do if id == t.id then carried = true end end
        table.insert(rows, { kind = "rack", tool = t, carried = carried })
      end
    end
    return rows
  end
  return {}
end

-- Does Thea have what this meal needs? (ctx.carrots, ctx.water)
function menus.canCook(meal, ctx)
  return ctx.carrots >= meal.carrots and ctx.water >= (meal.water or 0)
end

-- ctx has carrots and water, and these functions from main.lua:
--   onCraft(recipe), onEat(meal), onCook(meal), onNewFarm()
function menus.update(state, input, ctx)
  if input.wasPressed("back") or (state.menu == "craft" and input.wasPressed("menu")) then
    state.menu = nil
    return
  end
  local rows = menus.rows(state, ctx)
  local n = #rows
  if n == 0 then return end
  state.menuIndex = math.min(state.menuIndex, n)
  if input.wasPressed("up") then state.menuIndex = (state.menuIndex - 2) % n + 1 end
  if input.wasPressed("down") then state.menuIndex = state.menuIndex % n + 1 end
  if input.wasPressed("confirm") then
    local row = rows[state.menuIndex]
    if row.kind == "rack" then
      ctx.onRack(row.tool)
    elseif row.kind == "stand" then
      ctx.onPutOut(row.crop)
    elseif row.kind == "load" then
      ctx.onLoad(row.crop)
    elseif row.kind == "unload" then
      ctx.onUnload()
    elseif row.kind == "order" then
      ctx.onOrder(row.crop)
    elseif row.kind == "plough" then
      ctx.onHirePlough()
    elseif row.kind == "buy" then
      ctx.onBuy(row.crop)
    elseif row.kind == "outfit" then
      ctx.onOutfit(row.outfit)
    elseif row.kind == "material" or row.kind == "readymade" then
      ctx.onBuyStock(row.stock)
    elseif row.kind == "place" then
      state.menu = nil
      ctx.onPlaceHotel()
    elseif row.kind == "eat" then
      ctx.onEat(row.meal)
    elseif row.kind == "cook" and menus.canCook(row.meal, ctx) then
      ctx.onCook(row.meal)
    elseif row.kind == "craft" and bag.craft(row.recipe) then
      state.menu = nil
      ctx.onCraft(row.recipe)
    end
  end
end

local function panel(x, y, w, h)
  love.graphics.setColor(palette.get("ink", 0.88))
  love.graphics.rectangle("fill", x, y, w, h, 14)
  love.graphics.setColor(palette.get("wheat_dark"))
  love.graphics.setLineWidth(2)
  love.graphics.rectangle("line", x, y, w, h, 14)
end

local function icon(n, x, y, scale)
  love.graphics.setColor(1, 1, 1)
  sprites.drawToolIcon(n, x, y, 0, scale or 2, scale or 2)
end

-- One row's picture: a tool icon, or a carrot for the raw carrot
local function rowIcon(row, x, y)
  if row.outfit then
    -- a little folded shirt: a square of its colour
    love.graphics.setColor(palette.get(row.outfit.swatch or "lake_light"))
    love.graphics.rectangle("fill", x + 2, y + 4, 34, 30, 6)
    love.graphics.setColor(palette.get("ink", 0.6))
    love.graphics.rectangle("line", x + 2, y + 4, 34, 30, 6)
  elseif row.crop then
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(sprites.cropsImage, sprites.crops[crops[row.crop].row][4], x - 6, y - 10, 0, 1.75, 1.75)
  elseif row.meal and row.meal.raw then
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(sprites.carrotImage, sprites.carrot[3], x - 4, y - 6, 0, 1.75, 1.75)
  else
    if row.stock then
      icon(row.stock.item and items[row.stock.item].icon or row.stock.recipe.icon, x, y, 2.5)
      return
    end
    icon(row.kind == "plough" and 1 or row.tool and row.tool.icon or row.meal and row.meal.icon or (row.recipe and row.recipe.icon or 11), x, y, 2.5)
  end
end

local function drawList(state, ctx, title)
  local x, y, w, h = 60, 70, 600, 580
  panel(x, y, w, h)
  love.graphics.setFont(hud.font)
  love.graphics.setColor(palette.get("wheat_light"))
  love.graphics.print(title, x + 24, y + 16)
  -- what's in the bag (and carrots, and water in the can)
  local bx = x + 210
  local shown = { { 0, ctx.carrots }, { items["base.wood"].icon, bag.count("base.wood") },
    { items["base.stone"].icon, bag.count("base.stone") }, { items["base.fibre"].icon, bag.count("base.fibre") },
    { items["base.mulch"].icon, bag.count("base.mulch") } }
  if state.menu == "stand" or state.menu == "mail" or state.menu == "shop" or state.menu == "hardware" then
    shown = {}   -- money instead of materials
    love.graphics.setColor(palette.get("wheat_light"))
    local line = market.dollars(ctx.money)
    if state.menu == "stand" then
      local n, value = market.standTotal()
      line = line .. "     On the stand: " .. n .. (n > 0 and (" (sells tonight for " .. market.dollars(value) .. ")") or "")
    end
    love.graphics.print(line, x + 210, y + 16)
  end
  for _, s2 in ipairs(shown) do
    if s2[1] == 0 then
      love.graphics.setColor(1, 1, 1)
      love.graphics.draw(sprites.carrotImage, sprites.carrot[3], bx - 4, y + 8, 0, 1.3, 1.3)
    else
      icon(s2[1], bx, y + 14, 1.75)
    end
    love.graphics.setColor(palette.get("cream"))
    love.graphics.print(tostring(s2[2]), bx + 32, y + 16)
    bx = bx + 76
  end

  local rows = menus.rows(state, ctx)
  local section
  local ry = y + 60
  -- long lists scroll: show VISIBLE rows around the chosen one
  local VISIBLE = 7
  local first = math.max(1, math.min(state.menuIndex - 3, #rows - VISIBLE + 1))
  love.graphics.setFont(hud.smallFont)
  love.graphics.setColor(palette.get("sand_light"))
  if #rows == 0 and state.menu == "stand" then
    love.graphics.print("Nothing to sell yet: pick some crops first.", x + 24, ry)
  end
  if first > 1 then love.graphics.print("more above", x + w - 110, y + 44) end
  if first + VISIBLE <= #rows then love.graphics.print("more below", x + w - 110, y + h - 54) end
  for i, row in ipairs(rows) do
   if i >= first and i < first + VISIBLE then
    -- a small heading when the kind of row changes
    local heading = ({ place = "Build", eat = "Eat", cook = "Cook",
                       rack = "Carry two big tools", stand = "Put out to sell (A puts them all out)",
                       load = "Load the wheelbarrow for Saturday market (A loads one)",
                       unload = "Load the wheelbarrow for Saturday market (A loads one)",
                       order = "Seed packets by mail (they arrive tomorrow)",
                       plough = "Farm help from the neighbour",
                       buy = "Seed packets to take home today",
                       outfit = "Clothes (A buys, or puts on one you own)",
                       material = "Materials",
                       readymade = "Ready-made (crafting it yourself is cheaper)" })[row.kind] or "Craft"
    if heading ~= section then
      section = heading
      love.graphics.setFont(hud.smallFont)
      love.graphics.setColor(palette.get("wheat"))
      love.graphics.print(heading, x + 24, ry)
      ry = ry + 22
    end
    local selected = i == state.menuIndex
    if selected then
      love.graphics.setColor(palette.get("bark", 0.9))
      love.graphics.rectangle("fill", x + 14, ry, w - 28, 58, 10)
      love.graphics.setColor(palette.get("wheat_light"))
      love.graphics.rectangle("line", x + 14, ry, w - 28, 58, 10)
    end
    rowIcon(row, x + 26, ry + 9)
    local made = row.recipe or (row.stock and row.stock.recipe)
    local done = made and made.once and bag.built[made.id]
    love.graphics.setFont(hud.font)
    love.graphics.setColor(palette.get(done and "driftwood" or "cream"))
    local name = row.label or (row.outfit and row.outfit.name) or (row.tool and row.tool.name) or (row.crop and crops[row.crop].name)
      or (row.stock and (row.stock.item and items[row.stock.item].name or row.stock.recipe.name))
      or (row.meal and row.meal.name or row.recipe.name)
    if row.stock and row.stock.recipe and row.stock.recipe.makes then
      local makes = row.stock.recipe.makes
      if makes[2] > 1 then name = name .. "  x" .. makes[2] end
      if bag.count(makes[1]) > 0 then name = name .. "  (have " .. bag.count(makes[1]) .. ")" end
    end
    if row.kind == "stand" or row.kind == "load" then name = name .. "  x" .. row.have end
    if row.kind == "load" and farmersMarket.inBarrow(row.crop) > 0 then
      name = name .. "  (" .. farmersMarket.inBarrow(row.crop) .. " loaded)"
    end
    if row.kind == "order" or row.kind == "buy" then name = name .. " seeds" end
    if row.kind == "rack" then name = name .. (row.carried and "  (carrying)" or "") end
    if row.kind == "eat" then name = name .. "  x" .. row.have end
    if done then name = name .. (row.stock and "  (you have one)" or "  (built)") end
    love.graphics.print(name, x + 76, ry + 4)
    love.graphics.setFont(hud.smallFont)
    love.graphics.setColor(palette.get("sand_light"))
    -- second line: what it gives, or what it needs
    local nx = x + 76
    if row.kind == "rack" then
      love.graphics.print(row.tool.about, nx, ry + 32)
    elseif row.kind == "stand" then
      local p = market.price(row.crop)
      local best = freshness.best(row.crop, day.number)
      love.graphics.print(market.dollars(p.sell) .. " " .. market.unitText(p) .. (best and ("   newest: " .. best) or ""), nx, ry + 32)
    elseif row.kind == "load" then
      local p = market.price(row.crop)
      love.graphics.print("$" .. farmersMarket.price(row.crop) .. " at market " .. market.unitText(p)
        .. "   barrow " .. #farmersMarket.barrow .. "/" .. marketData.barrowHolds, nx, ry + 32)
    elseif row.kind == "unload" then
      love.graphics.print("Put everything in it back in your bag", nx, ry + 32)
    elseif row.kind == "outfit" then
      local o = row.outfit
      if wardrobe.worn == o.id then
        love.graphics.print("Wearing it", nx, ry + 32)
      elseif wardrobe.owned[o.id] then
        love.graphics.print("Yours: A to put it on", nx, ry + 32)
      else
        love.graphics.setColor(palette.get(ctx.money >= o.price and "sprout" or "apple"))
        love.graphics.print("$" .. o.price, nx, ry + 32)
      end
    elseif row.kind == "order" or row.kind == "buy" then
      local p = market.price(row.crop)
      love.graphics.setColor(palette.get(ctx.money >= p.packet and "sprout" or "apple"))
      love.graphics.print("$" .. p.packet, nx, ry + 32)
      love.graphics.setColor(palette.get("sand_light"))
      local extra = "  You have " .. market.seeds(row.crop)
      if market.orderedCount(row.crop) > 0 then extra = extra .. ", " .. market.orderedCount(row.crop) .. " packet(s) coming" end
      love.graphics.print("for " .. p.seeds .. " seeds." .. extra, nx + 40, ry + 32)
    elseif row.stock then
      love.graphics.setColor(palette.get(done and "driftwood" or ctx.money >= row.stock.price and "sprout" or "apple"))
      love.graphics.print("$" .. row.stock.price, nx, ry + 32)
      love.graphics.setColor(palette.get("sand_light"))
      love.graphics.print(row.stock.item and ("You have " .. bag.count(row.stock.item) .. ".") or made.about, nx + 48, ry + 32)
    elseif row.kind == "plough" then
      love.graphics.setColor(palette.get(ctx.money >= ctx.ploughCost and "sprout" or "apple"))
      love.graphics.print(string.format("$%.2f a tile", ctx.ploughPerTile), nx, ry + 32)
      love.graphics.setColor(palette.get("sand_light"))
      love.graphics.print(ctx.ploughBooked and "Booked: the horses come at dawn."
        or "Stake two corners; horses plough at dawn.", nx + 130, ry + 32)
    elseif row.kind == "place" then
      love.graphics.print("Carry it to an empty spot, then press A", nx, ry + 32)
    elseif row.kind == "eat" then
      love.graphics.setColor(palette.get("sprout"))
      love.graphics.print("+" .. row.meal.energy .. " energy", nx, ry + 32)
      love.graphics.setColor(palette.get("sand_light"))
      love.graphics.print(row.meal.about, nx + 110, ry + 32)
    elseif row.kind == "cook" then
      local m = row.meal
      love.graphics.setColor(palette.get(ctx.carrots >= m.carrots and "sprout" or "apple"))
      love.graphics.print(m.carrots .. " carrots", nx, ry + 32)
      if m.water then
        love.graphics.setColor(palette.get(ctx.water >= m.water and "sprout" or "apple"))
        love.graphics.print(m.water .. " water", nx + 90, ry + 32)
      end
      love.graphics.setColor(palette.get("sand_light"))
      love.graphics.print("gives +" .. m.energy .. " energy", nx + (m.water and 170 or 90), ry + 32)
    else
      for _, need in ipairs(row.recipe.needs) do
        local have = bag.count(need[1])
        icon(items[need[1]].icon, nx, ry + 30, 1.25)
        love.graphics.setColor(palette.get(have >= need[2] and "sprout" or "apple"))
        love.graphics.print(have .. "/" .. need[2], nx + 22, ry + 32)
        nx = nx + 74
      end
      love.graphics.setColor(palette.get("sand_light"))
      love.graphics.print(row.recipe.about, nx + 6, ry + 32)
    end
    ry = ry + 64
   end
  end
  love.graphics.setFont(hud.smallFont)
  love.graphics.setColor(palette.get("sand_light"))
  love.graphics.printf("Up / Down choose    A " .. (({ cook = "cook", stand = "put out or load", mail = "order", shop = "buy", hardware = "buy" })[state.menu] or "pick") .. "    B close",
    x, y + h - 30, w, "center")
end

function menus.draw(state, ctx)
  love.graphics.setColor(palette.get("ink", 0.35))
  love.graphics.rectangle("fill", 0, 0, screen.W, screen.H)
  if state.menu == "craft" then drawList(state, ctx, "Bag")
  elseif state.menu == "cook" then drawList(state, ctx, "Wood stove")
  elseif state.menu == "rack" then drawList(state, ctx, "Tool rack")
  elseif state.menu == "stand" then drawList(state, ctx, "Farm stand")
  elseif state.menu == "mail" then drawList(state, ctx, "Seed catalogue")
  elseif state.menu == "shop" then drawList(state, ctx, "General store")
  elseif state.menu == "hardware" then drawList(state, ctx, "Hardware store") end
end

return menus
