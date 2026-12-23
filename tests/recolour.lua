-- Pixel regression for the hero mask. Two 2x2 frames with uneven lighting,
-- partial transparency, unmarked pixels and both skin and hair.
local sprites = require("src.sprites")
local wardrobe = require("src.wardrobe")
local looks = require("data.looks")
local skin,hair = looks.skin[4],looks.hair[5]
local picture = {getWidth=function() return 4 end, getHeight=function() return 2 end}
local mask = {getWidth=picture.getWidth,getHeight=picture.getHeight}
function picture:getPixel(x,y)
  local light = 0.2+0.1*x+0.05*y
  return light,light*0.75,light*0.5,y==0 and 1 or 0.5
end
function mask:getPixel(x,y)
  if x==3 and y==1 then return 0,0,0 end
  if x%2==0 then return 1,0,0 end
  return 0,1,0
end
sprites.heroMask = function() return mask,picture end
for id,sheet in pairs(require("data.painted").sheets) do
  if id:find("^base.look_thea") then sheet.frame = {2,2} end
end
local checked = 0
sprites.wear = function(_,layers)
  local fn = layers[1].recolour
  for x=0,3 do
    local a,b,c = picture:getPixel(x,0)
    local d,e,f = picture:getPixel(x,1)
    local weight = x==3 and 0 or 0.5
    local avg = {a+d*weight,b+e*weight,c+f*weight}
    for y=0,1 do
      local r,g,b,alpha = picture:getPixel(x,y)
      local u,v,w,t = fn(x,y,r,g,b,alpha)
      local expected = {r,g,b}
      for i,actual in ipairs({u,v,w}) do
        if x%2==0 then
          local light = math.min(1.25,(r+g+b)*(1+weight)/(avg[1]+avg[2]+avg[3]))
          expected[i] = math.min(1,hair.colour[i]*light)
        elseif x~=3 or y==0 then
          expected[i] = math.min(1,expected[i]*skin.colour[i]*(1+weight)/avg[i])
        end
        assert(actual==expected[i])
      end
      assert(t==alpha)
      checked = checked+1
    end
  end
end
wardrobe.dress("thea",{top="base.shirt_sky"},{skin=skin.id,hair=hair.id})
assert(checked==8)      -- (one sheet now, not a walking and a working one)
local recolour = require("src.recolour")
assert(not recolour.mapper({}, {}, nil))
function mask:getPixel() return 0,0,1 end
local leg = recolour.mapper({"body","comb","legs"},{legs={1,0,0}},mask,picture,{2,2})
local r,g,b = leg(0,0,picture:getPixel(0,0))
assert(r>0 and g==0 and b==0)
print("PASS every hero fixture pixel, missing mask and third channel")
