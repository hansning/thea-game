local rules = require("data.pests")
local crops = require("data.crops")
local pests = {}

local function flowersNear(farm, p)
  local r = rules.radius
  for dy = -r, r do
    for dx = -r, r do
      if dx*dx + dy*dy <= r*r then
        local q = farm.plotAt(p.col+dx, p.row+dy)
        if q and q.crop and crops[q.crop].flower and farm.isReady(q) then return true end
      end
    end
  end
end

function pests.morning(farm, day)
  farm.ladybugNews = nil
  local plots = farm.plots
  local added = 0
  -- Vary which end of the garden gets first chance without using the game's RNG.
  for i = 1, #plots do
    local p = plots[(i + day*37 - 1) % #plots + 1]
    local kind = rules.hosts[p.crop]
    -- Future insect netting can set blocksCaterpillars in data/covers.lua.
    local net = kind == "caterpillar" and p.cover and farm.coverDefs[p.cover].blocksCaterpillars
    if farm.season == "winter" or net or not kind then
      p.pest = nil
    elseif p.pest == "aphids" and flowersNear(farm, p) then
      p.pest = nil
      if not farm.sawLadybugs then farm.sawLadybugs, farm.ladybugNews = true, rules.notice end
    elseif added < rules.maximum and day >= rules.firstDay and not p.pest and not p.weeds
        and (p.col + 3*p.row + day) % rules.interval == 0
        and not farm.isReady(p) and farm.stage(p) > 1 then
      p.pest = kind
      added = added + 1
    end
  end
end

return pests
