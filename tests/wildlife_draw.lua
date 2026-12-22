local count=0
local function noop() end
love={timer={getTime=function() return 1 end},graphics=setmetatable({draw=function(im,q) assert(im and q);count=count+1 end},{__index=function()return noop end})}
local draw=require("src.wildlife_draw")
local sprites=require("src.sprites")
sprites.painted={}
for id,def in pairs(require("data.painted").sheets) do
  sprites.painted[id]={def=def,image=true,quads={{1,2,3,4},{1,2,3,4}}}
end
local w=require("src.wildlife")
local map=require("src.map")
for _,region in ipairs({"north_woods","marsh","cedar_hollow","sandbar"}) do
 local p={}
 p.x,p.y=map.entryOf(region)
 w.update(0,region,p)
 for _,a in ipairs(w.list) do
  p.x,p.y=a.x,a.y
  w.update(0.1,region,p)
  draw(function(x,y,f) f() end,p)
  if a.id == "base.raccoon" then
    a.tired,a.throw = 5,0.15
    local calls=0
    draw(function(x,y,f) calls=calls+1; f() end,p)
    assert(calls>=2)
    w.resolve(a,"nap")
    draw(function(x,y,f) f() end,p)
  end
 end
end
assert(count>=6)
print("Draw calls",count)
love.math={random=math.random}
local pets=require("src.critters")
assert(pets.adoptRaccoon())
local resident=pets.get("base.rescue_raccoon")
pets.drawOne(resident)
resident.tame=true
pets.drawOne(resident)
