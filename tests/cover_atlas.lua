-- Keep every cover pose inside unused space on the shared farm picture.
local painted=require("data.painted")
local def=painted.shared
local taken={}
local function reserve(x,y,w,h,id)
  assert(x>=0 and y>=0 and x+w<=def.w and y+h<=def.h,id)
  for _,r in ipairs(taken) do
    assert(x+w<=r.x or r.x+r.w<=x or y+h<=r.y or r.y+r.h<=y,id.." overlaps "..r.id)
  end
  taken[#taken+1]={x=x,y=y,w=w,h=h,id=id}
end
local function size(file)
  local f=assert(io.open("assets/sprites/painted/"..file,"rb"))
  local bytes=f:read(24)
  f:close()
  local function number(i)
    local a,b,c,d=bytes:byte(i,i+3)
    return ((a*256+b)*256+c)*256+d
  end
  return number(17),number(21)
end
for _,entry in ipairs(def.sheets) do
  local id,x,y=unpack(entry)
  local w,h=144,192
  if id~="garden.marks" then w,h=size(painted.sheets[id].file) end
  reserve(x,y,w,h,id)
end
reserve(672,576,192,400,"decor")
local x,y,w,h=unpack(def.spare)
reserve(x,y,w,h,"fences")
local covers=painted.sheets["base.covers"]
local cw,ch=size(covers.file)
assert(cw==460 and ch==432)
local seen={}
for _,strip in ipairs(def.covers) do
  local col,row,n,u,v,dx,dy,left,width=unpack(strip)
  assert(left>=0 and left+width<=covers.frame[1])
  for i=0,n-1 do
    local key=(row+i)*10+col
    assert(not seen[key])
    seen[key]=true
    reserve(u+i*dx,v+i*dy,width,76,"cover "..key)
  end
end
for name,pose in pairs(covers.poses) do
  for _,col in ipairs(pose.frames) do assert(seen[pose.row*10+col],name) end
end
