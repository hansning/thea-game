local map = require("src.map")
local farm = require("src.farm")
local player = require("src.player")
local day = require("src.day")
local plants = require("src.plants")          -- picking from shrubs and nut trees; sap taps
local bag = require("src.bag")
local letter = require("src.letter")
local crops = require("data.crops")
local testing = require("data.testing")
local tools = require("data.tools")

return function(game)
local state = game.state

-- What Thea has in hand: the big tools she chose at the rack, the
-- watering can, and the seeds and materials in her bag (data/tools.lua, size)
local function toolById(id)
  for _, t in ipairs(tools) do if t.id == id then return t end end
end
-- Does Thea have this tool yet? (data/tools.lua "from": a new game starts with
-- empty hands, and every hand tool hangs in the shed until she takes them down)
local SHED, SHED_TOOLS = "base.garden_shed", "base.shed_tools"
local function hasShedTools() return state.learned[SHED_TOOLS] == true end
local function toolOwned(t)
  if testing.on and testing.allTools then return true end   -- data/testing.lua
  if t.from == "shed" then return hasShedTools() end
  if t.from == "quest" then
    return state.learned[t.id] == true or (hasShedTools() and require("src.quests").status[t.quest] ~= nil)
  end
  if t.from == "made" then return bag.built[t.id] == true end
  return true
