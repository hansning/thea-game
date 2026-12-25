-- Pixel regression for the hero mask. Two 2x2 frames with uneven lighting,
-- partial transparency, unmarked pixels and both skin and hair.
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
love = love or {}
love.image = { newImageData = function() return mask end }
-- the averages the tool writes down (tools/make_tryon_art.py): each colour, by how solid the pixel is
local function average(x)
  local a,b,c = picture:getPixel(x,0)
  local d,e,f = picture:getPixel(x,1)
  local w = x==3 and 0 or 0.5                  -- (one pixel isn't marked)
  return {(a+d*w)/(1+w),(b+e*w)/(1+w),(c+f*w)/(1+w),1}
end
local marks = {}
for x=0,3 do marks[x+1] = {part=x%2==0 and "hair" or "skin",average=average(x),{x,0,1,2}} end
local checked = 0
function picture:mapPixel(change,x0,y0,w,h)
  for x=x0,x0+w-1 do
    for y=y0,y0+h-1 do
      local r,g,b,alpha = self:getPixel(x,y)
      local got = {change(x,y,r,g,b,alpha)}
      local avg,expected = average(x),{r,g,b}
      for i=1,3 do
        if x%2==0 then
          expected[i] = math.min(1,hair.colour[i]*math.min(1.25,(r+g+b)/(avg[1]+avg[2]+avg[3])))
        elseif x~=3 or y==0 then
          expected[i] = math.min(1,expected[i]*skin.colour[i]/avg[i])
        end
        assert(math.abs(got[i]-expected[i])<1e-9)
      end
      assert(got[4]==alpha)
      checked = checked+1
    end
  end
end
wardrobe.colour(picture,{outfit={},with={skin=skin.colour,hair=hair.colour}},marks,"mask")
assert(checked==8)
local recolour = require("src.recolour")
assert(not recolour.mapper({}, {}, nil))
function mask:getPixel() return 0,0,1 end
local leg = recolour.mapper({"body","comb","legs"},{legs={1,0,0}},mask,picture,{2,2})
local r,g,b = leg(0,0,picture:getPixel(0,0))
assert(r>0 and g==0 and b==0)
print("PASS every hero fixture pixel, missing mask and third channel")
