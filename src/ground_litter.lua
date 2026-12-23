-- Saved positions, independent of the global random stream. Recheck ground
-- when drawing or interacting because a bed can be made during the day.
local day, map = require("src.day"), require("src.map")
local L = {}
local paths = map.find("d")
local leafy={M=true,Y=true,O=true,["base.pawpaw"]=true,["base.black_walnut"]=true,["base.shagbark_hickory"]=true,["base.black_willow"]=true}
function L.open(farm,c,r)
  if map.regionAt(c,r)~="farm" or map.repairAt(c,r) then return false end
  local p=farm.plotAt(c,r)
  if not p then return map.letter(c,r)=="d" end
  return not (p.crop or p.blocked or p.trellis or p.vineOf or farm.underCover(p)
    or farm.standingOn(p) or farm.isWater(p) or p.soil=="bed" or p.soil=="loose")
end

function L.at(farm,list,c,r)
  for i,t in ipairs(list) do
    if t.col==c and t.row==r and L.open(farm,c,r) then return i end
  end
end

function L.gather(farm,c,r)
  local i=L.at(farm,farm.leaves,c,r)
  if not i then return false end
  table.remove(farm.leaves,i)
  require("src.bag").add("base.fibre")
  farm.version=farm.version+1
  return true
end

function L.stage()
  return day.hour>=18 and 0 or day.hour>=14 and 1 or day.hour>=11 and 2 or 3
end

function L.morning(farm,rained,today)
  farm.puddles={}
  farm.version=farm.version+1
  if day.season().key~="autumn" then farm.leaves={} end
  if day.season().frozen or today.snow or today.id=="base.frost" then return end
  local function add(list,c,r)
    if not L.open(farm,c,r) or L.at(farm,farm.leaves,c,r) or L.at(farm,farm.puddles,c,r) then return false end
    list[#list+1]={col=c,row=r}
    return true
  end
  if day.season().key=="autumn" then
    local n=0
    for i=1,#map.trees do
      local t=map.trees[(day.number*37+i-1)%#map.trees+1]
      if leafy[t.letter] and not farm.isStump(t.col,t.row)
        and add(farm.leaves,t.col,t.row+1) then n=n+1 end
      if n==3 then break end
    end
  end
  if not rained or today.rain then return end
  for _,pool in ipairs({paths,farm.plots}) do
    local n=0
    for i=1,#pool do
      local p=pool[(day.number*53+i-1)%#pool+1]
      if (pool==paths or p.soil=="hard") and add(farm.puddles,p.col,p.row) then n=n+1 end
      if n==3 then break end
    end
  end
end
return L
