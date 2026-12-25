local map = require("src.map")
local farm = require("src.farm")
local player = require("src.player")
local raccoon = require("src.raccoon")
local critters = require("src.critters")
local catching = require("src.catching")
local placesData = require("data.places")
local villagers = require("src.villagers")
local day = require("src.day")
local pickups = require("src.pickups")
local plants = require("src.plants")          -- picking from shrubs and nut trees; sap taps
local hens = require("src.hens")
local bees = require("src.bees")              -- the beehive: honey, wax, pollination
local guide = require("src.field_guide")      -- the journal's field guide: what Thea has found
local bag = require("src.bag")
local quests = require("src.quests")
local stats = require("src.stats")            -- Thea's own stats and skills
local repairs = require("src.repairs")        -- mending the run-down farm
local letter = require("src.letter")
local house = require("src.house")
local houseData = require("data.house")
local crops = require("data.crops")
local beeData = require("data.bees")
local market = require("src.market")
local farmersMarket = require("src.farmers_market")
local marketData = require("data.farmers_market")
local deterrents = require("src.deterrents")
local deterrentDefs = require("data.deterrents")
local tins = require("data.paints").tins
local hardware = require("data.hardware")
local items = require("data.items")
local farming = require("data.farming")

return function(game)
local state = game.state

-- Work out what the A button would do right now, so we can show it
-- on screen before the player presses anything.
-- Order matters: a raccoon nearby comes first, then the bed and the well,
-- then the field.
-- Older saves kept a square field as { col, row, size }
local function fieldSize(f)
  return f.w or f.size, f.h or f.size
end

-- What Thea sees when she looks at something in a wild place. A look can be
-- one line, or a table with a line for "any" time and others that replace
-- it in the morning, the evening, at night or in winter (data/places.lua).
local function lookText(look)
  if type(look) == "string" then return look end
  local h, season = day.hour, day.season().key
  if season == "winter" and look.winter then return look.winter end
  if day.darkness() > 0.3 and look.night then return look.night end
  if h >= 18 and look.evening then return look.evening end
  if h < 10 and look.morning then return look.morning end
  return look.any
end

-- Has Thea been asked to join the Fivesday market? (the task
-- base.q_market in data/quests.lua; older saves that already sold there count)
local function marketInvited()
  local st = quests.status["base.q_market"]
  return (st and st.state ~= "waiting") or farmersMarket.lastMarket > 0
end

-- What A (and B) do at a market table
local function stallTarget(col, row)
  local t = { kind = "stall", col = col, row = row }
  local mine = col == marketData.stall[1] and row == map.regions.village.first - 1 + marketData.stall[2]
  if mine and not marketInvited() then
    t.note = villagers.marketDay and "An empty table. It's kept for growers the market asks to join... one day, maybe."
      or "A market table. They fill up on Fivesdays."
    return t
  end
  if not mine then
    t.note = villagers.marketDay and "Someone's market table" or "A market table. They fill up on Fivesdays."
    return t
  end
  if farmersMarket.stall then
    local front = farmersMarket.front()
    local onTable = math.floor(farmersMarket.fullness() * marketData.crates * marketData.crateHolds + 0.5)
    if front then
      t.label = "Serve: " .. farmersMarket.wantsText(front.wants)
      t.bHint = "Fill crates"
    elseif #farmersMarket.barrow > 0 then
      t.label = "Fill crates"
    end
    t.note = "On the table " .. onTable .. ", in the barrow " .. #farmersMarket.barrow
    return t
  end
  if not farmersMarket.isMarketDay(day.number) then
    t.note = "My market table. Fivesdays, 8 AM to 1 PM... I hope people stop by."
  elseif farmersMarket.lastMarket == day.number then
    t.note = "Market's done for today. Next Fivesday, then."
  elseif day.hour < marketData.setUp then
    t.note = "Bit early. I can set up from " .. marketData.setUp .. " AM."
  elseif day.hour >= marketData.closes then
    t.note = "Everyone's packed up. Next Fivesday!"
  else
    t.label = "Set up your stall"
    if not bag.built["base.wheelbarrow"] then t.note = "No wheelbarrow... I'll just bring what I can carry" end
  end
  return t
end

