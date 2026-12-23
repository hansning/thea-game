local farm = require("src.farm")
local player = require("src.player")
local raccoon = require("src.raccoon")
local critters = require("src.critters")
local catching = require("src.catching")
local effects = require("src.effects")
local quests = require("src.quests")
local stats = require("src.stats")            -- Thea's own stats and skills
local farmersMarket = require("src.farmers_market")
local tins = require("data.paints").tins
local farming = require("data.farming")

return function(game)
local state = game.state

-- B button: a swing with whatever is in her hand, or a wave. It works anywhere (it's fun),
-- and if the raccoon is close it gets a fright and stays away longer.
local function pressB()
  if player.isBusy() then return end
  if state.placing == "base.field_stakes" then
    if state.stakeA then          -- pull up the first stake and choose again
      state.stakeA = nil
      game.say("Stake pulled up. Where should the first corner go? (B to stop)")
      return
    end
    game.say("No new field for now. I can always write to " .. farming.plough.who .. " again (mailbox).")
    state.placing = false
    return
  end
  if state.placing then
    if tins[state.placing] then
      state.placing = false
      game.say("I'll put the tin away for now.")
      return
    end
    game.say("The " .. game.placingName(state.placing) .. " goes back in my bag. I can set it down any time (X).")
    state.placing = false
    return
  end
  if catching.crate then
    game.say("My hands are full with this crate. (A lets the " .. catching.crateName() .. " out)")
    return
  end
  -- at the market stall, B fills the crates from the wheelbarrow
  if state.target and state.target.kind == "stall" and farmersMarket.stall then
    local n = farmersMarket.refill()
    game.say(n > 0 and ("You fill the crates: " .. n .. " more on the table.") or "The crates are as full as they'll get.")
    return
  end
  -- B is the wildlife button: a tired animal goes in the crate...
  local crateWhat = catching.crateTarget(player, critters.inReach(player))
  if crateWhat then
    local x, y = crateWhat == "raccoon" and raccoon.x or crateWhat.x, crateWhat == "raccoon" and raccoon.y or crateWhat.y
    player.faceToward(x, y)
    player.startAction("pick")
    catching.crateIt(crateWhat)
    stats.event("crate")
    effects.sparkle(x, y - 10)
    if crateWhat == "raccoon" then
      game.say("Got you! The raccoon grumbles in the crate. I'll carry it to the gate in the fence (A).")
    else
      game.say("In the crate! I could let the " .. catching.crateName() .. " go at the gate, or let it live on the farm (A).")
    end
    return
  end
  -- ...and a bug goes in the net, for a close look
  local bug = not raccoon.inReach(player) and not critters.inReach(player) and catching.bugInReach(player)
  if bug then
    player.faceToward(bug.x, bug.y)
    player.startAction("sweep")
    effects.sparkle(bug.x, bug.y - 16)
    game.say(catching.netBug(bug))
    quests.event("net", bug.id)
    return
  end
  local target = state.target
  if target.liftTrellis and not raccoon.inReach(player) and not critters.inReach(player)
      and farm.apply{type="liftTrellis",plot=target.plot.id} then
    player.startAction("pick")
    game.say("I'll keep this trellis for another bed.")
    return
  end
  if target.kind=="decor" then
    if farm.apply{type="liftDecor",plot=target.plot.id} then player.startAction("pick") end
    return
  end
  if target.kind=="toadHouse" then
    if farm.apply{type="moveToadHouse",plot=farm.plotAt(target.col,target.row).id} then
      state.placing="base.toad_house"
      game.say("I'll find another shady spot.")
    end
    return
  end
  if target.kind=="cellar" then
    if farm.apply{type="moveCellar",plot=farm.plotAt(target.col,target.row).id} then
      state.placing = "base.cellar"
    else game.say(target.note) end
    return
  end
  if target.kind=="bin" and not raccoon.inReach(player) and not critters.inReach(player)
      and farm.apply{type="moveBin",plot=target.plot.id} then
    state.placing = "base.compost_bin"
    game.say("Where should the empty bin go?")
    return
  end
  if target.kind == "plot" and target.plot and target.plot.weeds
      and not raccoon.inReach(player) and not critters.inReach(player)     -- (they come first)
      and farm.apply({ type = "weed", plot = target.plot.id, by = "p1" }) then
    player.startAction("pick")
    game.say("A little more room to grow. One scrap for the compost bin.")
    return
  end
  if target.kind == "plot" and target.saveSeed
      and not raccoon.inReach(player) and not critters.inReach(player)
      and farm.apply{type="saveSeed", plot=target.plot.id, by="p1"} then
    player.startAction("pick")
    game.say("I'll leave this one for "..farming.seedMornings.." mornings, like Mum did.")
    return
  end
  if raccoon.inReach(player) then player.faceToward(raccoon.x, raccoon.y)
  elseif critters.inReach(player) then player.faceToward(critters.inReach(player).x, critters.inReach(player).y) end
  game.swing()
  local fx, fy = player.facingVector()
  effects.whoosh(player.x + fx * 12, player.y - 10 + fy * 8, fx, fy)
  if raccoon.inReach(player) then
    raccoon.startle("swing", player.x)
    critters.callPets()                        -- the cat comes running to help
    game.say("Swish! The raccoon's seeing stars. Off home it goes.")
    quests.event("turned")
    return
  end
  -- a gentle sweep tires a wild animal out; a tired one sits down to rest
  local a = critters.inReach(player)
  if a and not a.tame and not a.def.rescue then
    player.faceToward(a.x, a.y)
    local result = critters.tire(a, player.x, player.y)
    critters.callPets()
    local name = a.def.name:lower()
    if result == "rest" then
      game.say("The " .. name .. " is tired and sits down. Now might be the time for a carrot"
        .. (catching.crateTarget(player, a) and ", or crate it (B)." or "."))
    else
      game.say("Swish! The " .. name .. " hops away, puffing a little.")
    end
  end
end

game.pressB = pressB
end
