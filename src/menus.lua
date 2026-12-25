-- src/menus.lua: the stove (cook), the tool rack, the farm stand, the
-- mailbox, the general store, the hardware store, the bakery and the
-- apothecary. While one is open the game waits. (The bag
-- and crafting are in the backpack, src/backpack.lua; the calendar is in the
-- journal, src/journal.lua. The old "craft" list here is no longer opened.)
-- Up/down choose, A picks, B closes.

local farm = require("src.farm")
local cellar = require("src.cellar")
local farming = require("data.farming")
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
local CLOTHES = {}                -- slot -> the heading over it in the store
for _, slot in ipairs(wardrobe.slots) do CLOTHES[slot.id] = slot.name end
local bakery = require("src.bakery")
local apothecary = require("src.apothecary")
local freshness = require("src.freshness")
local farmersMarket = require("src.farmers_market")
local marketData = require("data.farmers_market")

-- crops in their fixed order (data/crops.lua row)
local planting = require("src.planting_now")
local cropIds = planting.ids
-- what can go on the stand or in the wheelbarrow: the crops, then goods that
-- aren't crops (honey, beeswax: data/market.lua goods)
local sellIds = {}
for _, id in ipairs(cropIds) do table.insert(sellIds, id) end
local goodsIds = {}
for id in pairs(require("data.market").goods) do table.insert(goodsIds, id) end
table.sort(goodsIds)
for _, id in ipairs(goodsIds) do table.insert(sellIds, id) end
local function sellName(id) return crops[id] and crops[id].name or items[id].name end

local stats = require("src.stats")
local seedlings = require("src.seedlings")
local seedlingData = require("data.seedlings")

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
  for _, r in ipairs(bag.known()) do table.insert(rows, { kind = "craft", recipe = r }) end
  return rows
end

-- The rows of the stove menu: everything that needs cooking
local function stoveRows()
  local rows = {}
  for _, meal in ipairs(meals) do
    if not meal.raw and not meal.found and not meal.baked then table.insert(rows, { kind = "cook", meal = meal }) end
  end
  return rows
end

-- The small heading above each kind of row (short: the details of the chosen
-- row say the rest)
local HEADINGS = { store = "Put in", withdraw = "Take out", place = "Build", eat = "Eat", cook = "Cook",
                   rack = "Carry three big tools", stand = "Put out to sell", takeBack = "Take back",
                   load = "Load for Fivesday market", unload = "Load for Fivesday market",
                   tray = "On the bench", sow = "Sow a tray",
                   order = "Seeds by mail", hen = "Hens by mail", bees = "Bees by mail", plough = "Help from " .. farming.plough.who,
                   buy = "Seeds to take home",
                   material = "Materials", readymade = "Ready-made",
                   bread = "Fresh today", baker = "For Ambrose's baking",
                   herb = "For Farida's remedies" }
local function headingOf(row) return row.heading or HEADINGS[row.kind] or "Craft" end

