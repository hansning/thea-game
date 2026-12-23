-- Walk straight until something is in the way. Search around it on tile
-- centres, a few tiles per update. Routes are temporary, never saved.
local map = require("src.map")
local T = map.TILE
local route = {}

local function open(x,y)
  local c,r = map.tileOf(x,y)
  if r < 1 then
    return y >= map.doorY and c >= map.farmExit.c1 and c <= map.farmExit.c2
  end
  return c >= 1 and c <= map.farmCols and r <= map.farmRows
    and map.heightAt(c,r) >= 0 and not map.isSolid(x,y)
end

-- Check between the endpoints too, including thin tunnel walls.
local function clear(x,y,tx,ty)
  local dx,dy = tx-x,ty-y
  local n = math.ceil(math.max(math.abs(dx),math.abs(dy))/2)
  for i=1,n-1 do
    if not open(x+dx*i/n,y+dy*i/n) then return false end
  end
  return open(tx,ty)
end

local directions = {{1,0},{0,1},{-1,0},{0,-1}}
local function visit(s,c,r,from)
  if c<1 or c>map.farmCols or r<1 or r>map.farmRows then return end
  local key = (r-1)*map.farmCols+c
  if s.seen[key] then return end
  local x,y = (c-.5)*T,(r-.5)*T
  if not open(x,y) then s.seen[key]=true; return end
  if not clear(from.x,from.y,x,y) then return end
  s.seen[key]=true
  local cost = from.cost+1
  local score = cost + 2*(math.abs(s.c-c)+math.abs(s.r-r))
  local node = {c=c,r=r,x=x,y=y,prev=from,cost=cost,score=score}
  local q = s.queue
  local i = #q+1
  while i>1 and q[i-1].score < score do q[i]=q[i-1]; i=i-1 end
  q[i]=node
end

local function search(s,tx,ty)
  for _=1,12 do
    local node = table.remove(s.queue)
    if not node then return false end
    if math.abs(node.c-s.c)<=1 and math.abs(node.r-s.r)<=1 and clear(node.x,node.y,tx,ty) then
      local path = {}
      while node.prev do
        path[#path+1]=node
        node=node.prev
      end
      s.path,s.queue,s.seen = path,nil,nil
      return true
    end
    for _,d in ipairs(directions) do visit(s,node.c+d[1],node.r+d[2],node) end
  end
end

-- true = arrived, false = travelling, nil = no route. Only the two road
-- tiles at the north fence connect to the off-map entrance.
function route.step(a,tx,ty,speed,dt,turnBack)
  if not open(tx,ty) then a.route=nil; return nil end
  local c,r=map.tileOf(tx,ty)
  local s=a.route
  if s and (turnBack or s.c~=c or s.r~=r or s.x~=a.x or s.y~=a.y) then a.route,s=nil,nil end
  if s and s.queue then
    local found=search(s,tx,ty)
    if found==false then a.route=nil; return nil end
    if not found then return false end
  end
  local path=s and s.path
  local point=path and path[#path]
  local x,y=tx,ty
  if point then x,y=point.x,point.y end
  local dx,dy=x-a.x,y-a.y
  local dist=math.sqrt(dx*dx+dy*dy)
  local step=speed*dt
  if dist>step then x,y=a.x+dx/dist*step,a.y+dy/dist*step end
  -- Start a turn before reaching a trunk or the inside corner of a wall.
  -- Leave enough space to turn back towards a neighbouring tile centre.
  local ahead = math.min(dist, math.max(step, T/2))
  local blocked = not point and not turnBack and ahead>step and
    not clear(a.x,a.y,a.x+dx/dist*ahead,a.y+dy/dist*ahead)
  if blocked or not clear(a.x,a.y,x,y) then
    if turnBack then return nil end
    local col,row=map.tileOf(a.x,a.y)
    s={c=c,r=r,x=a.x,y=a.y,queue={},seen={}}
    local start={x=a.x,y=a.y,cost=0}
    visit(s,col,row,start)
    for _,d in ipairs(directions) do visit(s,col+d[1],row+d[2],start) end
    a.route=s
    return false
  end
  if dist>0 then
    a.facingRight=dx>0
    a.dirX,a.dirY=dx/dist,dy/dist
    a.moving=true
  end
  a.x,a.y=x,y
  if s then s.x,s.y=x,y end
  if dist>step then return false end
  if point then path[#path]=nil; return false end
  a.route=nil
  return true
end
return route
