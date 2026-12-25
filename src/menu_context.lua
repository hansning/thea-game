local farm = require("src.farm")
local player = require("src.player")
local villagers = require("src.villagers")
local day = require("src.day")
local hens = require("src.hens")
local bees = require("src.bees")              -- the beehive: honey, wax, pollination
local bag = require("src.bag")
local quests = require("src.quests")
local stats = require("src.stats")            -- Thea's own stats and skills
local crops = require("data.crops")
local beeData = require("data.bees")
local market = require("src.market")
local freshness = require("src.freshness")
local farmersMarket = require("src.farmers_market")
local marketData = require("data.farmers_market")
local testing = require("data.testing")
local deterrentDefs = require("data.deterrents")
local tins = require("data.paints").tins
local items = require("data.items")
local tools = require("data.tools")
local farming = require("data.farming")
local wardrobe = require("src.wardrobe")
local apothecary = require("src.apothecary")  -- Farida, and the plants she buys
local bakery = require("src.bakery")          -- Ambrose's bread, and what he buys

return function(game)
local state = game.state

-- Eat something from the bag (or a raw carrot) for energy
local function onEat(meal)
  if meal.raw then farm.carrots = farm.carrots - 1 else bag.take(meal.id) end
  local before = player.energy
  player.energy = math.min(stats.energyMax(), player.energy + meal.energy)
  state.menu = nil
  game.say("Yum! " .. meal.name .. ": +" .. math.floor(player.energy - before) .. " energy.")
end

-- Cook a meal at the stove: it goes in the bag to eat later
local function onCook(meal)
  farm.carrots = farm.carrots - (meal.carrots or 0)
  for _, need in ipairs(meal.needs or {}) do bag.take(need[1], need[2]) end
  state.water = state.water - (meal.water or 0)
  bag.add(meal.id)
  state.menu = nil
  quests.event("cook", meal.id)
  game.say("I cooked " .. meal.name:lower() .. "! It's in my backpack for later (X), +" .. meal.energy .. " energy.")
end

