local map = require("src.map")
local farm = require("src.farm")
local player = require("src.player")
local raccoon = require("src.raccoon")
local critters = require("src.critters")
local catching = require("src.catching")
local village = require("data.village")
local villagers = require("src.villagers")
local effects = require("src.effects")
local day = require("src.day")
local pickups = require("src.pickups")
local plants = require("src.plants")          -- picking from shrubs and nut trees; sap taps
local hens = require("src.hens")
local bees = require("src.bees")              -- the beehive: honey, wax, pollination
local plantData = require("data.plants")
local bag = require("src.bag")
local quests = require("src.quests")
local stats = require("src.stats")            -- Thea's own stats and skills
local repairs = require("src.repairs")        -- mending the run-down farm
local house = require("src.house")
local houseData = require("data.house")
local crops = require("data.crops")
local market = require("src.market")
local freshness = require("src.freshness")
local farmersMarket = require("src.farmers_market")
local marketData = require("data.farmers_market")
local deterrents = require("src.deterrents")
local testing = require("data.testing")
local deterrentDefs = require("data.deterrents")
local tins = require("data.paints").tins
local items = require("data.items")
local farming = require("data.farming")
local worldDraw = require("src.world_draw")

return function(game)
local state = game.state

-- What each farm action looks like: Thea's animation and a burst of pixels,
-- timed to when the tool touches the ground
local function playActionEffect(action, plot, tool)
  local x, y = plot.x, plot.y
  local fx = player.facingVector()
  local slow = require("src.workshop").swing(tool, action)      -- (a rusty tool, or a sharp one)
  local function wait(seconds, fn) game.wait(seconds * slow, fn) end
  player.startAction(action == "harvest" and (tool and "fork" or "pick") or action == "weed" and "pick" or action, tool and tool.icon, tool and tool.held, slow)
  if plot.lively and (action == "loosen" or action == "rake") and (plot.id + day.number) % 3 == 0 then
    wait(0.45, function() effects.worm(x, y) end)
  end
  if action == "mow" then
    wait(0.15, function() effects.clippings(x, y + 2, fx) end)
  elseif action == "weed" then
    wait(0.2, function() effects.clippings(x, y + 2, 0) end)
  elseif action == "loosen" then
    wait(0.4, function() effects.clods(x, y + 4) end)
    wait(0.6, function() effects.dust(x, y + 6) end)
  elseif action == "rake" then
    wait(0.1, function() effects.dust(x - 4, y + 6) end)
    wait(0.4, function() effects.dust(x + 4, y + 6) end)
  elseif action == "mulch" then
    wait(0.2, function() effects.clippings(x, y, 0) end)
  elseif action == "plant" then
    wait(0.2, function() effects.dust(x, y + 4); effects.sparkle(x, y - 4) end)
  elseif action == "water" then
    for i = 0, 5 do wait(0.15 + i * 0.08, function() effects.drip(x, y - 10) end) end
  elseif action == "dig" or action == "pile" then
    wait(0.35, function() effects.clods(x, y + 4) end)
    wait(0.5, function() effects.dust(x, y + 6) end)
  elseif action == "harvest" then
    for i = 1, farm.lastPicked or 1 do
      local crop = farm.lastPickedCrop
      wait((i - 1) * 0.12, function() effects.pickUp(x + (i - 2) * 6, y, crop) end)
    end
    effects.sparkle(x, y - 10)
  end
end

local MESSAGES = {
  mow = "Swish! +1 fibre. Mowed grass grows better than tall grass.",
  mulch = "Straw mulch keeps the soil moist and cool.",
  loosen = "Dad's broadfork opens the soil without turning it over. Dark and crumbly underneath.",
  fillIn = "The earth goes back in, and I stamp it flat.",
  pour = "The water settles. A little pond, all my own.",
  pull = "Out they come, roots and all. Good dark soil underneath.",
  rake = "Smooth and level: the best bed for seeds.",
  water = "Ahh. Crops grow while the soil is wet.",
  dig = "That's a hole. The earth's in my bag, so I can put it back. (A again: fill it in)",
  pile = "Piled the earth up a level.",
}

local function plantMessage(plot)
  local soilName = farming.soils[plot.soil].name
  return "In it goes, into " .. soilName .. ". Now a good drink of water, or it won't grow."
end

-- A note said aloud: add a full stop unless it already ends in . ! or ?
local function sentence(text)
  if text:match("[%.!%?]$") then return text end
  return text .. "."
end