end
local HANDS = { id = "base.hands", name = "Empty hands" }
local function handTools()
  local list = {}
  for _, t in ipairs(tools) do
    local carried = false
    for _, id in ipairs(state.carried) do if id == t.id then carried = true end end
    if testing.on and testing.allTools then carried = true end   -- data/testing.lua
    if not toolOwned(t) then carried = false end
    -- (the can and the seed pouch are always with her once she has them; earth and
    -- mulch only come along while there's some in her bag)
    local small = t.size ~= "big" and toolOwned(t) and (not t.item or bag.count(t.item) > 0)
    if carried or small then table.insert(list, t) end
  end
  return list
end
-- Away from the farm the tools stay home and her hands are free (Hans, 2026-12-23),
-- except in the wild places: there she holds one tool that could fend an animal off
-- (data/tools.lua "defence"), from those she carries. It can't dig or chop out there, so
-- it's handed out without its "action". state.toolIndex is kept for when she's home.
local function toolsHere()
  local _, row = player.feetTile()
  return map.onFarm(row)
end
local away = {}           -- tool ID -> the tool as she holds it away from home
local function wildTools()
  local list = {}
  local region = map.regions[map.regionAt(player.feetTile()) or ""]
  if region and region.wild then
    for _, t in ipairs(handTools()) do
      if t.defence then
        away[t.id] = away[t.id] or { id = t.id, name = t.name, icon = t.icon, held = t.held or t.action, defence = t.defence }
        list[#list + 1] = away[t.id]
      end
    end
  end
  list[#list + 1] = HANDS
  return list
end
local function wildTool()
  local list = wildTools()
  for i, t in ipairs(list) do if t.id == (state.wildTool or "base.shovel") then return t, i, list end end
  return list[1], 1, list
end
local function currentTool()
  if not toolsHere() then state.hand = {}; return (wildTool()) end
  state.hand = handTools()
  if #state.hand == 0 then state.toolIndex = 1; return HANDS end   -- (nothing yet: the tools are in the shed)
  state.toolIndex = math.max(1, math.min(state.toolIndex, #state.hand))
  -- the bag's things come and go (earth, mulch): she keeps hold of the same tool
  local held = state.hand[state.toolIndex]
  if state.heldId and held.id ~= state.heldId and #state.hand ~= state.handCount then
    for i, t in ipairs(state.hand) do if t.id == state.heldId then state.toolIndex, held = i, t end end
  end
  state.heldId, state.handCount = held.id, #state.hand
  return held
end
local function selectTool(id)
  for i, t in ipairs(handTools()) do
    if t.id == id then state.toolIndex, state.heldId = i, id; return true end
  end
  return false
end

-- L and R: switch tools
local function switchTool(step)
  if not toolsHere() then              -- (out in the wild: the tools for a scuffle, or empty hands)
    local _, i, list = wildTool()
    if #list > 1 then
      state.wildTool = list[(i - 1 + step) % #list + 1].id
      game.say(currentTool().name)
    end
    return
  end
  local list = handTools()
  if #list == 0 then
    game.say("Nothing to work with yet. Dad kept his tools in the shed.")
    return
  end
  currentTool()                        -- (the list and the place in it are up to date)
  state.toolIndex = (state.toolIndex - 1 + step) % #list + 1
  state.heldId = list[state.toolIndex].id
  game.say(currentTool().name)
end

-- Shooing an animal: a swing with whatever is in her hand, or a wave of her arms
-- (Hans, 2026-12-23: no broom out of nowhere)
local heldTools = require("data.held_tools")
local function swing()
  local tool = currentTool()
  local held = (tool.held or tool.action or "") .. "_swing"
  if heldTools[held] then player.startAction("sweep", nil, held) else player.startAction("shoo") end
end

-- The tool that fits what Thea is facing (the next step for that ground).
-- Returns a tool id, or nil if any tool will do. It's only for the note by the A
-- button: the game never changes what's in her hand (Hans, 2026-12-25: "way too random").
local function bestToolFor(col, row)
  local letter = map.letter(col, row)
  if map.isTree(col, row) then
    if farm.isStump(col, row) then return nil end
    -- (no axe when there's sap to tap or collect, or nuts or fruit to gather)
    local def, plant = map.treeDef(col, row), map.plantAt(col, row)
    if plants.tapAt(col, row) then return nil end
    if plants.sapRunning(def.id, day.number) and bag.count("base.sap_tap") > 0 then return nil end
    if plant and plants.canPick(plant, day.number) then return nil end
    return "base.axe"
  end
  local rep = map.repairAt(col,row)
  if rep and rep.kind=="pump" and map.isMended(rep.id) then return "base.watering_can" end
  if letter == "w" then return "base.watering_can" end
  local plot = farm.plotAt(col, row)
  if not plot or plot.blocked then return nil end
  if farm.isWater(plot) then return "base.watering_can" end
  if farm.isReady(plot) then                                   -- any tool can pick
    return crops[plot.crop].root and "base.garden_fork" or nil   -- (the fork lifts roots best)
  end
  if plot.crop then return plot.wet <= 0 and "base.watering_can" or nil end
  if plot.overgrown then return nil end                         -- (weeds come out by hand)
  if farm.isTall(plot) then return "base.scythe" end
  if plot.soil == "grass" or plot.soil == "hard" then
    return plot.field and "base.broadfork" or nil
  end
  if plot.soil == "loose" then return "base.rake" end
  if plot.soil == "bed" then return "base.carrot_seeds" end
end

-- Aiming (Hans, 2026-12-25: "aiming the tools is also annoying"). The D-pad turns her in
-- eight directions and she has to step to turn, so the tile she means is often just beside
-- the one she faces. When what she holds can't do anything on the tile in front, the A
-- button goes to the closest tile around her where it can: standing in the middle of a bed,
-- pressing A again and again does the whole bed. Never the shovel, the axe or earth: those
-- change the ground for good, so they only work where she points.
local function ripeFor(plot, tool)
  if not plot or plot.blocked or plot.height < 0 then return false end
  if plot.overgrown or farm.isReady(plot) or plot.pest == "caterpillar" or plot.pest == "slug" then return true end
  if plot.vineOf then return false end
  local act = tool.action
  if act == "water" then return state.water > 0 and plot.wet <= 0 and (plot.crop ~= nil or plot.soil == "bed") end
  if plot.crop then return false end
  if act == "rake" or act == "loosen" then return farm.canApply({ type = act, plot = plot.id }) end
  if act == "mow" then return farm.isTall(plot) and not (tool.row and plot.soil == "meadow") end
  if act == "plant" then
    return plot.soil == "bed" and (bag.count(state.seed .. "_seedling") > 0 or bag.count(state.seed .. "_seeds") > 0)
  end
  return false
end
local AIMED = { dig = true, pile = true, chop = true }
-- plot = the one she faces (or nil). Returns it, or a better one close by.
local function aim(plot)
  local tool = currentTool()
  if AIMED[tool.action or ""] or ripeFor(plot, tool) then return plot end
  local c, r = player.feetTile()
  local fx, fy = player.facingVector()
  local best, bestScore
  for dr = -1, 1 do for dc = -1, 1 do
    local p = farm.plotAt(c + dc, r + dr)
    if p ~= plot and ripeFor(p, tool) then
      -- the closest to where she looks: a little ahead of her feet
      local x, y = (c + dc - 0.5) * map.TILE - (player.x + fx * 14), (r + dr - 0.5) * map.TILE - (player.y + fy * 14)
      local score = x * x + y * y
      if not best or score < bestScore then best, bestScore = p, score end
    end
  end end
  return best or plot
end

-- Every frame: the tool this ground needs, if it isn't the one in her hand
-- (main.lua says so by the A button). nil when what she holds will do.
local function noteTool()
  state.missingTool = nil
  if not toolsHere() then return end
  local fc, fr = player.facingTile()
  local near = farm.plotAt(fc, fr) and aim(farm.plotAt(fc, fr))
  if near then fc, fr = near.col, near.row end      -- (the tile A would work on)
  local id = bestToolFor(fc, fr)
  local best = id and toolById(id)
  local held = currentTool()
  -- (a push tool does the same job as its hand tool)
  if best and held.action ~= best.action then state.missingTool = best end
end
-- Is it with her (L / R), or still on the rack?
local function inHand(id)
  for _, t in ipairs(handTools()) do if t.id == id then return true end end
  return false
end

-- The first time at the rack: what a first bed needs comes along (the rake, the can
-- and the seed pouch). The rest hang there until she wants them.
local function takeShedTools()
  state.learned[SHED_TOOLS] = true
  state.carried = { "base.rake" }
  selectTool("base.rake")
end

-- At the tool rack: take a big tool, or put one back. Three at most : taking a fourth puts back the one she's had longest.
local CARRY = 3
local function onRack(tool)
  for i, id in ipairs(state.carried) do
    if id == tool.id then
      table.remove(state.carried, i)
      game.say("I hang the " .. tool.name:lower() .. " back on the rack.")
      return
    end
  end
  local note = ""
  if #state.carried >= CARRY then
    local old = toolById(table.remove(state.carried, 1))
    note = " (and put back the " .. old.name:lower() .. ")"
  end
  table.insert(state.carried, tool.id)
  selectTool(tool.id)
  require("src.quests").event("fetch", tool.id)
  game.say("I take the " .. tool.name:lower() .. note .. ".")
end

game.SHED = SHED
game.aim = aim
game.noteTool = noteTool
game.inHand = inHand
game.takeShedTools = takeShedTools
game.hasShedTools = hasShedTools
game.currentTool = currentTool
game.onRack = onRack
game.switchTool = switchTool
game.swing = swing
game.toolById = toolById
game.toolOwned = toolOwned
require("src.workshop").owned = toolOwned      -- (which tools hang on its rack)
end
