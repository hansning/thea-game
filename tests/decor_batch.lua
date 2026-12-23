-- Exercise the real yard and stills recording path without a window.
local function noop() end
local baked, draws, spritesAdded = 0, 0, 0
local function texture(w,h)
  return {getDimensions=function() return w,h end, release=noop, setFilter=noop,
    mapPixel=noop, newImageData=function(self) return self end}
end
local g = setmetatable({}, {__index=function() return noop end})
love={graphics=g, math={random=math.random}}
g.newCanvas=function(w,h) baked=baked+1; return texture(w,h) end
g.newImage=function(data) return data end
g.newQuad=function(x,y,w,h,sw,sh)
  assert(x>=0 and y>=0 and x+w<=sw and y+h<=sh)
  return {x,y}
end
g.transformPoint=function(x,y) return x,y end
g.getColor=function() return 1,1,1,1 end
g.newSpriteBatch=function()
  local n=0
  return {getCount=function() return n end,setColor=noop,
    add=function(_,quad) assert(quad);n=n+1 end,
    setDrawRange=function(_,first,count) assert(first==1);spritesAdded=count end}
end
g.draw=function() draws=draws+1 end
local farm=require("src.farm")
local yard=require("src.yard_draw")
local sprites=require("src.sprites")
local stills=require("src.stills")
farm.setup()
farm.decor={}
local paints=require("data.paints").order
for i=1,60 do
  local id=require("src.decor").order[(i-1)%3+1]
  farm.decor[i]={col=100+i,row=100,decor=id,tint=id=="base.birdhouse" and paints[i%4+1] or nil}
end
local function frame(res)
  local list={}
  local function add(_,_,fn) list[#list+1]={still=true,draw=fn} end
  local vis={x0=-10000,y0=1500,x1=10000,y1=10000}
  yard.draw(add,noop,noop,vis,function() return 0 end,false,{},true,res)
  assert(#list==60)
  assert(stills.build(list))
  draws=0
  stills.draw(list,1,#list,noop,noop)
  assert(draws==1 and spritesAdded==60)
end
-- Without painted art the private sheet still batches. The shared sheet
-- may be replaced when fences are baked at a different resolution.
frame(2)
frame(2)
assert(baked==1)
local shared=texture(2048,1024)
sprites.sharedSheet=function() return shared end
sprites.shareDecor=function() return shared,672,576 end
frame(1)
frame(2)
shared=texture(2048,1024)
frame(2)
assert(baked==4)
