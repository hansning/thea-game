local farm = require("src.farm")
local raccoon = require("src.raccoon")
local critters = require("src.critters")
local deterrents = require("src.deterrents")
local deterrentDefs = require("data.deterrents")
local tins = require("data.paints").tins
local animalDefs = require("data.animals")

return function(game)

-- The plain name of something Thea can carry and set down
local function placingName(id)
  if require("src.decor").known(id) then return require("data.items")[id].name:lower() end
  if tins[id] then return tins[id].colour.." paint" end
  if id == "base.bee_hotel" then return "bee hotel" end
  if id=="base.trellis" then return "trellis" end
  if id=="base.toad_house" then return "toad house" end
  if id=="base.cellar" then return "cold cellar" end
  if id=="base.compost_bin" then return "compost bin" end
  if id=="base.finished_compost" then return "finished compost" end
  if id == "base.coop" then return "hen coop" end
  if id == "base.beehive" then return "beehive" end
  if id == "base.field_stakes" then return "field stakes" end
  if farm.coverDefs[id] then return farm.coverDefs[id].short end
  if animalDefs[id] then return animalDefs[id].name:lower() end   -- a tame fox on guard
  return deterrentDefs[id].name:lower()
end

local function guardName(id)
  local pet = critters.get(id)
  return pet and pet.nickname or ("My " .. placingName(id))
end

-- Why the raccoon walked past a deterrent, and what to do about it: it's
-- used to that one in its spot (move it), or to that whole kind of thing
-- (try another kind for a while). See src/deterrents.lua.
local function usedToAdvice(d)
  if deterrents.wariness(raccoon.id, deterrentDefs[d.id].kind) < 1 then
    return "It's getting used to that sort of thing. Maybe I should try a different kind of deterrent for a while."
  end
  return "It knows that spot by now. I should move it somewhere new."
end

game.guardName = guardName
game.placingName = placingName
game.usedToAdvice = usedToAdvice
end