-- A button: shoo, sleep, fill, or use the current tool on the field
local function pressA()
  if player.isBusy() then return end
  local target = state.target
  if target.kind=="chore" then
    local line=require("src.winter_chores").finish(target.col,target.row)
    if line then player.startAction("pick");game.say(line) end
    return
  end
  if target.kind=="trellis" then
    if target.label and farm.apply{type="setTrellis",plot=target.plot.id} then
      player.startAction("pick")
      state.placing = false
      game.say("There. Something to climb.")
    elseif target.note then game.say(target.note) end
    return
  end
  if target.setDecor then
    local p=farm.plotAt(target.col,target.row)
    if target.label and farm.apply{type="setDecor",plot=p.id,item=state.placing} then
      player.startAction("pick")
      state.placing=false
    elseif target.note then game.say(target.note) end
    return
  end
  if target.setToadHouse then
    if target.label and farm.apply{type="setToadHouse",plot=farm.plotAt(target.col,target.row).id} then
      state.placing=false
      player.startAction("pick")
      game.say("There's a shady little hollow under those stones.")
    elseif target.note then game.say(target.note) end
    return
  end
  if target.setCellar then
    if target.label and farm.apply{type="setCellar",plot=farm.plotAt(target.col,target.row).id} then
      state.placing = false
      player.startAction("pick")
    else game.say(target.note) end
    return
  elseif target.kind=="cellar" then
    game.syncFreshness()
    state.menu, state.menuIndex = "cellar", 1
    return
  end
  if target.kind=="bin" or target.binAction then
    local p = farm.plotAt(target.col,target.row)
    local action = target.binAction or "bin"
    local ready = action=="bin" and farm.bin.left==0   -- before A empties it
    if target.label and farm.apply{type=action,plot=p.id} then
      state.placing = false
      player.startAction("pick")
      if action=="spread" then game.say("The next crop will grow a little faster.")
      elseif ready then game.say("Lovely dark compost for my beds.")
      else game.say(require("src.compost").target(farm.bin,p).note) end
    elseif target.note then game.say(target.note) end
    return
  end
  if target.kind == "paint" then
    local tin = state.placing
    if farm.apply{type="paint", id=target.id, tin=tin, col=target.col, row=target.row} then
      state.placing = false
      player.startAction("pick")
      game.say("There. I like it in "..tins[tin].colour..".")
    else
      game.say(farm.paintProblem(target.id,tin))
    end
    return
  end
  if target.kind == "crate" then
    if not target.label then game.say(sentence(target.note or "")) return end
    local name = catching.crateName()
    player.startAction("pick")
    if catching.atGate(player) then
      catching.release(day.number)
      game.say("Off you go! The " .. name .. " dashes into the woods. That should keep it away a few nights.")
    else
      local x, y = (target.col - 0.5) * map.TILE, (target.row - 0.5) * map.TILE
      catching.letOut(x, y)
      effects.hearts(x, y - 14)
      game.say("The " .. name .. " sniffs about and settles in. I guess it lives here now. Maybe food will win it over.")
    end
    return
  end
  if target.kind == "stall" then
    if not target.label then if target.note then game.say(sentence(target.note)) end return end
    if not farmersMarket.stall then
      game.syncFreshness()
      local ok = farmersMarket.setUp(day.number, bag.built["base.wheelbarrow"])
      if ok then
        quests.event("stall")
        game.say("Crates out. People should come by from " .. marketData.opens .. " AM. (A serves, B fills the crates)")
      else
        game.say("Hmm, nothing to sell. I need to pick produce and load the wheelbarrow at the farm stand.")
      end
    elseif farmersMarket.front() then
      local words, paid = farmersMarket.serve(day.number)
      if paid and paid > 0 then quests.event("serve") end
      game.say(words)
    else
      local n = farmersMarket.refill()
      game.say(n > 0 and ("You fill the crates: " .. n .. " more on the table.") or "The crates are as full as they'll get.")
    end
    return
  end
  if target.kind == "villager" then
    local v = target.villager
    player.faceToward(v.x, v.y)
    if not v.def.townsfolk and v.talkedDay ~= day.number then stats.event("chat") end   -- once a day each
    -- how's the seedling she sold them? (src/seedlings.lua)
    local news = target.askSeedling and require("src.seedlings").ask(v.id) or nil
    local line, closer = villagers.talk(v, day.number, news)
    if news then
      effects.hearts(v.x, v.y - 14)
      if v.def.townsfolk then farmersMarket.addRep(require("data.seedlings").reputation) end
    end
    -- a task: they ask a favour, or Thea brings what they asked for
    -- (townsfolk too: the market farmer asks Thea to join the market)
    local taskLine = quests.talk(v.id)
    local reply = require("src.seedlings").reply(v.id)
    local greeting = v.def.name .. ': "' .. (taskLine or line) .. '"'
    if reply then
      game.say('{name}: "' .. reply .. '"')
      game.sayNext(greeting)
    else
      game.say(greeting)
    end
    if taskLine and news then game.sayNext(v.def.name .. ': "' .. news .. '"') end
    -- their notice at the village green: offer to hand it over (they still say hello if she keeps it)
    if not taskLine and not reply then require("src.requests").ask(game, state, v) end
    if closer then state.morningTip = "I think " .. v.def.name .. " and I are " .. villagers.levelName(v) .. " now." end
    return
  elseif target.kind == "building" then
    if target.open and target.building.shop == "seeds" then
      state.menu, state.menuIndex = "shop", 1          -- the general store: seeds to take home now
    elseif target.open and target.building.shop == "hardware" then
      state.menu, state.menuIndex = "hardware", 1      -- the hardware store: buy instead of crafting
    elseif target.open and target.building.shop == "bakery" then
      state.menu, state.menuIndex = "bakery", 1        -- the bakery: food, and a few vegetables sold
    elseif target.open and target.building.shop == "apothecary" then
      if #require("src.apothecary").rows() > 0 then state.menu, state.menuIndex = "apothecary", 1    -- sell foraged plants
      else game.say(require("data.apothecary").nothing) end
    elseif target.open then
      game.say(target.keeper.def.name .. " is right outside. I should say hello!")
    else
      local hours = ""
      if target.keeper then
        for _, part in ipairs(target.keeper.def.day) do
          if part[3] == "work" then hours = " Open " .. part[1] .. ":00 to " .. part[2] .. ":00." end
        end
      end
      game.say(target.building.closed .. hours)
    end
    return
  elseif target.kind == "repair" then
    if not target.ready then game.say(target.look) return end
    farm.apply({ type = "rebuild", id = target.repair.id })
    repairs.pay(target.repair)
    player.energy = player.energy - game.energyCost("repair")
    -- (she may have been standing in the gap: step her out, onto the farm side)
    if target.repair.kind == "fence_gap" then
      player.unstick(27 * map.TILE, (map.regions.farm.first + 24) * map.TILE)
    end
    player.startAction("pick")
    effects.sparkle((target.col - 0.5) * map.TILE, (target.row - 1) * map.TILE)
    game.say(target.done)
    stats.event("repair")
    return
  elseif target.kind == "clutter" then
    if target.look then game.say(target.look) return end
    if not target.label then return end
    local def = target.clutter.def
    farm.apply({ type = "clear", id = target.clutter.id })
    player.energy = player.energy - game.energyCost("clear")
    if def.gives then bag.add(def.gives[1], def.gives[2]) end
    if def.money then market.money = market.money + def.money end
    player.startAction("pick")
    effects.sparkle((target.col - 0.5) * map.TILE, (target.row - 1) * map.TILE)
    -- (the first tin says a little more: data/clutter.lua)
    local first = def.first and farm.finds and not (farm.finds.thought and farm.finds.thought[def.kind])
    if first then
      farm.finds.thought = farm.finds.thought or {}
      farm.finds.thought[def.kind] = true
    end
    game.say(first and def.first or def.said)
    quests.event("clear")
    return
  elseif target.kind == "find" then           -- the stones, or the brambles over Mum's cellar
    local words = require("data.farm_finds")
    if not target.label then return end
    if target.look then
      farm.finds.thought = farm.finds.thought or {}
      farm.finds.thought.brambles = true        -- (no need to wonder about it after this)
      game.say(words.cellar.look)
      return
    end
    if target.tin then
      farm.apply({ type = "openTin", id = target.tin.id })
      bag.add(target.tin.seeds .. "_seeds", target.tin.count)
      player.startAction("pick")
      effects.sparkle((target.col - 0.5) * map.TILE, (target.row - 1) * map.TILE)
      game.say(target.tin.said)
      return
    end
    if target.find == "stones" then
      if not farm.finds.read then
        farm.apply({ type = "readStones" })
        game.say(words.stones.read)
        return
      end
      farm.apply({ type = "leaveFlowers" })
      player.startAction("pick")
      game.say(day.season().frozen and words.stones.leftWinter or words.stones.left)
      return
    end
    local second = farm.cellar ~= nil
    farm.apply({ type = "cutBrambles" })
    player.energy = player.energy - game.energyCost(words.cellar.cost)
    for _, g in ipairs(words.cellar.gives) do bag.add(g[1], g[2]) end
    player.startAction("mow", nil, nil, require("src.farm_finds").rustSlow(farm, "mow"))
    effects.sparkle((target.col - 0.5) * map.TILE, (target.row - 1) * map.TILE)
    game.say(second and words.cellar.foundSecond or words.cellar.found)
    if not second then quests.event("craft", "base.cellar") end      -- autumn's "have a cellar ready"
    stats.event("clear")
    return
  elseif target.kind == "ruin" then
    if testing.on then
      -- testing mode only: rebuild it at once, to see the rebuilt one (the
      -- real way to rebuild comes with the skills)
      farm.apply({ type = "rebuild", id = target.building.id })
      player.unstick(player.x, player.y + 2 * map.TILE)
      game.say("Testing mode: " .. target.building.name:lower() .. " is rebuilt.")
    else
      game.say(target.building.ruinText)
    end
    return
  elseif target.kind == "locked" then
    game.say(target.text .. ".")
    return
  elseif target.kind == "boat_none" then
    return                               -- (rowing: hands are on the oars)
  elseif target.kind == "boat" then
    local boat = require("src.boat")
    if boat.aboard then
      boat.leave(player, target.col, target.row)
    else
      boat.board(player)
      if not state.rowedOnce then
        state.rowedOnce = true
        game.say("Dad's old canoe. I sat up front while he paddled from the back, round the bay on slow Onesday mornings (walk to paddle; by the shore, A to step out).")
      end
    end
    return
  elseif target.kind == "soak" then
    -- into the hot spring (src/hot_spring.lua); any button or step and she's out again
    require("src.hot_spring").enter(target.col, target.row)
    quests.event("soak")
    game.say(require("data.places").places["base.lookout_ridge"].soak)
    return
  elseif target.kind == "climb" then
    -- up a crag, or down again (src/climb.lua)
    local climb = require("src.climb")
    if target.down then climb.down(); return end
    climb.up(target.col, target.row)
    if not state.climbedOnce then
      state.climbedOnce = true
      game.say("Mum called this one the giant's staircase. I thought she'd made it just for me (push toward a crag to hop, A to climb down).")
    end
    return
  elseif target.kind == "watch" then
    -- a shy animal, watched from a little way off (src/shy_animals.lua)
    local a = target.shy
    game.say(require("src.shy_animals").watch(a))
    quests.event("watch", a.key, 1, a.place)
    return
  elseif target.kind == "hello" then
    -- a neighbour's cow, sheep and so on (src/livestock.lua)
    game.say(require("src.livestock").hello(target.animal))
    return
  elseif target.kind == "notice" then
    require("src.requests").board(game,state)
    return
  elseif target.kind == "mirror" then
    require("src.mirror").open(state)
  elseif target.kind == "look" then
    game.say(target.text)
    local region = map.regions[map.regionAt(player.feetTile())]
    quests.event("look", target.letter, 1, region and region.place)
    return
  elseif target.kind == "box" then
    -- sort through a box of junk: it's gone for good, and Thea keeps what's useful
    local found = house.sort(target.col, target.row)
    if not found then return end
    player.energy = player.energy - (testing.on and testing.freeEnergy and 0 or houseData.energy)
    player.startAction("pick")
    effects.dust((target.col - 0.5) * map.TILE, (target.row - 0.5) * map.TILE)
    for _, g in ipairs(found.gives or {}) do bag.add(g[1], g[2]) end
    if found.money then market.money = market.money + found.money end
    local left = house.boxesLeft()
    game.say(found.text .. (left > 0 and ("  (" .. left .. (left == 1 and " box" or " boxes") .. " to go)") or "  That was the last box!"))
    if house.sortedCount() == 1 then
      game.sayNext("There's a list tucked in the lid, in Dad's left-handed scrawl: all the jobs they couldn't get to. (Start, Fix-it list)")
    end
    local clothes = farm.finds and require("src.opening").clothesIn(house.sortedCount(), require("src.wardrobe").owned)
    if clothes then game.sayNext(clothes) end          -- (farms from before the opening don't have them)
    quests.event("sort")
    return
  end
  if target.kind == "raccoon" then
    player.faceToward(raccoon.x, raccoon.y)
    game.swing()
    local fx, fy = player.facingVector()
    effects.whoosh(player.x + fx * 10, player.y - 14 + fy * 6, fx, fy)
    raccoon.startle("shoo", player.x)
    game.say("Shoo! Off home with you. It won't be back tonight.")
    quests.event("turned")
  elseif target.kind == "critter" and target.label then
    local a = target.animal
    player.faceToward(a.x, a.y)
    player.startAction("pick")
    if a.tame then
      local name = a.def.name:lower()
      if critters.canOfferLesson(a, day.number) then
        if a.lastLesson ~= day.number
            and (a.skill or 0) < (a.def.training.maxSkill or 0)
            and farm.carrots < 1 then
          game.say("It'd practise better with a carrot as a treat.")
          return
        elseif a.lastLesson ~= day.number
            and (a.skill or 0) < (a.def.training.maxSkill or 0) then
          farm.carrots = farm.carrots - 1
          local result = critters.practise(a, day.number)
          stats.event("train")
          effects.hearts(a.x, a.y - 14)
          if result == "level" then
            game.say((a.nickname or "Your " .. name) .. " has got the hang of it!")
          else
            game.say("We practise together, me and " .. (a.nickname or "the " .. name) .. ". "
              .. (a.lessons or 0) .. " / " .. a.def.training.lessonsPerLevel .. " to the next skill level.")
          end
          return
        end
        -- Practised today or fully trained: fall through to petting below.
      end
      local message
      if require("src.bond").pet(a,day.number) then
        player.energy = math.min(stats.energyMax(), player.energy + (a.def.petEnergy or 0))
        message = "I scratch " .. (a.nickname or "the " .. name) .. "'s ears. +" .. (a.def.petEnergy or 0) .. " energy."
        quests.event("pet", a.id)      -- counts once a day
      else
        message = (a.nickname or "The " .. name) .. " blinks at you slowly."
      end
      game.say(require("src.stages").pet(a) or message)
      effects.hearts(a.x, a.y - 14)
    else
      if a.def.rescue and (a.fedDay == day.number or farm.carrots < 1) then
        game.say(target.note)
        return
      end
      if target.gentle then a.gentleDay = day.number else farm.carrots = farm.carrots - 1 end
      local result = critters.feed(a)
      effects.hearts(a.x, a.y - 14)
      stats.event("feed")
      if result == "tamed" then
        quests.event("tame", a.id)
        game.say("The " .. a.def.name:lower() .. " trusts me now! I think it'll stay on the farm."
          .. (a.def.tameNote and (" " .. a.def.tameNote) or ""))
      elseif target.gentle then
        game.say("Easy now... The " .. a.def.name:lower() .. " lets me stroke its back.")
      elseif a.state == "resting" then
        game.say("The tired " .. a.def.name:lower() .. " eats right from my hand. That means a lot to it.")
      else
        game.say("The " .. a.def.name:lower() .. " grabs the carrot, watching me.")
      end
    end
  elseif target.kind == "bed" then
    game.goToSleep("Time for a rest. Zzz...")
  elseif target.kind == "sit" and target.seat then
    require("src.sit").start(target.seat)
    if map.regionOfRow(target.row) == "house" then game.say(require("data.house").looks.C) end
  elseif target.kind == "rest" then
    require("src.rest").start(target.col, target.row)
    game.say("Dad's spot, and Mum's old quilt. I'll sit for a bit... (A or a step to get up)")
  elseif target.kind == "supper" then
    -- the screen fades, the rest of the day goes by, and it's evening
    local supper = require("data.opening").supper
    game.fade(function()
      if day.hour < supper.hour then game.passHours(supper.hour - day.hour) end
      player.energy = math.min(stats.energyMax(), player.energy + supper.energy)
      local onion = bag.count("base.walking_onion") > 0 and "base.walking_onion" or bag.count("base.green_onion") > 0 and "base.green_onion"
      local onions = onion ~= false
      if onions then bag.take(onion, 1) end
      game.say(supper.bread .. (bag.count("base.honey") > 0 and supper.honey or supper.butter)
        .. (onions and supper.onions or "") .. supper.evening)
      quests.event("supper")
    end)
  elseif target.kind == "bread" then
    -- into the bag, and how to eat it (data/opening.lua)
    local bread = require("data.opening").bread
    farm.finds.thought = farm.finds.thought or {}
    farm.finds.thought.lunch = true
    bag.add(bread.item, bread.count)
    player.startAction("pick")
    game.say(bread.say)
  elseif target.kind == "catalogue" then
    -- the first time, a page about how ordering works; then straight to the seeds
    local page = require("data.opening").catalogue
    local function open() state.menu, state.menuIndex = "catalogue", 1 end
    if farm.finds and not (farm.finds.thought and farm.finds.thought.read) then
      farm.finds.thought = farm.finds.thought or {}
      farm.finds.thought.read = true
      state.letter = { title = page.title, text = page.text, choice = "look through it", confirm = open }
      state.menu = "letter"
    else open() end
  elseif target.kind == "stove" then
    state.menu, state.menuIndex = "cook", 1
  elseif target.kind == "bench" then
    local n, names = require("src.seedlings").collect()
    if n > 0 then
      player.startAction("pick")
      effects.sparkle((target.col - 0.5) * map.TILE, (target.row - 1) * map.TILE)
      game.say(n .. " " .. names .. " seedlings, potted up! To plant (seed pouch), or for the farm stand.")
    else
      state.menu, state.menuIndex = "bench", 1
    end
  elseif target.kind == "rust" then          -- the workbench, while Dad's tools are still rusty
    farm.apply({ type = "cleanTool", id = target.rusty.tool })
    quests.event("scrub")
    player.startAction("pick")
    effects.sparkle((target.col - 0.5) * map.TILE, (target.row - 1) * map.TILE)
    game.say(target.rusty.said)
  elseif target.kind == "sharpen" then       -- the workbench in winter: one tool a press
    farm.apply({ type = "sharpen", id = target.dull.tool })
    player.startAction("pick")
    effects.sparkle((target.col - 0.5) * map.TILE, (target.row - 1) * map.TILE)
    game.say(target.dull.said)
  elseif target.kind == "workbench" then     -- the backpack, open at its Craft pocket
    state.menu, state.menuIndex, state.tab = "backpack", 1, 3
  elseif target.kind == "rack" and target.first then
    -- the first time: everything a first bed needs comes along (src/held_tools_context.lua)
    game.takeShedTools()
    player.startAction("pick")
    effects.sparkle((target.col - 0.5) * map.TILE, (target.row - 1) * map.TILE)
    quests.event("shed")
    game.say(require("data.opening").rack)
    return
  elseif target.kind == "rack" then
    state.menu, state.menuIndex = "rack", 1
  elseif target.kind == "mailbox" then
    if market.hasMail() then
      local n = market.collectMail()
      player.startAction("pick")
      effects.sparkle((target.col - 0.5) * map.TILE, (target.row - 1) * map.TILE)
      if n > 0 then game.say(n .. " seed packet" .. (n > 1 and "s" or "") .. " in the mail! Into my backpack they go (X).") end
    else
      state.menu, state.menuIndex = "mail", 1
    end
  elseif target.kind == "stand" then
    state.menu, state.menuIndex = "stand", 1
  elseif target.kind == "plant" and target.label then
    -- pick from a shrub (data/plants.lua)
    local item, n = plants.pick(target.plant, day.number)
    bag.add(item, n)
    stats.event("forage")
    player.startAction("pick")
    effects.sparkle((target.col - 0.5) * map.TILE, (target.row - 1) * map.TILE)
    game.say("+" .. n .. " " .. items[item].name:lower() .. ". " .. items[item].about)
  elseif target.kind == "tree" and target.pick then
    -- gather nuts or fruit from a tree (data/plants.lua)
    local item, n = plants.pick(target.pick, day.number)
    bag.add(item, n)
    stats.event("forage")
    player.startAction("pick")
    worldDraw.shakeTree(target.col, target.row, false)
    effects.sparkle((target.col - 0.5) * map.TILE, (target.row - 1) * map.TILE)
    game.say("+" .. n .. " " .. items[item].name:lower() .. ". " .. items[item].about)
  elseif target.kind == "tree" and target.tapAction == "set" then
    -- a spout into the trunk and a pail on it: sap drips in each morning
    if bag.take("base.sap_tap") then
      local def = map.treeDef(target.col, target.row)
      plants.setTap(target.col, target.row, def.id)
      player.startAction("pick")
      local tap = plantData.taps[def.id]
      game.say("Tapped! Just like Dad showed me. The pail should catch about " .. tap.perDay
        .. " pails a day while it runs (" .. plants.whenText(tap) .. "). Then boil it down to syrup on the stove.")
    end
  elseif target.kind == "tree" and target.tapAction == "collect" then
    local item, n = plants.collect(target.col, target.row)
    bag.add(item, n)
    player.startAction("pick")
    effects.splash((target.col - 0.5) * map.TILE, (target.row - 0.8) * map.TILE)
    game.say("+" .. n .. " pails of " .. items[item].name:lower() .. ". You have " .. bag.count(item)
      .. ". I should boil it into syrup at the stove before it turns (it keeps a few days).")
  elseif target.kind == "tree" and target.tapAction == "remove" then
    plants.removeTap(target.col, target.row)
    bag.add("base.sap_tap")
    player.startAction("pick")
    game.say("The sap's done for this year. Tap and pail back in the bag.")
  elseif target.kind == "tree" and target.label then
    local col, row = target.col, target.row
    if farm.apply({ type = "chop", col = col, row = row, day = day.number, by = "p1" }) then
      player.energy = player.energy - game.energyCost("chop")
      stats.event("chop")
      local slow = require("src.workshop").swing(game.currentTool(), "chop")
      player.startAction("chop", game.currentTool().icon, nil, slow)
      local felled = farm.lastFelled
      -- the hit lands partway through the swing (see chop in src/player.lua)
      game.wait(0.33 * slow, function()
        local x, y = (col - 0.5) * map.TILE, (row - 0.5) * map.TILE
        effects.clods(x, y - 6)
        worldDraw.shakeTree(col, row, felled)
        if felled then
          bag.add("base.wood", farming.tree.wood)
          effects.sparkle(x, y - 20)
          game.say("Timber! +" .. farming.tree.wood .. " wood. The stump should sprout again in "
            .. farming.tree.regrowDays .. " days.")
        else
          game.say("Thunk! A few more chops...")
        end
      end)
    end
  elseif target.kind == "stakes" and target.label and not state.stakeA then
    -- the first corner: the field now stretches from here to wherever Thea faces
    state.stakeA = { col = target.col, row = target.row }
    player.startAction("pick")
    game.say("First stake in. Now the opposite corner. (A sets it, B moves this one)")
  elseif target.kind == "stakes" and target.label then
    market.money = market.money - target.cost
    state.ploughOrder, state.placing, state.stakeA = target.field, false, nil
    player.startAction("pick")
    effects.sparkle((target.col - 0.5) * map.TILE, (target.row - 1) * map.TILE)
    game.say("Stakes in, $" .. target.cost .. " paid for " .. target.tiles
      .. " tiles. " .. farming.plough.who .. " says her horses will come at dawn to plough it.")
  elseif target.kind == "place" and target.label and state.placing == "base.bee_hotel" then
    state.beeHotel, state.placing = { col = target.col, row = target.row }, false
    game.applyUpgrades()
    player.startAction("pick")
    effects.sparkle((target.col - 0.5) * map.TILE, (target.row - 1) * map.TILE)
    game.say("The bee hotel is up! Mum always said a garden needs its wild bees. (Face it and press A to move it)")
  elseif target.kind=="place" and target.label and state.placing=="base.coop" then
    hens.place(target.col,target.row)
    state.placing = false
    game.applyUpgrades()
    player.startAction("pick")
    game.say(#hens.flock>0 and "There's the coop, all settled again." or "Now I can choose hens at the mailbox.")
  elseif target.kind=="coop" then
    player.startAction("pick")
    if hens.ready()>0 then
      hens.collect(bag)
      game.syncFreshness()
      game.say("Eggs for the farm stand. Thanks, girls!")
    else
      farm.plotAt(target.col,target.row).blocked = false
      hens.place(nil)
      state.placing = "base.coop"
      game.say("Where shall we put the coop? The hens can come along.")
    end
  elseif target.kind == "place" and target.label and state.placing == "base.beehive" then
    bees.hive, state.placing = { col = target.col, row = target.row }, false
    game.applyUpgrades()
    player.startAction("pick")
    effects.sparkle((target.col - 0.5) * map.TILE, (target.row - 1) * map.TILE)
    if bees.colony then
      game.say("The hive's in its new spot. The bees are buzzing, but they'll soon find their way home.")
    else
      game.say("The beehive is up! Now it needs bees. I can order a colony by mail in spring or early summer (mailbox).")
    end
  elseif target.kind == "place" and target.label and farm.coverDefs[state.placing] then
    -- a cold frame or tunnel section; with more in the bag she carries on to the next
    local id = state.placing
    if bag.take(id) and farm.apply({ type = "cover", plot = (target.corner or farm.plotAt(target.col, target.row)).id, cover = id, by = "p1" }) then
      player.startAction("pick")
      effects.sparkle((target.col - 0.5) * map.TILE, (target.row - 1) * map.TILE)
      game.say(farm.coverDefs[id].placed)
    end
    if bag.count(id) <= 0 then state.placing = false end
  elseif target.kind == "cover" and target.label then
    local id = target.plot.cover
    if farm.apply({ type = "uncover", plot = target.plot.id, by = "p1" }) then
      bag.add(id)
      player.startAction("pick")
      game.say("Up it comes, and into my bag. (X to set it down again)")
    end
  elseif target.kind == "place" and target.label then
    -- a scarecrow or wind chime: it comes out of the bag and starts fresh in its new spot
    local id = state.placing
    if bag.take(id) then
      deterrents.place(id, target.col, target.row, day.number)
      game.applyUpgrades()
      quests.event("place", id)
      player.startAction("pick")
      effects.sparkle((target.col - 0.5) * map.TILE, (target.row - 1) * map.TILE)
      game.say("The " .. game.placingName(id) .. " is up! It guards crops " .. deterrentDefs[id].radius
        .. " steps around it. I should move it every few days, and swap kinds now and then.")
    end
    state.placing = false
  elseif target.kind == "hive" and bees.ready() >= 1 then
    local jars, wax = bees.take()
    bag.add("base.honey", jars)
    if wax > 0 then bag.add("base.beeswax", wax) end
    player.startAction("pick")
    effects.sparkle((target.col - 0.5) * map.TILE, (target.row - 1) * map.TILE)
    game.say("Slowly, gently... " .. jars .. " jar" .. (jars == 1 and "" or "s") .. " of honey"
      .. (wax > 0 and (" and " .. wax .. " block" .. (wax == 1 and "" or "s") .. " of beeswax") or "")
      .. ". I left the bees their winter share, like Mum always did. (X: my bag)")
  elseif target.kind == "hive" then
    farm.plotAt(target.col, target.row).blocked = false
    bees.hive, state.placing = nil, "base.beehive"
    player.startAction("pick")
    game.say("Where should the hive go? Somewhere with flowers close by. (face an empty spot, A)")
  elseif target.kind == "hotel" then
    farm.plotAt(target.col, target.row).blocked = false
    state.beeHotel, state.placing = nil, "base.bee_hotel"
    player.startAction("pick")
    game.say("Where should the bee hotel go? (face an empty spot, A)")
  elseif target.kind == "deterrent" then
    local d = target.deterrent
    farm.plotAt(d.col, d.row).blocked = false
    deterrents.remove(d)
    bag.add(d.id)
    state.placing = d.id
    player.startAction("pick")
    game.say("Carrying the " .. game.placingName(d.id) .. ". A new spot should surprise the raccoon again. (face an empty spot, A)")
  elseif target.kind == "leaves" then
    if require("src.ground_litter").gather(farm,target.col,target.row) then game.say("I gathered 1 fibre.") end
  elseif target.kind == "pickup" then
    local item = pickups.take(target.pickup)
    bag.add(item)
    player.startAction("pick")
    effects.sparkle(target.pickup.x, target.pickup.y - 6)
    if target.pickup.item then game.say("+1 " .. items[item].name:lower() .. ". " .. items[item].about)
    else game.say("+1 " .. items[item].name:lower() .. ". I could make something with this (X).") end
  elseif target.kind == "well" and target.label then
    state.water = state.canCapacity
    player.startAction("fill", game.currentTool().icon)
    game.wait(0.2, function() effects.splash((target.col - 0.5) * map.TILE, (target.row - 0.8) * map.TILE) end)
    game.say("The can's full of cool well water.")
  elseif target.kind == "plot" and target.action then
    local tool = game.currentTool()
    local plot = target.plot
    if target.action == "pickPest" then
      local slug=plot.pest=="slug"
      if farm.apply{type="pickPest", plot=plot.id, by="p1"} then
        player.startAction("pick")
        game.say(slug and "Off to the damp grass with you." or "There. I'll leave you on the wild mustard.")
      end
      return
    end
    if target.action == "gatherSeed" then
      if farm.apply{type="gatherSeed", plot=plot.id, by="p1"} then
        player.startAction("pick")
        game.say("I've saved "..farming.seedYield.." seeds for next time.")
      end
      return
    end
    local action = { type = target.action, plot = plot.id, crop = tool.action == "plant" and state.seed or nil,
                     seedling = target.seedling or nil, by = "p1" }
    -- lifting carrots or onions with the garden fork
    action.fork = action.type == "harvest" and tool.action == "fork" and crops[plot.crop].root or nil
    local soilBefore = plot.soil
    if farm.apply(action) then
      player.energy = player.energy - game.energyCost(target.energyKey or action.type)
      if action.type == "water" then state.water = state.water - 1 end
      if action.type == "pour" then state.water = 0 end
      if action.type == "mulch" then bag.take(tool.item) end
      if action.type == "pile" then bag.take("base.earth") end      -- (with the shovel, or from the bag)
      if action.type == "plant" then bag.take(action.seedling and state.seed .. "_seedling" or market.seedItem(state.seed)) end
      if action.type == "dig" then bag.add("base.earth") end
      if target.aimed then player.faceToward(plot.x, plot.y) end
      playActionEffect(action.type == "pour" and "water" or action.type == "pull" and "weed" or action.type, plot, (action.type ~= "harvest" and action.type ~= "pull" or action.fork) and tool or nil)
      if action.type == "harvest" then quests.event("harvest", farm.lastPickedCrop, farm.lastPicked or 1)
      else quests.event(action.type, action.crop) end
      if action.seedling then game.say("In you go. A nice head start on the season, little " .. crops[action.crop].name:lower() .. ".")
      elseif action.type == "plant" then game.say(plantMessage({ soil = soilBefore }))
      elseif action.type == "harvest" then
        local n = farm.lastPicked or 1
        local picked = farm.lastPickedCrop or "base.carrot"
        if picked ~= "base.carrot" then bag.add(picked, n) end   -- carrots are counted on their own
        freshness.sync(picked, (picked == "base.carrot" and farm.carrots or bag.count(picked)), day.number)
        local more = (farm.picksLeft or 0) > 0
          and (" It will give " .. farm.picksLeft .. " more picking" .. (farm.picksLeft > 1 and "s" or "") .. ".") or ""
        game.say("I picked " .. n .. " " .. crops[picked].name:lower() .. "!" .. more .. " (X: my bag)")
      else game.say(MESSAGES[target.energyKey] or MESSAGES[action.type]) end
      -- materials: mowing gives fibre, and the broadfork turns up a stone now and then
      if action.type == "mow" then
        if farm.lastMowedMeadow then
          for _ = 1, farming.wild.meadowFibre do bag.add("base.fibre") end
          game.say("Swish! +" .. farming.wild.meadowFibre .. " fibre from the meadow.")
        else bag.add("base.fibre") end
      end
      -- a push tool carries on to the next tiles in the row
      if tool.row and tool.action == action.type then
        local n = 1
        for _, nextPlot in ipairs(farm.rowFrom(plot, action.type, player.facing, tool.row)) do
          if action.type == "plant" and market.seeds(state.seed) <= 0 then break end
          if not farm.apply({ type = action.type, plot = nextPlot.id, crop = action.crop, by = "p1" }) then break end
          n = n + 1
          player.energy = math.max(0, player.energy - game.energyCost(action.type) * farming.rowEffort)
          if action.type == "plant" then bag.take(market.seedItem(state.seed)) end
          if action.type == "mow" then bag.add("base.fibre") end
          quests.event(action.type, action.crop)
          game.wait(n * 0.1, function()
            if action.type == "mow" then effects.clippings(nextPlot.x, nextPlot.y + 2, 0)
            else effects.dust(nextPlot.x, nextPlot.y + 4) end
          end)
        end
        if n > 1 then
          game.say(action.type == "mow" and "Whirr! " .. n .. " patches at a push. +" .. n .. " fibre."
            or action.type == "rake" and n .. " beds, smooth and level, at a push."
            or n .. " patches sown in a row. Now a good drink of water, or they won't grow.")
        end
      end
      if action.type == "loosen" and plot.id % 3 == 0 and not plot.gaveStone then
        plot.gaveStone = true
        bag.add("base.stone")
        game.say("The " .. tool.name:lower() .. " turned up a stone! That'll come in handy. +1 stone")
      end
    end
  end
end

game.pressA = pressA
end