-- What the menus need to know and do
local function menuContext()
  return { hero = state.hero or "thea", carrots = farm.carrots, water = state.water, seed = state.seed, money = market.money,
           onPutOut = function(cropId)
             game.syncFreshness()
             local n
             if cropId == "base.carrot" then n = farm.carrots; farm.carrots = 0
             elseif require("src.seedlings").cropOf(cropId) then n = 1; bag.take(cropId, 1)      -- one pot at a time: some may be for planting
             else n = bag.count(cropId); bag.take(cropId, n) end
             market.putOut(cropId, n, freshness.take(cropId, n))
             local p = market.price(cropId)
             local b, rest = market.bunches(cropId, market.stand[cropId])
             local name = (crops[cropId] or items[cropId]).name:lower()   -- a crop, or honey
             if not require("src.seedlings").wanted(cropId) then
               game.say("I can put it out, but nobody's planting " .. name .. "s at this time of year.")
             elseif b == 0 then
               game.say(n .. " " .. name .. " on the stand. It takes " .. p.per .. " to make " .. market.dollars(p.sell) .. ", so I'd better add more.")
             else
               game.say(name:sub(1, 1):upper() .. name:sub(2) .. " on the stand: " .. b .. " at " .. market.dollars(p.sell) .. " "
                 .. market.unitText(p) .. ". They should sell overnight." .. (rest > 0 and (" (" .. rest .. " wait for more)") or ""))
             end
           end,
           onTakeBack = function(cropId)
             game.syncFreshness()
             local n, parts = market.takeBack(cropId)
             if n == 0 then return end
             if cropId == "base.carrot" then farm.carrots = farm.carrots + n
             else bag.add(cropId, n) end
             for _, b in ipairs(parts) do freshness.putBack(cropId, b.day, b.n, b.cold) end
             local name = (crops[cropId] or items[cropId]).name:lower()
             game.say("I'll hang on to these after all (" .. name .. " x" .. n .. ").")
           end,
           onSow = function(cropId)
             local nights, why = require("src.seedlings").sow(cropId)
             if nights then
               game.say("A tray of " .. crops[cropId].name:lower() .. ", tucked in. They should be up in "
                 .. (nights == 1 and "a night." or nights .. " nights."))
             elseif why == "full" then game.say("The bench is full. These trays need their time first.")
             else game.say("A tray takes " .. require("data.seedlings").trayHolds .. " seeds. I could order more at the mailbox.") end
           end,
           hasBarrow = bag.built["base.wheelbarrow"],
           onLoad = function(cropId)
             game.syncFreshness()
             local ok, why = farmersMarket.load(cropId, true, day.number)
             local p = market.price(cropId)
             if ok then
               game.syncFreshness()
               game.say("Loaded " .. farmersMarket.phrase(cropId, 1) .. ". The wheelbarrow holds "
                 .. #farmersMarket.barrow .. " of " .. marketData.barrowHolds .. ".")
             elseif why == "full" then
               game.say("The wheelbarrow's full.")
             else
               game.say("It takes " .. p.per .. " " .. (crops[cropId] or items[cropId]).name:lower() .. " to make one " .. p.unit .. ".")
             end
           end,
           onUnload = function()
             local n = #farmersMarket.barrow
             farmersMarket.unloadAll()
             game.say("I unload " .. n .. " back into my bag.")
           end,
           onOrder = function(cropId)
             if state.menu == "catalogue" then          -- (only reading, at the kitchen table)
               game.say("I can post an order for these at the mailbox, by the farm stand.")
               return
             end
             if market.order(cropId) then
               game.say("Ordered " .. crops[cropId].name:lower() .. " seeds. They should come in the mail tomorrow.")
             else
               game.say("Not enough money yet. I should sell some produce at the farm stand.")
             end
           end,
           onBuy = function(cropId)
             if market.buy(cropId) then
               game.say(villagers.keeperOf(1).def.name .. " wraps a packet of " .. crops[cropId].name:lower() .. " seeds. Into my bag.")
             else
               game.say("Not enough money yet. I should sell some produce at the farm stand.")
             end
           end,
           onOutfit = function(outfit)
             local words = outfit.say or outfit.name:lower()
             local result = wardrobe.choose(outfit.id, market, state.hero)
             if result == "bought" then
               game.say(villagers.keeperOf(1).def.name .. " folds the " .. words .. " into brown paper. "
                 .. game.heroName() .. " puts it on.")
             elseif result == "off" then
               game.say(game.heroName() .. " takes the " .. words .. " off.")
             elseif result == "worn" then
               game.say(game.heroName() .. (wardrobe.comesOff(outfit) and " puts on the " or " changes into the ") .. words .. ".")
             else
               game.say("Not enough money yet. I should sell some produce at the farm stand.")
             end
           end,
           onBuyStock = function(row)
             local ok, why = market.buyStock(row)
             if not ok then
               game.say(why == "have" and "I already have one of those."
                 or "Too dear for me. Everything here is handmade... I'd be better off making it myself.")
               return
             end
             local r = row.recipe
             if r and (r.once or deterrentDefs[r.id]) then
               game.onCraft(r)                                -- same as making it: fill the can, set it down...
               if state.placing then state.menu = nil end
             else
               local id = row.item or r.makes[1]
               game.say("Bought " .. (row.item and items[id].name:lower() or r.name:lower()) .. " for " .. market.dollars(stats.shopPrice(row.price))
                 .. ". I have " .. bag.count(id) .. ".")
             end
           end,
           onBuyBread = function(bread)
             local name = items[bread.meal].name:lower()
             if bakery.buy(bread) then game.say("One " .. name .. ", still warm. Into my backpack for later (X).")
             else game.say("Not enough money yet. I could sell Ambrose some vegetables.") end
           end,
           onSellBaker = function(cropId)
             game.syncFreshness()                 -- (spoiled ones go to the compost first)
             local p, name = market.price(cropId), crops[cropId].name:lower()
             local paid, why = bakery.sell(cropId)
             game.syncFreshness()
             if paid then game.say("Ambrose pays $" .. paid .. ". My " .. name .. " in tomorrow's baking!")
             elseif why == "full" then game.say("Ambrose has all he can bake today. I'll come back tomorrow.")
             else game.say("Ambrose wants " .. p.per .. " " .. name .. " at a time. I need a few more.") end
           end,
           onSellHerb = function(herb)
             game.syncFreshness()                 -- (wilted ones go to the compost first)
             local ok, why = apothecary.sell(herb)
             game.syncFreshness()
             if ok then
               game.say("Farida pays $" .. herb.price .. ". \"" .. herb.says .. "\"")
               if #apothecary.rows() == 0 then state.menu = nil end
             elseif why == "full" then game.say("Farida's jars are full. I'll come back tomorrow.")
             else game.say("Oh. The last of those had wilted.") end
           end,
           ploughCost = farming.plough.minCost, ploughPerTile = farming.plough.perTile, ploughBooked = state.ploughOrder ~= nil,
           onHirePlough = function()
             if state.ploughOrder then
               game.say(farming.plough.who .. "'s already coming tomorrow morning.")
             elseif market.money < farming.plough.minCost then
               game.say("Ploughing costs at least $" .. farming.plough.minCost .. ". I'll need to sell some produce first.")
             else
               state.menu, state.placing, state.stakeA = nil, "base.field_stakes", nil
               game.say("Where should the new field go? (face one corner, A for the first stake, B: not now)")
             end
           end,
           onChooseSeed = function(id)
             state.seed = id
             state.menu = nil
             game.say(crops[id].name .. " seeds in my pouch, ready to plant (seed pouch, L / R).")
           end,
           onCraft = game.onCraft, onEat = onEat, onCook = onCook, onNewFarm = function() game.newFarm(); if not (testing.on and testing.skipStory) then game.playIntro() end end,
           tools = tools, carried = state.carried, onRack = game.onRack, owned = game.toolOwned,
           placing = state.placing,
           canPlaceHotel = bag.built["base.bee_hotel"] and not state.beeHotel and not state.placing,
           onPlaceHotel = function()
             state.placing = "base.bee_hotel"
             game.say("Where should the bee hotel go? (face an empty spot, A)")
           end,
           canPlaceToad = bag.built["base.toad_house"] and not farm.toadHouse and not state.placing,
           canPlaceCellar = bag.built["base.cellar"] and not farm.cellar and not state.placing,
           canPlaceBin = bag.built["base.compost_bin"] and not farm.bin and not state.placing,
           canPlaceCoop = bag.built["base.coop"] and not hens.coop and not state.placing,
           henSpace = hens.coop and hens.space(),
           onOrderHen = function(id)
             if hens.order(id,market) then
               local name = require("data.breeds").kinds[id].name
               game.say((name:find("^[AEIOU]") and "An " or "A ")..name.." hen is coming tomorrow!")
             elseif hens.space()==0 then game.say("Every roost is taken.")
             else game.say("I'll save up a little longer.") end
           end,
           canPlaceHive = bag.built["base.beehive"] and not bees.hive and not state.placing,
           canOrderBees = bees.canOrder(day.season().key, day.dayOfSeason()),
           onOrderBees = function()
             if market.money < beeData.colony.price then
               game.say("A colony costs $" .. beeData.colony.price .. ". I'll need to sell some produce first.")
               return
             end
             market.money = market.money - beeData.colony.price
             bees.ordered = true
             state.menu = nil
             game.say("Ordered a colony of honeybees. They come by post, would you believe it. Tomorrow morning!")
           end,
           onPlace = function(id)
             state.placing = id
             if id=="base.trellis" then game.say("Face a sprout or an empty patch and press A.") return end
             if id=="base.finished_compost" then game.say("Face an empty bed or loose soil and press A.") return end
             if id=="base.coop" then game.say("Face an empty patch and press A.") return end
             if tins[id] then game.say("Face what you want to paint and press A. B puts the tin away.") return end
             game.say(farm.coverDefs[id] and "Now, where should the " .. game.placingName(id) .. " go? (face the spot, A)"
               or "Somewhere near the crops for the " .. game.placingName(id) .. ". (face an empty spot, A)")
           end }
end

game.menuContext = menuContext
end