function menus.rows(state, ctx)
  if state.menu == "cellar" then return cellar.rows(farm, cropIds) end
  if state.menu == "craft" then return bagRows(ctx) end
  if state.menu == "stand" then
    -- produce Thea has picked: carrots are counted on their own
    local rows = {}
    for _, id in ipairs(sellIds) do
      local have = id == "base.carrot" and ctx.carrots or bag.count(id)
      if have > 0 then table.insert(rows, { kind = "stand", crop = id, have = have }) end
    end
    -- anything already on the stand can be taken back
    for _, id in ipairs(sellIds) do
      local out = market.stand[id] or 0
      if out > 0 then
        table.insert(rows, { kind = "takeBack", crop = id, have = out, label = "Take back " .. sellName(id):lower() })
      end
    end
    -- with a wheelbarrow: load it for Fivesday market (src/farmers_market.lua)
    if ctx.hasBarrow then
      for _, id in ipairs(sellIds) do
        local have = id == "base.carrot" and ctx.carrots or bag.count(id)
        if have > 0 then table.insert(rows, { kind = "load", crop = id, have = have }) end
      end
      if #farmersMarket.barrow > 0 then table.insert(rows, { kind = "unload", label = "Unload the wheelbarrow" }) end
    end
    return rows
  end
  if state.menu == "mail" or state.menu == "shop" or state.menu == "catalogue" then
    local rows = {}
    local kind = state.menu == "shop" and "buy" or "order"
    -- by mail you can also hire the neighbour to plough a new field
    if state.menu == "mail" then table.insert(rows, { kind = "plough", label = "Plough a new field" }) end
    if state.menu=="mail" and ctx.henSpace then
      local breeds = require("data.breeds")
      for _,id in ipairs(breeds.order) do
        table.insert(rows, {kind="hen",breed=id,label=breeds.kinds[id].name.." hen"})
      end
    end
    -- and order a colony of honeybees for the hive (src/bees.lua)
    if state.menu == "mail" and ctx.canOrderBees then
      table.insert(rows, { kind = "bees", label = "A colony of honeybees" })
    end
    for _, id in ipairs(cropIds) do table.insert(rows, { kind = kind, crop = id }) end
    -- the general store also sells clothes (data/outfits.lua, src/wardrobe.lua)
    if state.menu == "shop" then
      for _, o in ipairs(wardrobe.clothesFor(ctx.hero)) do
        if not o.found then                       -- (Mum's apron isn't for sale)
          table.insert(rows, { kind = "outfit", outfit = o, hero = ctx.hero, heading = CLOTHES[o.slot] })
        end
      end
    end
    return rows
  end
  if state.menu == "hardware" then
    local rows = {}
    for _, stock in ipairs(hardware.stock) do
      if not stock.recipe or day.reached(stock.recipe.year) then
        table.insert(rows, { kind = stock.item and "material" or "readymade", stock = stock })
      end
    end
    return rows
  end
  if state.menu == "apothecary" then return apothecary.rows() end
  if state.menu == "bakery" then return bakery.rows(ctx.carrots) end
  if state.menu == "cook" then return stoveRows() end
  if state.menu == "bench" then
    -- the potting bench: the trays on it, then what could be sown
    local rows = {}
    for i = 1, seedlingData.benchHolds do
      local t = seedlings.trays[i]
      if t then table.insert(rows, { kind = "tray", crop = seedlings.item(t.crop), tray = t }) end
    end
    for _, id in ipairs(seedlings.kinds) do table.insert(rows, { kind = "sow", crop = id }) end
    return rows
  end
  if state.menu == "rack" then
    -- the big tools: Thea carries three at a time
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
  for _, need in ipairs(meal.needs or {}) do
    if bag.count(need[1]) < need[2] then return false end
  end
  return ctx.carrots >= (meal.carrots or 0) and ctx.water >= (meal.water or 0)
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
  -- the store's list is long: L / R jump from one heading to the next (Tops, Shoes...)
  local jump = (input.wasPressed("nextPage") and 1 or 0) - (input.wasPressed("prevPage") and 1 or 0)
  if state.menu == "shop" and jump ~= 0 then
    local starts, now = {}, 1
    for i, row in ipairs(rows) do
      if i == 1 or headingOf(row) ~= headingOf(rows[i - 1]) then starts[#starts + 1] = i end
      if i <= state.menuIndex then now = #starts end
    end
    state.menuIndex = starts[(now - 1 + jump) % #starts + 1]
  end
  if input.wasPressed("confirm") then
    local row = rows[state.menuIndex]
    if state.menu == "cellar" then
      local c = farm.cellar
      farm.apply{type=row.kind, crop=row.crop, plot=farm.plotAt(c.col,c.row).id}
      -- Keep the same action selected while the two sections change length.
      local nextRows = menus.rows(state, ctx)
      state.menuIndex = math.max(1, math.min(state.menuIndex, #nextRows))
      for i, nextRow in ipairs(nextRows) do
        if nextRow.kind == row.kind and nextRow.crop == row.crop then state.menuIndex = i end
      end
    elseif row.kind == "rack" then
      ctx.onRack(row.tool)
    elseif row.kind == "stand" or row.kind == "takeBack" then
      if row.kind == "stand" then ctx.onPutOut(row.crop) else ctx.onTakeBack(row.crop) end
      -- Keep the same action selected while the two sections change length.
      local nextCtx = setmetatable({ carrots = farm.carrots }, { __index = ctx })
      local nextRows = menus.rows(state, nextCtx)
      state.menuIndex = math.max(1, math.min(state.menuIndex, #nextRows))
      for i, nextRow in ipairs(nextRows) do
        if nextRow.kind == row.kind and nextRow.crop == row.crop then state.menuIndex = i end
      end
    elseif row.kind == "sow" then
      ctx.onSow(row.crop)
    elseif row.kind == "load" then
      ctx.onLoad(row.crop)
    elseif row.kind == "unload" then
      ctx.onUnload()
    elseif row.kind == "order" then
      ctx.onOrder(row.crop)
    elseif row.kind == "plough" then
      ctx.onHirePlough()
    elseif row.kind=="hen" then
      ctx.onOrderHen(row.breed)
    elseif row.kind == "bees" then
      ctx.onOrderBees()
    elseif row.kind == "buy" then
      ctx.onBuy(row.crop)
    elseif row.kind == "outfit" then
      ctx.onOutfit(row.outfit)
    elseif row.kind == "material" or row.kind == "readymade" then
      ctx.onBuyStock(row.stock)
    elseif row.kind == "bread" then
      ctx.onBuyBread(row.bread)
    elseif row.kind == "baker" then
      ctx.onSellBaker(row.crop)
    elseif row.kind == "herb" then
      ctx.onSellHerb(row.herb)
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

local panel = require("src.frame").page      -- a parchment page

local function icon(n, x, y, scale)
  love.graphics.setColor(1, 1, 1)
  sprites.drawToolIcon(n, x, y, 0, scale or 2, scale or 2)
end

-- One row's picture: a tool icon, or a carrot for the raw carrot
local function rowIcon(row, x, y)
  if row.breed then
    require("src.hen_draw").bird(row.breed,x+19,y+36,1.8)
    return
  end
  local o = row.outfit
  if o and o.hat and sprites.hasPainted("base.hats_shop") then
    love.graphics.setColor(1, 1, 1)
    sprites.drawPainted("base.hats_shop", o.hat, 0, x + 19, y + 34, false, 2)
  elseif o and not o.hue and sprites.hasPainted("base.clothes_shop") then
    love.graphics.setColor(1, 1, 1)
    sprites.drawPainted("base.clothes_shop", row.hero .. "_" .. (o.piece or o.sheet)[row.hero], 0, x + 19, y + 42, false, 2)
  elseif o then
    -- a little folded shirt: a square of its colour
    love.graphics.setColor(palette.get(row.outfit.swatch or "lake_light"))
    love.graphics.rectangle("fill", x + 2, y + 4, 34, 30, 6)
    love.graphics.setColor(palette.get("ink", 0.6))
    love.graphics.rectangle("line", x + 2, y + 4, 34, 30, 6)
  elseif row.crop then
    love.graphics.setColor(1, 1, 1)
    sprites.drawProduce(row.crop, x - 6, y - 10, 1.75)
  elseif row.meal and row.meal.raw then
    love.graphics.setColor(1, 1, 1)
    sprites.drawProduce("base.carrot", x - 6, y - 10, 1.75)
  else
    if row.herb then icon(items[row.herb.item].icon, x, y, 2.5) return end
    if row.stock then
      icon(row.stock.item and items[row.stock.item].icon or row.stock.recipe.icon, x, y, 2.5)
      return
    end
    icon(row.kind == "plough" and 1 or row.kind == "bees" and 118 or row.tool and row.tool.icon or row.meal and row.meal.icon or (row.recipe and row.recipe.icon or 11), x, y, 2.5)
  end
end

-- A row's name, with counts and notes like "(carrying)"
local function rowName(row)
  local made = row.recipe or (row.stock and row.stock.recipe)
  local done = made and made.once and bag.built[made.id]
  local name = row.label or (row.herb and items[row.herb.item].name) or (row.outfit and row.outfit.name) or (row.tool and row.tool.name) or (row.crop and sellName(row.crop))
    or (row.stock and (row.stock.item and items[row.stock.item].name or row.stock.recipe.name))
    or (row.meal and row.meal.name or row.recipe.name)
  if row.stock and row.stock.recipe and row.stock.recipe.makes then
    local makes = row.stock.recipe.makes
    if makes[2] > 1 then name = name .. " x" .. makes[2] end
  end
  if row.kind == "stand" or row.kind == "takeBack" or row.kind == "load" or row.kind == "eat" or row.kind == "baker" or row.kind == "herb" then name = name .. "  x" .. row.have end
  if row.kind == "order" or row.kind == "buy" then name = name .. " seeds" end
  if row.kind == "rack" and row.carried then name = name .. "  (carrying)" end
  if done then name = name .. (row.stock and "  (have one)" or "  (built)") end
  return name, done
end

-- The chosen row's details, as coloured text for love.graphics.printf:
-- { colour, "words", colour, "words", ... }. Price or cost first (green
-- when Thea can afford it, red when not), then what it's for.
local function rowDetails(row, ctx)
  local t = {}
  local function add(colour, text) table.insert(t, { palette.get(colour) }); table.insert(t, text) end
  local function money(ok, text) add(ok and "leaf_dark" or "barn_red", text) end
  local soft = "bark"
  local made = row.recipe or (row.stock and row.stock.recipe)
  local done = made and made.once and bag.built[made.id]
  if row.kind == "store" or row.kind == "withdraw" then
    add(soft, row.kind == "store" and "Put one in, oldest first." or "Take one out, oldest first.")
  elseif row.kind == "rack" then
    add(soft, row.tool.about)
  elseif row.kind == "tray" then
    local nights = row.tray.ready - day.number
    add(soft, nights > 0 and ("Ready in " .. nights .. (nights == 1 and " night." or " nights.")) or "Ready to pot up.")
  elseif row.kind == "sow" then
    local have = market.seeds(row.crop)
    money(have >= seedlingData.trayHolds, seedlingData.trayHolds .. " seeds")
    add(soft, ". I have " .. have .. ". A pot sells for "
      .. market.dollars(market.price(seedlings.item(row.crop)).sell) .. ".")
  elseif row.kind == "stand" then
    local p = market.price(row.crop)
    local best = freshness.best(row.crop, day.number)
    add("leaf_dark", market.dollars(p.sell) .. " " .. market.unitText(p))
    local pots = seedlings.cropOf(row.crop)
    if best and not pots then add(soft, ". Newest: " .. best) end
    if pots and not seedlings.wanted(row.crop) then add("barn_red", ". Nobody's planting these now")
    elseif pots and (market.stand[row.crop] or 0) > 0 then add(soft, ". " .. market.stand[row.crop] .. " out") end
    add(soft, pots and ". A puts one out." or ". A puts them all out.")
  elseif row.kind == "takeBack" then
    local p = market.price(row.crop)
    local take = math.min(row.have, p.per)
    if seedlings.cropOf(row.crop) then add(soft, "A takes one pot back.")
    elseif take == p.per and p.per > 1 then add(soft, "A takes " .. take .. " back (one " .. p.unit .. ").")
    else add(soft, "A takes " .. (take == 1 and "one" or take) .. " back.") end
  elseif row.kind == "load" then
    local p = market.price(row.crop)
    add("leaf_dark", "$" .. farmersMarket.price(row.crop) .. " at market " .. market.unitText(p))
    local loaded = farmersMarket.inBarrow(row.crop)
    add(soft, ". Barrow " .. #farmersMarket.barrow .. "/" .. marketData.barrowHolds
      .. (loaded > 0 and (", " .. loaded .. " of these") or "") .. ". A loads one.")
  elseif row.kind == "unload" then
    add(soft, "Put everything in the wheelbarrow back in your bag.")
  elseif row.kind == "outfit" then
    local o = row.outfit
    if wardrobe.isOn(o.id) then add(soft, wardrobe.comesOff(o) and "You're wearing it: A takes it off." or "You're wearing it.")
    elseif wardrobe.owned[o.id] then add(soft, "Yours: A puts it on.")
    else
      local cost = stats.shopPrice(o.price)
      money(ctx.money >= cost, market.dollars(cost))
    end
  elseif row.kind == "order" or row.kind == "buy" then
    local p = market.price(row.crop)
    local cost = row.kind == "buy" and stats.shopPrice(p.packet) or p.packet      -- (no haggling by mail)
    money(ctx.money >= cost, market.dollars(cost))
    local extra = " for " .. p.seeds .. " seeds. You have " .. market.seeds(row.crop) .. "."
    if market.orderedCount(row.crop) > 0 then extra = extra .. " " .. market.orderedCount(row.crop) .. " packet(s) coming." end
    if row.kind == "order" then extra = extra .. " Arrives tomorrow." end
    add(soft, extra)
  elseif row.kind == "bread" then
    local cost = bakery.cost(row.bread)
    money(ctx.money >= cost, market.dollars(cost))
    add(soft, ". +" .. row.meal.energy .. " energy. " .. row.meal.about .. " You have " .. bag.count(row.meal.id) .. ".")
  elseif row.kind == "herb" then
    local room = apothecary.room()
    add("leaf_dark", "$" .. row.herb.price .. " each")
    if room > 0 then add(soft, ". She'll take " .. room .. " more today.")
    else add("barn_red", ". Her jars are full for today.") end
  elseif row.kind == "baker" then
    local room = bakery.room()
    add("leaf_dark", "$" .. bakery.pays(row.crop) .. " " .. market.unitText(market.price(row.crop)))
    if room > 0 then add(soft, ". He'll take " .. room .. " more today.")
    else add("barn_red", ". He has all he needs today.") end
  elseif row.stock then
    local cost = stats.shopPrice(row.stock.price)
    money(done or ctx.money >= cost, market.dollars(cost))
    if row.stock.item then add(soft, ". You have " .. bag.count(row.stock.item) .. ".")
    else
      add(soft, ". " .. (made.about or ""))
      if made.makes and bag.count(made.makes[1]) > 0 then add(soft, " You have " .. bag.count(made.makes[1]) .. ".") end
      if row.kind == "readymade" then add(soft, " (Crafting it is cheaper.)") end
    end
  elseif row.kind=="hen" then
    local breeds = require("data.breeds")
    money(ctx.henSpace>0 and ctx.money>=breeds.price, market.dollars(breeds.price))
    add(soft,". "..breeds.kinds[row.breed].trait..(ctx.henSpace==0 and " Coop full." or " Arrives tomorrow. Room for "..ctx.henSpace.."."))
  elseif row.kind == "bees" then
    local price = require("data.bees").colony.price
    money(ctx.money >= price, "$" .. price)
    add(soft, ". A queen and her workers in a screened box. Arrives tomorrow, ready for the hive.")
  elseif row.kind == "plough" then
    money(ctx.money >= ctx.ploughCost, string.format("$%.2f a tile", ctx.ploughPerTile))
    add(soft, ctx.ploughBooked and ". Booked: the horses come at dawn."
      or ". Stake two corners; the horses plough at dawn.")
  elseif row.kind == "place" then
    add(soft, "Carry it to an empty spot, then press A.")
  elseif row.kind == "eat" then
    add("leaf_dark", "+" .. row.meal.energy .. " energy")
    add(soft, ". " .. row.meal.about)
  elseif row.kind == "cook" then
    local m = row.meal
    local first = true
    local function sep() if not first then add(soft, ", ") end; first = false end
    if (m.carrots or 0) > 0 then sep(); money(ctx.carrots >= m.carrots, m.carrots .. " carrots") end
    for _, need in ipairs(m.needs or {}) do
      local have = bag.count(need[1])
      sep(); money(have >= need[2], items[need[1]].name .. " " .. have .. "/" .. need[2])
    end
    if m.water then sep(); money(ctx.water >= m.water, m.water .. " water") end
    add(soft, ". Gives +" .. m.energy .. " energy.")
  elseif row.recipe then
    for i, need in ipairs(row.recipe.needs) do
      local have = bag.count(need[1])
      if i > 1 then add(soft, ", ") end
      money(have >= need[2], items[need[1]].name .. " " .. have .. "/" .. need[2])
    end
    add(soft, ". " .. (row.recipe.about or ""))
  end
  return t
end

-- Just the words of coloured text (to measure how many lines it needs)
local function plain(t)
  local words = {}
  for i = 2, #t, 2 do table.insert(words, t[i]) end
  return table.concat(words)
end

local function drawList(state, ctx, title)
  local x, y, w, h = 16, 16, screen.W - 32, screen.H - 32
  panel(x, y, w, h)
  local small, body = hud.smallFont, hud.font
  love.graphics.setFont(hud.headFont)
  love.graphics.setColor(palette.get("bark"))
  love.graphics.print(title, x + 24, y + 14)
  local top = y + 14 + hud.headFont:getHeight() + 6

  -- top right: Thea's money in the shops, or what's in her bag
  -- (carrots, wood, stone, fibre, mulch) at the stove and the rack
  local shopping = state.menu == "stand" or state.menu == "mail" or state.menu == "catalogue" or state.menu == "shop" or state.menu == "hardware" or state.menu == "bakery" or state.menu == "apothecary"
  if state.menu == "cellar" then
    love.graphics.setFont(small)
    love.graphics.print("Only food in my bag counts for sales, cooking and tasks.", x + 24, top)
    top = top + small:getHeight() + 8
    if #menus.rows(state, ctx) == 0 then
      love.graphics.print("Nothing to store yet. I'll bring vegetables.", x + 24, top + 8)
    end
  elseif shopping then
    love.graphics.setFont(body)
    love.graphics.setColor(palette.get("bark"))
    love.graphics.printf(market.dollars(ctx.money), x, y + 20, w - 24, "right")
    if state.menu == "stand" then
      local n, value = market.standTotal()
      love.graphics.setFont(small)
      love.graphics.setColor(palette.get("bark"))
      love.graphics.print("On the stand: " .. n .. (n > 0 and ("  (sells tonight for " .. market.dollars(value) .. ")") or ""), x + 24, top)
      top = top + small:getHeight() + 4
    end
  elseif state.menu ~= "bench" then
    local shown = { { 0, ctx.carrots }, { items["base.wood"].icon, bag.count("base.wood") },
      { items["base.stone"].icon, bag.count("base.stone") }, { items["base.fibre"].icon, bag.count("base.fibre") },
      { items["base.mulch"].icon, bag.count("base.mulch") } }
    love.graphics.setFont(small)
    local bx = x + w - 24
    for i = #shown, 1, -1 do     -- from the right edge leftwards
      local s2 = shown[i]
      local count = tostring(s2[2])
      bx = bx - small:getWidth(count)
      love.graphics.setColor(palette.get("ink"))
      love.graphics.print(count, bx, y + 24)
      bx = bx - 34
      if s2[1] == 0 then
        love.graphics.setColor(1, 1, 1)
        sprites.drawProduce("base.carrot", bx - 6, y + 14, 1.6)
      else
        icon(s2[1], bx, y + 22, 1.75)
      end
      bx = bx - 16
    end
  end

  -- the list: where each heading and row goes, measured first, so the
  -- chosen row (which opens up to show its details) can be scrolled into view
  local rows = menus.rows(state, ctx)
  local listTop, listBottom = top + 4, y + h - small:getHeight() - 22
  local textX, textW = x + 84, w - 84 - 30
  local ROW_H = 58
  local layout, at, section = {}, 0, nil
  local selA, selB = 0, 0
  for i, row in ipairs(rows) do
    local heading = headingOf(row)
    if heading ~= section then
      section = heading
      table.insert(layout, { heading = heading, y = at })
      at = at + small:getHeight() + 6
    end
    local item = { row = row, i = i, y = at, h = ROW_H }
    if i == state.menuIndex then
      item.details = rowDetails(row, ctx)
      local _, detailH = hud.wrap(small, plain(item.details), textW)
      item.h = ROW_H + detailH + 6
      selA, selB = at, at + item.h
    end
    table.insert(layout, item)
    at = at + item.h + 4
  end
  local view = listBottom - listTop
  local scroll = math.floor(hud.scrollTo(selA, selB, at, view))

  love.graphics.setFont(small)
  if #rows == 0 and state.menu == "stand" then
    love.graphics.setColor(palette.get("bark"))
    love.graphics.printf("Nothing to sell yet: pick some crops first.", x + 24, listTop + 20, w - 48)
  end
  screen.clip(x, listTop, w, view)
  for _, item in ipairs(layout) do
    local ry = listTop + item.y - scroll
    if ry + (item.h or 40) >= listTop and ry <= listBottom then
      if item.heading then
        love.graphics.setFont(small)
        love.graphics.setColor(palette.get("fence_dark"))
        love.graphics.print(item.heading, x + 24, ry + 2)
      else
        local row = item.row
        if item.details then
          love.graphics.setColor(palette.get("wheat", 0.4))
          love.graphics.rectangle("fill", x + 18, ry, w - 36, item.h, 10)
          love.graphics.setColor(palette.get("wheat_dark"))
          love.graphics.setLineWidth(2)
          love.graphics.rectangle("line", x + 18, ry, w - 36, item.h, 10)
        end
        rowIcon(row, x + 28, ry + 8)
        local name, done = rowName(row)
        love.graphics.setFont(body)
        love.graphics.setColor(palette.get(done and "driftwood" or "ink"))
        love.graphics.print(name, textX, ry + (ROW_H - body:getHeight()) / 2)
        if row.kind == "buy" then
          local hint = planting.labels[planting.group(row.crop)]
          if body:getWidth(name) + 16 + body:getWidth(hint) <= textW then
            love.graphics.print(hint, textX + textW - body:getWidth(hint), ry + (ROW_H - body:getHeight()) / 2)
          end
        end
        if item.details then
          love.graphics.setFont(small)
          love.graphics.setColor(1, 1, 1)      -- (the words carry their own colours)
          love.graphics.printf(item.details, textX, ry + ROW_H - 4, textW, "left")
        end
      end
    end
  end
  screen.clip()
  hud.scrollArrows(x + w - 32, listTop, listBottom, scroll > 0, scroll + view < at)

  love.graphics.setFont(small)
  love.graphics.setColor(palette.get("bark"))
  love.graphics.printf("Up/Down choose   " .. (state.menu == "shop" and "L/R jump   " or "") .. "A " .. (({ cellar = "move one", cook = "cook", bench = "sow", stand = "sell, take back or load", mail = "order", catalogue = "how to order", shop = "buy", hardware = "buy", bakery = "buy or sell", apothecary = "sell" })[state.menu] or "pick") .. "   B close",
    x, y + h - small:getHeight() - 12, w, "center")
end

function menus.draw(state, ctx)
  love.graphics.setColor(palette.get("ink", 0.35))
  love.graphics.rectangle("fill", 0, 0, screen.W, screen.H)
  if state.menu == "cellar" then drawList(state, ctx, "Cold cellar   "..cellar.size(farm.cellar).."/"..farming.cellarCapacity)
  elseif state.menu == "craft" then drawList(state, ctx, "Bag")
  elseif state.menu == "cook" then drawList(state, ctx, "Wood stove")
  elseif state.menu == "bench" then drawList(state, ctx, "Potting bench")
  elseif state.menu == "rack" then drawList(state, ctx, "Tool rack")
  elseif state.menu == "stand" then drawList(state, ctx, "Farm stand")
  elseif state.menu == "mail" then drawList(state, ctx, "Mail order")
  elseif state.menu == "catalogue" then drawList(state, ctx, "Seed catalogue")
  elseif state.menu == "shop" then drawList(state, ctx, "General store")
  elseif state.menu == "hardware" then drawList(state, ctx, "Hardware store")
  elseif state.menu == "bakery" then drawList(state, ctx, "Bakery")
  elseif state.menu == "apothecary" then drawList(state, ctx, "Apothecary") end
end

return menus