require("src.town_doors")      -- (sets map.doorLocked: town doors keep hours)
local function findTarget()
  -- carrying a crate (both hands): A lets the animal go, nothing else
  if catching.crate then
    local name = catching.crateName()
    local fc, fr = player.facingTile()
    local t = { kind = "crate", col = fc, row = fr }
    if catching.atGate(player) then
      t.label = "Let the " .. name .. " go"
    elseif map.isInside(player.feetTile()) then
      t.note = "The " .. name .. " is grumbling in the crate. Better take it outside"
    elseif catching.crate == raccoon.id then
      t.note = "I should carry this raccoon to the gate in the fence"
    elseif not map.isSolid((fc - 0.5) * map.TILE, (fr - 0.5) * map.TILE)
        and map.heightAt(fc, fr) >= 0 and fr <= map.farmRows then
      t.label = "Let it live here"
      t.note = "Or I could take it to the gate and let it go"
    end
    return t
  end
  -- up on a crag: only the way down (src/climb.lua)
  if player.perch then return require("src.climb").target() end
  -- a shy little animal to watch, out in the wild places (src/shy_animals.lua)
  local shy = not player.soaking and not state.placing and require("src.shy_animals").inReach(player)
  if shy then
    local c, r = map.tileOf(shy.x, shy.y)
    return { kind = "watch", shy = shy, col = c, row = r, label = "Watch", note = shy.def.name }
  end
  -- a neighbour's cow, sheep and so on (src/livestock.lua)
  local animal = not state.placing and require("src.livestock").inReach(player)
  if animal then
    local c, r = map.tileOf(animal.x, animal.y)
    return { kind = "hello", animal = animal, col = c, row = r, label = "Say hello", note = animal.kind.name }
  end
  if tins[state.placing] then
    local col,row = player.facingTile()
    local id = farm.paintTarget(col,row)
    local why = farm.paintProblem(id,state.placing)
    return {kind="paint", id=id, col=col, row=row, note=why,
      label=not why and "Paint "..tins[state.placing].colour or nil}
  end
  -- the rowboat (src/boat.lua): in it, A steps out onto the land she faces;
  -- beside it, A gets in
  do
    local boat = require("src.boat")
    local fc, fr = player.facingTile()
    if boat.aboard then
      -- the tile she faces, or (facing across a corner) the one beside or
      -- ahead of her that way: the first one that's dry land she can stand on
      local vx, vy = player.facingVector()
      local c, r = player.feetTile()
      local sx, sy = vx > 0.3 and 1 or vx < -0.3 and -1 or 0, vy > 0.3 and 1 or vy < -0.3 and -1 or 0
      -- (and failing that, any side: she faces the bow, but can step out either side)
      for _, t in ipairs({ { fc, fr }, { c + sx, r }, { c, r + sy }, { c - 1, r }, { c + 1, r }, { c, r - 1 }, { c, r + 1 } }) do
        local tc, tr = t[1], t[2]
        if not boat.water(tc, tr) and not map.isSolid((tc - 0.5) * map.TILE, (tr - 0.5) * map.TILE)
            and map.letter(tc, tr) ~= "W" and map.heightAt(tc, tr) >= 0 then
          return { kind = "boat", col = tc, row = tr, label = "Step out" }
        end
      end
      return { kind = "boat_none", col = fc, row = fr }
    elseif boat.near(player.x, player.y) then
      return { kind = "boat", col = fc, row = fr, label = "Get in the boat" }
    end
  end
  if raccoon.inReach(player) then
    return { kind = "raccoon", label = "Shoo" }
  end
  -- an animal close by: pet a friend, or offer a carrot to a wild one
  -- (but someone to talk to comes before a pet at her heels: it can be petted any time)
  local animal = critters.inReach(player)
  if animal and not (animal.tame and villagers.inReach(player)) then
    local t = { kind = "critter", animal = animal }
    if animal.tame then
      if critters.canOfferLesson(animal, day.number) then
        local training = animal.def.training
        if animal.lastLesson == day.number
            or (animal.skill or 0) >= (training.maxSkill or 0) then
          t.label = "Pet " .. (animal.nickname or "the " .. animal.def.name:lower())
        elseif farm.carrots > 0 then
          t.label = "Practise (carrot)"
        else
          t.label = "Need a carrot"
          t.note = "It'd practise better with a carrot as a treat"
        end
      else
        t.label = "Pet " .. (animal.nickname or "the " .. animal.def.name:lower())
      end
    elseif animal.def.rescue then
      if animal.fedDay == day.number then t.note = "Another carrot tomorrow."
      elseif farm.carrots > 0 then t.label = "Offer a carrot"
      else t.note = "Bring a carrot for the raccoon." end
    elseif farm.carrots < 1 and animal.trust > 0 and stats.has("base.gentle_hands") then
      -- the Gentle Hands skill: a wild one that knows her lets her pet it, once a day
      t.bHint = "Tire out"
      if animal.gentleDay == day.number then t.note = "It let me pet it today. That's a lot for a wild one"
      else t.label, t.gentle = "Pet gently", true end
    elseif farm.carrots > 0 then
      t.label = "Offer a carrot"
      t.bHint = "Tire out"
      if animal.state == "resting" then t.note = "It looks worn out. Food would mean a lot right now" end
    else
      t.bHint = "Tire out"
      t.note = "Maybe a carrot would win it over?"
    end
    return t
  end
  local tool = game.currentTool()
  local fc, fr = player.facingTile()
  local letter = map.letter(fc, fr)

  -- the village: someone to talk to, a building's door, or the notice board
  local person = villagers.inReach(player) or villagers.inReach(player, require("src.town_crowd").list)
  if person then
    -- someone who bought a seedling has news of it (not before they've met)
    local pot = (person.def.townsfolk or person.chats > 0) and require("src.seedlings").askAbout(person.id)
    return { kind = "villager", villager = person, askSeedling = pot ~= nil and pot ~= false,
             label = pot and ("Ask about the " .. pot) or "Talk to " .. person.def.name,
             note = not person.def.townsfolk and villagers.levelName(person) or nil }
  end
  -- a fallen fence span, the old dock, pump or cold frames (data/repairs.lua),
  -- or junk lying in the grass (data/clutter.lua)
  local job = repairs.target(fc, fr, player.energy, game.energyCost)
  if job then return job end
  -- the townsfolk's stones and Mum's hidden cellar (data/farm_finds.lua)
  local find = not state.placing and require("src.farm_finds").target(farm, fc, fr, function(id)
    for _, c in ipairs(state.carried) do if c == id then return true end end
  end, player.energy, game.energyCost)
  if find then return find end
  -- the market tables on the green: Thea's stall on Fivesdays (src/farmers_market.lua)
  if letter == "!" then return stallTarget(fc, fr) end
  -- a locked town door (src/town_doors.lua: opening hours, friends' homes)
  if letter == "D" and map.doorLocked(fc, fr) then
    local why = require("src.town_doors").lockedWhy(map.doorAt(fc, fr).region)
    return { kind = "locked", col = fc, row = fr, label = "Knock", text = why }
  end
  local building = map.buildingAt(fc, fr)
  -- a town shop's counter (data/interiors.lua): it does what knocking at
  -- the front used to (the shop, while it's open)
  local counter = letter == "(" and map.regions[map.regionOfRow(fr) or ""]
  if counter and counter.building then building = counter.building end
  if building and building.def and map.isRuined(building.def) then
    -- a burnt-out farm building: only its foundation is left (data/places.lua "ruin")
    return { kind = "ruin", building = building.def, col = fc, row = fr, label = "Look", note = building.def.name }
  end
  if building and building.def and building.def.open then
    -- the open workshop: its rack, its bench, or just floor to walk on
    local spot = require("src.workshop").spotAt(fc, fr)
    if spot == "rack" and not game.hasShedTools() then
      return { kind = "rack", first = true, col = fc, row = fr, label = "Take the tools", note = "Dad's tool rack" }
    end
    if spot == "rack" then return { kind = "rack", col = fc, row = fr, label = "Swap tools", note = "The tool rack" } end
    if spot == "bench" then
      local rusty = require("src.farm_finds").rusty(farm)
      if rusty then return { kind = "rust", rusty = rusty, col = fc, row = fr, label = rusty.label, note = "Dad's workbench" } end
      local dull = require("src.workshop").toSharpen()
      if dull then return { kind = "sharpen", dull = dull, col = fc, row = fr, label = dull.label, note = "Dad's workbench" } end
      return { kind = "workbench", col = fc, row = fr, label = building.def.open.craftLabel, note = "Dad's workbench" }
    end
    building = nil
  end
  if building then
    local def = building.def
    local keeper = building.region == "village" and (villagers.keeperOf(building.number) or def.id and villagers.keeperOf(def.id)) or nil
    local open = keeper and villagers.atWork(keeper)
    -- the hardware store keeps set hours instead (data/hardware.lua)
    if def.shop == "hardware" then open = day.hour >= hardware.open and day.hour < hardware.close end
    return { kind = "building", building = def, number = building.number, keeper = keeper, open = open,
             label = counter and (open and def.shop and "Shop" or "Ring the bell")
                     or ((open and def.shop) and "Go in" or building.region == "farm" and "Look" or "Knock"), note = def.name }
  end
  if letter == "N" then return { kind = "notice", col = fc, row = fr, label = "Read the notice board" } end
  -- something to look at in the neighbouring farms and wild areas
  -- (a place can have its own words for a letter: its "looks" in data/places.lua)
  local r = map.regions[map.regionOfRow(fr) or ""]
  local own = r and r.place and placesData.places[r.place]
  local soak = own and own.spring and require("src.hot_spring").target(fc, fr)
  if soak then return soak end
  local crag = own and not state.placing and require("src.climb").target()
  if crag then return crag end
  local look = own and own.looks and own.looks[letter] or placesData.looks[letter]
  if look then
    return { kind = "look", col = fc, row = fr, label = "Look", letter = letter, text = lookText(look) }
  end

  if not state.placing and #farm.chores>0 then
    local chores=require("src.winter_chores")
    local chore=chores.target(fc,fr) or chores.target(player.feetTile())
    if chore then return chore end
  end

  -- a branch or stone on the ground: any tool can pick it up
  local pickup = pickups.at(fc, fr) or pickups.at(player.feetTile())
  if pickup then
    return { kind = "pickup", pickup = pickup, col = pickup.col, row = pickup.row,
             label = pickups.label(pickup) }
  end

  if not state.placing and require("src.ground_litter").at(farm,farm.leaves,fc,fr) then
    return {kind="leaves",col=fc,row=fr,label="Gather leaves",note="I can use the fibre for compost."}
  end

  -- the bee hotel: set it down on a free spot, or pick it up to move it
  local hotel = state.beeHotel
  if hotel and hotel.col == fc and hotel.row == fr then
    return { kind = "hotel", col = fc, row = fr, label = "Move bee hotel" }
  end
  local decorated=farm.plotAt(fc,fr)
  if decorated and decorated.decor and not state.placing then
    return {kind="decor",plot=decorated,col=fc,row=fr,bHint="Lift",note=require("data.items")[decorated.decor].about}
  end
  local h=farm.toadHouse
  if h and not state.placing and h.col==fc and h.row==fr then
    return {kind="toadHouse",col=fc,row=fr,bHint="Move",
      note=h.occupied and "A toad lives here. I'll leave it in peace." or "I wonder if a toad will find this spot."}
  end
  local finds = require("src.farm_finds")
  if farm.cellar and not state.placing and (farm.cellar.col==fc and farm.cellar.row==fr or finds.dugIn(farm) and finds.onCellar(fc, fr)) then
    local n = require("src.cellar").size(farm.cellar)
    return {kind="cellar", label="Open cellar", col=farm.cellar.col, row=farm.cellar.row, bHint=n==0 and not farm.cellar.family and "Move" or nil,
      note=not farm.cellar.family and (n==0 and "I can move it while it's empty." or "I'll empty the cellar before moving it.") or nil}
  end
  if farm.bin and not state.placing and farm.bin.col==fc and farm.bin.row==fr then
    return require("src.compost").target(farm.bin,farm.plotAt(fc,fr))
  end
  if hens.coop and hens.coop.col==fc and hens.coop.row==fr then
    local n = hens.ready()
    return {kind="coop",col=fc,row=fr,label=n>0 and "Gather eggs ("..n..")" or "Move coop"}
  end
  -- the beehive: take the spare honey, or pick it up to move it. The label
  -- says how the bees are doing.
  local hive = bees.hive
  if hive and hive.col == fc and hive.row == fr then
    local jars = bees.ready()
    if jars >= 1 then return { kind = "hive", col = fc, row = fr, label = "Take honey (" .. jars .. ")" } end
    local how
    if not bees.colony then how = bees.ordered and "bees coming tomorrow" or "no bees yet"
    elseif day.season().frozen then how = "bees wintering"
    else how = "honey " .. math.floor(bees.honey) .. ", bees keep " .. beeData.share end
    return { kind = "hive", col = fc, row = fr, label = "Move hive (" .. how .. ")" }
  end
  -- a scarecrow or wind chime: pick it up to move it. Its label says when
  -- the raccoon is getting used to it (see data/deterrents.lua)
  local scarecrow = deterrents.at(fc, fr)
  if scarecrow then
    local name = deterrentDefs[scarecrow.id].name:lower()
    local strength = deterrents.strength(scarecrow, day.number, raccoon.id)
    local label = "Move " .. name
    if deterrents.wariness(raccoon.id, deterrentDefs[scarecrow.id].kind) <= 0 then
      label = label .. " (raccoon's used to these)"
    elseif strength <= 0 then label = label .. " (worn off)"
    elseif strength < 1 then label = label .. " (wearing off)" end
    return { kind = "deterrent", deterrent = scarecrow, col = fc, row = fr, label = label }
  end
  -- the mailbox: seed orders come here; the farm stand: sell produce
  if letter == "Q" then
    return { kind = "mailbox", col = fc, row = fr,
             label = market.hasMail() and "Collect mail" or "Order seeds" }
  end
  if letter == "S" then
    return { kind = "stand", col = fc, row = fr, label = "Farm stand" }
  end
  -- a tool rack standing outdoors: swap big tools
  if letter == "R" then
    return { kind = "rack", col = fc, row = fr, label = "Swap tools" }
  end

  -- a shrub (data/plants.lua): pick what's in season, or have a look.
  -- Facing one writes it into the field guide.
  local plant = map.plantAt(fc, fr)
  if plant and plant.def.form == "shrub" then
    guide.see(plant.id)
    local t = { kind = "plant", plant = plant, col = fc, row = fr }
    local g, name = plant.def.gives, plant.def.name
    local ok, why = plants.canPick(plant, day.number)
    if ok then t.label = "Pick " .. items[g.item].name:lower()
    elseif why == "picked" then t.note = "I picked this " .. name .. " not long ago. Give it a few days"
    elseif g then t.note = "A " .. name .. ". " .. items[g.item].name .. ": " .. plants.whenText(g)
    else t.note = "A " .. name .. ". I'll jot it in my field guide (Start)" end
    return t
  end

  -- a tree: tap it for sap, gather its nuts or fruit, or chop it with the
  -- axe; a stump grows back by itself
  if map.isTree(fc, fr) then
    local t = { kind = "tree", col = fc, row = fr }
    local def = map.treeDef(fc, fr)
    local name = def.name
    guide.see(def.id)
    local stump = farm.isStump(fc, fr)
    local tap = not stump and plants.tapAt(fc, fr)
    local running = not stump and plants.sapRunning(def.id, day.number)
    local pickOk = plant and not stump and plants.canPick(plant, day.number)
    if tap then
      -- a tap and pail on it: empty the pail, or take the tap down when the sap's stopped
      if tap.sap > 0 then t.label, t.tapAction = "Collect sap (" .. tap.sap .. " pails)", "collect"
      elseif plants.sapRunning(tap.tree, day.number) then t.note = "Drip... drip. The pail will fill by tomorrow"
      else t.label, t.tapAction = "Take the tap down", "remove" end
      return t
    end
    if running and bag.count("base.sap_tap") > 0 then
      t.label, t.tapAction = "Tap the " .. name, "set"
      return t
    end
    if pickOk then
      t.label, t.pick = "Gather " .. items[plant.def.gives.item].name:lower(), plant
      return t
    end
    if stump then t.note = "A " .. name .. " stump. It'll sprout again, given time"
    elseif running and tool.action ~= "chop" then
      t.note = "The " .. name .. "'s sap is running! Dad always tapped them... I could make a tap and pail (X)"
    elseif plant and plant.def.gives and tool.action ~= "chop" then
      t.note = "A " .. name .. ". " .. items[plant.def.gives.item].name .. ": " .. plants.whenText(plant.def.gives)
    elseif not map.onFarm(fr) then t.note = "A " .. name .. ". Best left standing out here"
    elseif tool.action ~= "chop" then t.note = "A " .. name .. ". I'd need the axe to bring it down (L / R)"
    elseif player.energy < game.energyCost("chop") then t.note = "I'm too tired. I need a rest in bed"
    else
      local done = (farm.treeState(fc, fr) or { chops = 0 }).chops or 0
      t.label = "Chop (" .. (farming.tree.chops - done) .. ")"
    end
    return t
  end

  if letter == "B" then
    return { kind = "bed", col = fc, row = fr, label = "Sleep" }
  end
  -- the dresser and its looking glass in the hero's bedroom: change clothes
  if letter == "q" and map.regionOfRow(fr) == "house_up" then
    return { kind = "mirror", col = fc, row = fr, label = "Change clothes" }
  end
  if letter == "K" then
    -- (the first evening: Marguerite's bread, data/opening.lua. Only at home)
    local eaten = map.regionOfRow(fr) == "house" and require("src.quests").progress("base.q_first_night", "supper")
    if eaten == 0 then
      return { kind = "supper", col = fc, row = fr, label = require("data.opening").supper.label }
    end
    return { kind = "stove", col = fc, row = fr, label = "Cook" }
  end
  -- a box of junk in the house: sort through it
  if house.boxAt(fc, fr) then
    local t = { kind = "box", col = fc, row = fr, label = "Sort the box" }
    if player.energy < houseData.energy then t.label, t.note = nil, "I'm too tired. I need a rest in bed" end
    return t
  end
  -- the potting bench in the greenhouse: seedlings (src/seedlings.lua)
  if letter == ";" then
    local n = require("src.seedlings").ready()
    return { kind = "bench", col = fc, row = fr, label = n > 0 and "Pot up seedlings (" .. n .. ")" or "Potting bench" }
  end
  -- Dad's armchair: let the time go by (src/rest.lua)
  local chair = require("src.rest").target(fc, fr)
  if chair then return chair end
  -- any other chair or pew: sit down (src/sit.lua)
  local seat = require("src.sit").target(fc, fr)
  if seat then return seat end
  -- Marguerite's bread, on the kitchen counter until the first night is over
  if letter == "u" and require("src.opening").breadOut() and map.regionOfRow(fr) == "house" then
    return { kind = "bread", col = fc, row = fr, label = "Take the bread", note = "Marguerite's rye bread" }
  end
  -- Mum's seed catalogue on the kitchen table: look through it here, order at the mailbox
  if letter == "T" and map.regionOfRow(fr) == "house" then
    return { kind = "catalogue", col = fc, row = fr, label = "Look at the seeds", note = "Mum's seed catalogue" }
  end

  -- the rest of the furniture: have a look
  local houseLook = houseData.looks[letter] or require("data.farmhouse").looks[letter]   -- (the bathroom, stairs, rotten boards)
  if map.isInside(fc, fr) and houseLook then
    return { kind = "look", col = fc, row = fr, label = "Look", text = houseLook }
  end

  -- a pond works like the well, as long as Thea isn't holding the shovel or earth
  local facingPlot = farm.plotAt(fc, fr)
  local pond = farm.isWater(facingPlot) and tool.action ~= "dig" and tool.action ~= "pile"
  local pump = facingPlot and farm.standingOn(facingPlot) == "pump"     -- (mended: a broken one is a repair)
  if letter == "w" or letter == "u" or pond or pump then
    local t = { kind = "well", col = fc, row = fr }
    if not map.onFarm(fr) then t.note = letter == "u" and "A kitchen sink" or "A well. Cold and clear"
    elseif tool.id ~= "base.watering_can" then
      t.note = pond and "The pond. I could fill the can here"
        or (pump and "Dad's old pump. I could fill the can here")
        or (letter == "u" and "The kitchen sink. I could fill the can here")
        or "The well. I could fill the can here"
    elseif state.water >= state.canCapacity then t.note = "The can's already full"
    else t.label = "Fill" end
    return t
  end

  if state.placing and not map.onFarm(fr) then
    return { kind = "none", col = fc, row = fr, bHint = "Put it away",
             note = "This belongs back home on the farm" }
  end
  if state.placing == "base.field_stakes" and not map.isInside(fc, fr) then
    -- marking a new field: first one corner stake, then the opposite corner
    local first = state.stakeA
    if not first then
      local p = farm.plotAt(fc, fr)
      local t = { kind = "stakes", col = fc, row = fr, bHint = "Cancel",
                  field = { col = fc, row = fr, w = 1, h = 1 } }
      if p and farm.canApply({ type = "plough", plot = p.id }) then t.label = "Set the first corner stake"
      else t.note = "The field needs open ground" end
      return t
    end
    local f = farm.fieldBetween(first, fc, fr, farming.plough.maxSide)
    local t = { kind = "stakes", col = fc, row = fr, field = f, bHint = "Move first stake" }
    local n = 0
    for c = f.col, f.col + f.w - 1 do
      for r = f.row, f.row + f.h - 1 do
        local p = farm.plotAt(c, r)
        if p and farm.canApply({ type = "plough", plot = p.id }) then n = n + 1 end
      end
    end
    t.tiles, t.cost = n, farming.ploughCost(n)
    if n < 1 then t.note = "Nothing here to plough"
    elseif market.money < t.cost then t.note = f.w .. " x " .. f.h .. " would cost $" .. t.cost .. ". More than I have"
    else t.label = "Set the far corner: " .. f.w .. " x " .. f.h .. ", $" .. t.cost end
    return t
  end
  if state.placing and not map.isInside(fc, fr) then
    local spot = farm.plotAt(fc, fr)
    local t = { kind = "place", col = fc, row = fr, bHint = "Later" }
    local decor=require("src.decor")
    if decor.known(state.placing) then
      t.setDecor=true
      t.note=decor.problem(farm,spot,state.placing)
      if not t.note then t.label="Set "..game.placingName(state.placing) end
      return t
    end
    if state.placing=="base.toad_house" then
      t.setToadHouse=true
      if spot and farm.canApply{type="setToadHouse",plot=spot.id} then t.label="Set toad house"
      else t.note="I need open ground on the farm." end
      return t
    end
    if state.placing=="base.cellar" then
      t.setCellar = true
      if spot and farm.canApply{type="setCellar",plot=spot.id} then t.label="Set cellar"
      else t.note="I need open ground." end
      return t
    end
    if state.placing=="base.trellis" then
      t.kind, t.plot = "trellis", spot
      if spot and farm.canApply{type="setTrellis",plot=spot.id} then t.label="Set trellis"
      elseif spot and spot.trellis then t.note="There's a trellis here already."
      elseif spot and spot.crop then t.note="Too late. I'll set one up while it's a sprout next time."
      else t.note="I need an empty patch or a sprout." end
      return t
    end
    if spot and spot.trellis and not farm.coverDefs[state.placing] and state.placing~="base.finished_compost" then
      t.note = "I'll lift the trellis first."
      return t
    end
    if state.placing=="base.compost_bin" or state.placing=="base.finished_compost" then
      local spread = state.placing=="base.finished_compost"
      t.binAction = spread and "spread" or "setBin"
      if spot and farm.canApply{type=t.binAction,plot=spot.id} then
        t.label = spread and "Spread compost" or "Set bin here"
      else
        t.note = spread and "I need loose soil or a bed without crops or compost." or "I need open ground."
      end
      return t
    end
    if state.placing=="base.coop" and (not spot or farm.standingOn(spot) or map.isSolid((fc-0.5)*map.TILE,(fr-0.5)*map.TILE)) then
      t.note = "The hens need an open patch."
      return t
    end
    if (farm.coverDefs[state.placing] or {}).w then      -- a poly tunnel: it stretches away from her
      local pc, pr = player.feetTile()
      local c, r = farm.polyTunnelSpot(state.placing, pc, pr, fc, fr)
      t.note = farm.polyTunnelProblem(state.placing, c, r)
      if not t.note then
        t.corner, t.label = farm.plotAt(c, r), "Set " .. game.placingName(state.placing) .. " here"
      end
    elseif farm.coverDefs[state.placing] then      -- a cold frame or tunnel section (data/covers.lua)
      if spot and farm.canApply({ type = "cover", plot = spot.id, cover = state.placing }) then
        t.label = "Set " .. game.placingName(state.placing) .. " here (" .. bag.count(state.placing) .. ")"
      elseif spot and farm.underCover(spot) then t.note = "This bit is covered already"
      elseif state.placing=="base.insect_net" then t.note="I need a raked bed without a trellis."
      elseif spot and farm.isTall(spot) then t.note = "Too tall to cover. I should mow it first"
      else t.note = "It won't fit here" end
    elseif spot and not spot.crop and not spot.blocked and not spot.vineOf and not farm.isSunk(spot)
        and not farm.underCover(spot) then t.label = "Set " .. game.placingName(state.placing) .. " here"
    else t.note = "I need an empty patch of ground for this" end
    return t
  end

  -- Generous: the plot she faces, or else the one she's standing on; or the closest one
  -- her tool can work, if it can't do anything there (src/held_tools_context.lua aim)
  local plot = facingPlot or farm.plotAt(player.feetTile())
  local aimed = game.aim(facingPlot)
  if aimed and aimed ~= facingPlot then plot, facingPlot = aimed, aimed end
  local turned = aimed ~= nil and aimed == plot and aimed ~= farm.plotAt(fc, fr)
  if not plot then return { kind = "none", col = fc, row = fr } end

  local t = { kind = "plot", plot = plot, col = plot.col, row = plot.row, aimed = turned or nil }
  if plot==facingPlot and plot.trellis and not plot.crop then
    t.bHint, t.liftTrellis = "Lift trellis", true
  end
  local soil = plot.soil
  if plot.pest == "caterpillar" or plot.pest == "slug" then
    t.action, t.label, t.note = "pickPest", "Pick off", require("data.pests")[plot.pest].hint
    return t
  end
  if farm.isReady(plot) then
    t.label, t.action = "Pick x" .. farm.yield(plot), "harvest"   -- any tool can pick
    if tool.action == "fork" and crops[plot.crop].root then       -- the fork lifts roots whole
      t.label = "Lift x" .. farm.yield(plot) + farming.forkBonus
    end
    local pair = farm.helped(plot)
    if pair then t.note = pair.reason end
    if plot.ribbon == 0 then
      t.label, t.action = "Gather seed", "gatherSeed"
      t.note = "I'll put these in one of Mum's envelopes."
    elseif plot.ribbon then
      t.note = "I can still pick it. Seed in "..plot.ribbon..(plot.ribbon == 1 and " morning." or " mornings.")
    elseif plot.weeds then
      t.bHint = "Weed"
    elseif plot == facingPlot and farm.canApply{type="saveSeed", plot=plot.id} then
      t.bHint, t.saveSeed = "Save seed", true
      t.note = "I remember Mum's little seed envelopes."
    end
    return t
  end
  if plot.overgrown and not plot.crop and tool.action ~= "dig" and tool.action ~= "pile" then
    t.action, t.label, t.note = "pull", "Pull the weeds", "Mum's garden, gone to weeds"
    return t
  end
  local underFoot = plot ~= facingPlot
  -- the shovel lifts a cold frame or tunnel section off again
  local poly = farm.polyTunnelAt(plot.col, plot.row)
  if poly and farm.polyTunnelAt(player.feetTile()) == poly then
    -- inside a poly tunnel the shovel only digs the soil over
    if tool.action == "pile" or (tool.action == "dig" and (plot.crop or (soil ~= "hard" and soil ~= "grass"))) then
      t.note = tool.action == "pile" and "No piling earth in here" or "This is dug over already"
      if plot.crop then t.note = "Something is growing here" end
      return t
    end
  elseif farm.underCover(plot) and (tool.action == "dig" or tool.action == "pile") then
    if not plot.cover then t.note = "Mum's cold frame stays right here"
    elseif tool.action == "pile" then t.note = "No piling earth in here"
    elseif farm.canApply({ type = "uncover", plot = plot.id }) then
      t.kind, t.label = "cover", (poly and "Take down" or "Lift") .. " the " .. farm.coverDefs[plot.cover].short
    elseif poly then t.note = "I'll take it down once everything in there is picked"
    else t.note = "I'll move the frame once this is picked" end
    return t
  end
  if (tool.action == "dig" or tool.action == "pile") and underFoot then
    t.note = "Which bit of ground should I reshape?"
  elseif tool.action == "dig" then
    -- the shovel digs a hole, and fills a hole in again. Nothing else: opening a
    -- garden bed is the broadfork's job (Hans, 2026-12-25)
    if plot.crop then t.note = "Something is growing here"
    elseif farm.isSunk(plot) and plot.startHeight < 0 then t.note = "The old pond. Best left for the frogs"
    elseif farm.isSunk(plot) and bag.count("base.earth") > 0 then
      t.action, t.label, t.energyKey = "pile", "Fill it in", "fillIn"
    elseif farm.isSunk(plot) then t.note = "I've no earth left to fill this in. Digging gives me some"
    elseif not farm.canApply({ type = "dig", plot = plot.id }) then t.note = "No digging here"
    else
      t.action = "dig"
      t.label = plot.height == 0 and "Dig a hole" or "Dig down"
    end
  elseif tool.action == "pile" then
    if bag.count(tool.item) <= 0 then t.note = "I'm out of earth. The shovel would dig some up"
    elseif plot.crop then t.note = "Something is growing here"
    elseif plot.height >= 2 then t.note = "That's as high as I can pile it"
    else
      t.action = "pile"
      if farm.isSunk(plot) then t.energyKey = "fillIn" end
      t.label = (plot.height < 0 and "Fill in" or "Pile up") .. " (" .. bag.count(tool.item) .. " earth)"
    end
  elseif farm.isWater(plot) then
    t.note = "That's the pond"
  elseif farm.isSunk(plot) then
    if tool.action == "water" and state.water >= state.canCapacity then t.action, t.label = "pour", "Make a pond"
    elseif tool.action == "water" then t.note = "The shovel fills this hole in. A full can would make it a pond"
    else t.note = "A hole. The shovel fills it in again (L / R)" end
  elseif tool.action == "fork" then
    t.note = "Dad's fork is for lifting carrots and onions, once they're ready"
  elseif tool.action == "mow" then
    if farm.isTall(plot) and tool.row and soil == "meadow" and not plot.crop then
      t.note = "Too thick for the mower. That's a job for the scythe"
    elseif farm.isTall(plot) and not plot.crop then t.action = "mow"
    elseif plot.crop then t.note = "Whoa, not my crop!"
    else t.note = "Already nice and short" end
  elseif tool.action == "loosen" then
    if not plot.field and not plot.crop then t.note = "Never been ploughed. I wonder if " .. farming.plough.who .. " still keeps horses... I could write to her (mailbox)"
    elseif (soil == "hard" or soil == "grass") and not plot.crop then t.action = "loosen"
    elseif farm.isTall(plot) then t.note = "Too tall to work. I should mow it first"
    elseif soil == "loose" then t.note = "Nicely loosened. Now the rake"
    elseif plot.crop then t.note = "Something is growing here"
    else t.note = "That's a bed already" end
  elseif tool.action == "rake" then
    if not plot.field and not plot.crop then t.note = "Never been ploughed. I wonder if " .. farming.plough.who .. " still keeps horses... I could write to her (mailbox)"
    elseif soil == "loose" and not plot.crop then t.action = "rake"
    elseif soil == "bed" then t.note = "Already raked smooth"
    elseif plot.crop then t.note = "Something is growing here"
    else t.note = "Dad always loosened the soil first. That's what his broadfork is for" end
  elseif tool.action == "plant" then
    local young = tool.row and 0 or bag.count(state.seed .. "_seedling")     -- seedlings go in before seeds (the push seeder only takes seeds)
    if not plot.crop and market.seeds(state.seed) <= 0 and young <= 0 then
      t.note = "I'm out of " .. crops[state.seed].name:lower() .. " seeds. I could order more at the mailbox"
    elseif plot.vineOf then
      t.note = "Squash vines are growing here"
    elseif tool.row and not plot.crop and not farm.rowTile("plant", plot) then
      t.note = "The seeder needs loose soil to roll through. I should dig this over first"
    elseif not plot.crop then
      t.action, t.seedling = "plant", young > 0
      t.label = (tool.row and "Sow a row of " or "Plant ") .. crops[state.seed].name:lower()
        .. (young > 0 and " seedling (" .. young or " (" .. market.seeds(state.seed)) .. ")"
    else t.note = plot.wet > 0 and "Growing nicely..." or "Looks thirsty. Time for the can" end
  elseif tool.action == "water" then
    if not (plot.crop or soil == "bed") then t.note = "Only crops and raked beds need water"
    elseif state.water <= 0 then t.note = "The can's empty. Off to the well"
    else t.action = "water" end
  elseif tool.action == "mulch" then
    if bag.count(tool.item) <= 0 then t.note = "I'm out of mulch. I could make some (X)"
    elseif farm.isTall(plot) then t.note = "I should mow it first"
    elseif plot.mulched then t.note = "Already mulched"
    else t.action = "mulch"; t.label = "Mulch (" .. bag.count(tool.item) .. " left)" end
  end
  if plot.blocked then t.action, t.label, t.note = nil, nil, "Something's in the way" end
  if plot.vineOf and t.action ~= "water" and t.action ~= "mulch" then
    t.action, t.label, t.note = nil, nil, "Squash vines are growing here"
  end
  -- the Keen Eye skill: how the crop in front of her is doing
  if plot.crop and stats.has("base.keen_eye") then
    local hours = farm.hoursLeft(plot, game.growRate())
    local left = hours and math.max(1, math.floor(hours + 0.5)) .. " more hours"
    if hours and hours >= 36 then left = math.floor(hours / 24 + 0.5) .. " more days" end   -- (24 damp hours each)
    t.note = crops[plot.crop].name .. ": " .. (plot.wet <= 0 and "thirsty. " or "")
      .. (hours and "Ready after about " .. left .. " of damp soil"
        or "Resting until spring")
  end
  -- winter: the ground is frozen solid
  if day.season().frozen and farm.freezes(plot) and (t.action == "loosen" or t.action == "rake" or t.action == "plant"
      or t.action == "dig" or t.action == "pile") then
    t.action, t.label, t.note = nil, nil, "Frozen solid. It'll have to wait for spring"
  end
  if t.action then
    if player.energy < game.energyCost(t.energyKey or t.action) then
      t.action, t.label, t.tired = nil, nil, true
      t.note = "I'm too tired. I need a rest in bed"
    else
      t.label = t.label or tool.verb
    end
  end
  if plot.trellis and (t.action=="dig" or t.action=="pile") then
    t.action, t.label, t.note = nil, nil, "I'll lift the trellis first."
  end
  if plot==facingPlot and plot.cover~="base.insect_net" and not plot.trellis and farm.stage(plot)==1
      and (crops[plot.crop].habit or {}).trellis and bag.count("base.trellis")>0 then
    t.note = "I could put up the trellis in my bag while it's a sprout."
  end
  if plot == facingPlot and t.action == "plant" then t.note = farm.plantHint(plot, state.seed) end
  if plot.pest == "aphids" then
    if tool.action ~= "water" or t.action then t.note = require("data.pests").aphids.hint end
  elseif plot.weeds then
    t.bHint = "Weed"
    if t.action or not t.note then t.note = "Weeds slow growth in poor soil. Mulch keeps new ones down." end
  elseif plot.helped and math.floor(love.timer.getTime()) % 12 < 4 then
    local pair = farm.helped(plot)
    if pair and (t.action or not t.note) then t.note = pair.reason end
  end
  return t
end

game.fieldSize = fieldSize
game.findTarget = findTarget
end
