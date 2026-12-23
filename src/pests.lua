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

local function sheltered(h,p)
  return h and h.occupied and (p.col-h.col)^2+(p.row-h.row)^2<=rules.toad.radius^2
end

function pests.morning(farm, day, rained)
  local house=farm.toadHouse
  if house and farm.season=="winter" then house.occupied=nil end
  farm.ladybugNews = nil
  local plots = farm.plots
  local added = 0
  -- Vary which end of the garden gets first chance without using the game's RNG.
  for i = 1, #plots do
    local p = plots[(i + day*37 - 1) % #plots + 1]
    local kind = rules.hosts[p.crop]
    local slug = rained and p.crop and not p.pest and not p.glass
      and require("src.map").regionAt(p.col,p.row)=="farm"
      and (rules.slug.hosts[p.crop] or farm.stage(p)==1)
      and not sheltered(house,p)
    if slug then kind="slug" end
    -- Netting prevents egg laying. It cannot remove an existing pest, and slugs crawl under it.
    local net = kind == "caterpillar" and p.cover and farm.coverDefs[p.cover].blocksCaterpillars
    if farm.season == "winter" or not p.crop then
      p.pest = nil
    elseif p.pest=="slug" and sheltered(house,p) then
      p.pest = nil
    elseif p.pest == "aphids" and flowersNear(farm, p) then
      p.pest = nil
      if not farm.sawLadybugs then farm.sawLadybugs, farm.ladybugNews = true, rules.notice end
    elseif kind and not net and added < rules.maximum and day >= rules.firstDay and not p.pest and not p.weeds
        and (p.col + 3*p.row + day) % rules.interval == 0
        and not farm.isReady(p) and (slug or farm.stage(p) > 1) then
      p.pest = kind
      added = added + 1
    end
  end
  -- A new resident starts hunting tonight, after this morning's checks.
  if house and farm.season~="winter" and day%rules.toad.interval==0 then house.occupied=true end
end

return pests
