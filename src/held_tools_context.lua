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

-- What Thea has in hand: the two big tools she chose at the rack, the
-- watering can, and the seeds and materials in her bag (data/tools.lua, size)
local function toolById(id)
  for _, t in ipairs(tools) do if t.id == id then return t end end
end
-- Does Thea have this tool yet? (data/tools.lua "from": a new game starts
-- with the shovel and the can; the shed holds the scythe, rake and axe)
local SHED = "base.garden_shed"
local function toolOwned(t)
  if testing.on and testing.allTools then return true end   -- data/testing.lua
  if t.from == "shed" then return farm.rebuilt[SHED] == true end
  if t.from == "skill" then return state.learned[t.id] == true end
  if t.from == "made" then return bag.built[t.id] == true end
  return true
end
local function handTools()
  local list = {}
  for _, t in ipairs(tools) do
    local carried = false
    for _, id in ipairs(state.carried) do if id == t.id then carried = true end end
    if testing.on and testing.allTools then carried = true end   -- data/testing.lua
    if not toolOwned(t) then carried = false end
    if t.size ~= "big" or carried then table.insert(list, t) end
  end
  return list
end
-- Away from the farm the tools stay home and her hands are free (Hans, 2026-12-23),
-- except in the wild places: there she holds one tool that could fend an animal off
-- (data/tools.lua "defence"), from those she carries. It can't dig or chop out there, so
-- it's handed out without its "action". state.toolIndex is kept for when she's home.
local HANDS = { id = "base.hands", name = "Empty hands" }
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
  state.toolIndex = math.max(1, math.min(state.toolIndex, #state.hand))
  return state.hand[state.toolIndex]
end
local function selectTool(id)
  for i, t in ipairs(handTools()) do
    if t.id == id then state.toolIndex = i; return true end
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
  local n = #handTools()
  state.toolIndex = (state.toolIndex - 1 + step) % n + 1
  -- she chose this herself: don't swap it automatically while she faces this tile
  local fc, fr = player.facingTile()
  state.manualTile = fc .. "," .. fr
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
-- Returns a tool id, or nil if any tool will do.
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
  if farm.isTall(plot) then return "base.scythe" end
  if plot.soil == "grass" or plot.soil == "hard" then
    -- the broadfork once she knows it; until then the shovel digs farmland over
    local knows = state.learned["base.broadfork"] or (testing.on and testing.allTools)
    if not plot.field then return knows and "base.broadfork" or nil end   -- (it says "not farmland")
    return knows and "base.broadfork" or "base.shovel"
  end
  if plot.soil == "loose" then return "base.rake" end
  if plot.soil == "bed" then return "base.carrot_seeds" end
end

-- Every frame: pick the right tool for what she faces, if she has it.
-- If she doesn't, remember which one she'd need, to say so.
local function autoPickTool()
  state.missingTool = nil
  if not toolsHere() then return end
  local fc, fr = player.facingTile()
  local key = fc .. "," .. fr
  if state.manualTile == key then return end      -- she chose for herself
  state.manualTile = nil
  local id = bestToolFor(fc, fr)
  -- a push tool for the same job, if she brought one along and it can work here
  local best, plot = id and toolById(id), farm.plotAt(fc, fr)
  for _, t in ipairs(best and plot and handTools() or {}) do
    if t.row and t.action == best.action and farm.rowTile(t.action, plot) then id = t.id end
  end
  if not id or currentTool().id == id then return end
  if not selectTool(id) then state.missingTool = toolById(id) end
end

-- At the tool rack: take a big tool, or put one back. Two at most: taking a
-- third puts back the one she's had longest.
local function onRack(tool)
  for i, id in ipairs(state.carried) do
    if id == tool.id then
      table.remove(state.carried, i)
      game.say("I hang the " .. tool.name:lower() .. " back on the rack.")
      return
    end
  end
  local note = ""
  if #state.carried >= 2 then
    local old = toolById(table.remove(state.carried, 1))
    note = " (and put back the " .. old.name:lower() .. ")"
  end
  table.insert(state.carried, tool.id)
  selectTool(tool.id)
  game.say("I take the " .. tool.name:lower() .. note .. ".")
end

game.SHED = SHED
game.autoPickTool = autoPickTool
game.currentTool = currentTool
game.onRack = onRack
game.switchTool = switchTool
game.swing = swing
game.toolById = toolById
game.toolOwned = toolOwned
require("src.workshop").owned = toolOwned      -- (which tools hang on its rack)
end
