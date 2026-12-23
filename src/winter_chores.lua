-- Saved with the farm, including an empty list after the day's work.
local day = require("src.day")
local farm = require("src.farm")
local map = require("src.map")
local hens = require("src.hens")
local pickups = require("src.pickups")
local chores = {}
local labels = {snow="Brush snow off", ice="Knock ice out", wood="Stack branches"}

local function byTile(a,b)
  if a.row~=b.row then return a.row<b.row end
  return a.col<b.col
end

-- The branch to stack: one near the farmhouse, a different one from day to day,
-- or the closest on the farm if none are near. Sorted first, so two players agree.
local function pickBranch()
  local branches={}
  for _,p in ipairs(pickups.list) do
    if p.kind=="branch" and map.regionAt(p.col,p.row)=="farm" then
      branches[#branches+1]=p
    end
  end
  if #branches==0 then return nil end
  table.sort(branches,byTile)
  local near={}
  for _,p in ipairs(branches) do
    if pickups.nearHome(p.col,p.row) then near[#near+1]=p end
  end
  if #near>0 then return near[day.number%#near+1] end
  local best,bestDist
  for _,p in ipairs(branches) do
    local d=pickups.fromHome(p.col,p.row) or 0
    if not best or d<bestDist then best,bestDist=p,d end
  end
  return best
end

local function snowy(p)
  return p and (p.cover=="base.cold_frame" or p.cover=="base.tunnel" or p.glass)
end

local function present(t)
  if t.kind=="ice" then
    return hens.coop and hens.coop.col==t.col and hens.coop.row==t.row and #hens.flock>0
  elseif t.kind=="snow" then
    return snowy(farm.plotAt(t.col,t.row))
  end
  local p=pickups.at(t.col,t.row)
  return p and p.kind=="branch" and p
end

function chores.morning(today,yesterday)
  farm.chores={}
  if not day.season().frozen then return end
  local options={}
  local function offer(kind,p)
    if p and map.regionAt(p.col,p.row)=="farm" then
      options[#options+1]={kind=kind,col=p.col,row=p.row}
    end
  end
  if today.snow or yesterday.snow then
    local beds={}
    for _,p in ipairs(farm.covers) do
      if snowy(p) then beds[#beds+1]=p end
    end
    for _,rep in ipairs(map.repairs) do
      if rep.kind=="cold_frame" then
        local p=farm.plotAt(rep.tiles[1][1],map.regions.farm.first+rep.tiles[1][2]-1)
        if p and p.glass then beds[#beds+1]=p end
      end
    end
    if #beds>0 then offer("snow",beds[day.number%#beds+1]) end
  end
  if (today.snow or today.id=="base.frost") and #hens.flock>0 then offer("ice",hens.coop) end
  if yesterday.wind or yesterday.snow then
    local p=pickBranch()
    if p then offer("wood",p) end
  end
  for i=1,math.min(2,#options) do
    farm.chores[i]=options[(day.number+i-1)%#options+1]
  end
end

function chores.target(c,r)
  for _,t in ipairs(farm.chores) do
    if t.col==c and t.row==r and present(t) then
      return {kind="chore",col=c,row=r,label=labels[t.kind]}
    end
  end
end

function chores.finish(c,r)
  for i,t in ipairs(farm.chores) do
    if t.col==c and t.row==r and present(t) then
      table.remove(farm.chores,i)
      if t.kind=="wood" then
        pickups.take(present(t))
        -- The ordinary branch is worth one. Occasionally it splits in two.
        local n=day.dayOfSeason()%(2*#require("data.calendar").weekdays)==0 and 2 or 1
        require("src.bag").add("base.wood",n)
        return "I've stacked the dry pieces by the door. +"..n.." wood."
      end
      local memory=day.number%3==0
      if t.kind=="snow" then
        require("src.stats").event("water")
        return memory and "Mum always used the soft side of the broom. I do too." or "I can see the dark earth again."
      end
      require("src.stats").event("pet")
      return memory and "Dad used to whistle while the hens drank. I know the tune." or "There. I can hear those little beaks tapping again."
    end
  end
end
return chores
