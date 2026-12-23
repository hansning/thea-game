local map = require("src.map")
local bag = require("src.bag")
local D = {order={"base.stepping_stone","base.edging","base.birdhouse"}, limit=60}
local bird="base.birdhouse"
function D.known(id)
  for _,item in ipairs(D.order) do if item==id then return true end end
  return false
end

-- Keep only occupied plots in the drawing list. Collision is shared by
-- walkers, wandering animals and companions through map.isSolid.
function D.clear(farm)
  for _,p in ipairs(farm.decor or {}) do
    if p.decor==bird then map.setPart(p.col,p.row,nil) end
    p.decor,p.tint,p.blocked=nil,nil,nil
  end
  farm.decor,farm.savedTints={},{}
end

function D.register(farm,p)
  farm.decor[#farm.decor+1]=p
  p.blocked=true
  if p.decor==bird then map.setPart(p.col,p.row,{{0,0,map.TILE,map.TILE}}) end
end

function D.problem(farm,p,id)
  if #farm.decor>=D.limit then return "I can have 60 decorations. I'll lift one first." end
  if not D.known(id) or bag.count(id)<1 then return "I'll need to make one first." end
  if not p or map.regionAt(p.col,p.row)~="farm" or p.crop or p.blocked or p.vineOf or p.trellis
    or farm.underCover(p) or farm.standingOn(p) or farm.isWater(p) or map.repairAt(p.col,p.row)
    or map.isSolid(p.x,p.y) then return "I need open, dry ground on the farm." end
end

function D.apply(farm,p,a)
  if a.type=="setDecor" then
    bag.take(a.item)
    p.decor=a.item
    if p.decor==bird then p.tint=table.remove(farm.savedTints) end
    D.register(farm,p)
  else
    bag.add(p.decor)
    if p.decor==bird then
      map.setPart(p.col,p.row,nil)
      if p.tint then table.insert(farm.savedTints,p.tint) end
    end
    for i,q in ipairs(farm.decor) do if q==p then table.remove(farm.decor,i) break end end
    p.decor,p.tint,p.blocked=nil,nil,nil
  end
end

function D.shape(farm,p)
  if p.decor==bird then return "birdhouse" end
  if p.decor=="base.stepping_stone" then return "stoneStep" end
  local function edge(c,r)
    local q=farm.plotAt(c,r)
    return q and q.decor=="base.edging"
  end
  local c,r=p.col,p.row
  if edge(c,r+1) or edge(c,r-1) then return "edgeColumn" end
  return "edgeRow"
end
return D
