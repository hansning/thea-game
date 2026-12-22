local breeds = require("data.breeds")
local hens = require("src.hens")
local sprites = require("src.sprites")
local palette = require("data.palette")
local iso = require("src.iso")
local art = {}
local cache = {}

-- One small stand-in per breed, in case the painted sheet is missing.
local function standIn(breed)
  local g = love.graphics
  local canvas = g.newCanvas(48,48)
  g.push("all")
  g.setCanvas(canvas)
  g.origin()
  g.setShader()
  g.setScissor()
  g.clear(0,0,0,0)
  local function oval(colour,x,y,w,h)
    g.setColor(palette.get(colour))
    g.ellipse("fill",x,y,w,h)
  end
  for _,x in ipairs({19,28}) do
    oval("carrot",x,39,1.5,6)
    oval("carrot_dark",x-2,44,4,1)
  end
  oval("driftwood",37,22,7,9)
  oval(breed.coat,37,20,6,8)
  oval("driftwood",24,28,16,12)
  oval(breed.coat,24,27,15,11)
  oval(breed.cheeks and "lake_dark" or "sand_light",27,27,10,6)
  oval("barn_red",10,26,3,5)
  oval(breed.coat,13,19,9,10)
  if breed.cheeks then oval("lake_light",14,24,8,5) end
  if breed.comb=="floppy" then
    oval("apple",13,9,8,5)
    oval("barn_red",19,13,4,6)
  else
    oval("apple",12,10,breed.comb=="tiny" and 3 or 5,2)
  end
  oval("ink",10,18,2,2)
  g.setColor(palette.get("carrot"))
  g.polygon("fill",6,19,0,22,7,24)
  g.pop()
  return canvas
end

-- One hen. w = where she walks (src/hens.lua), or nil for a still picture
-- of the breed. The painted hens face the lower left; going right mirrors them.
function art.bird(id,x,y,scale,w)
  local g = love.graphics
  local right = w and math.cos(w.angle)>math.sin(w.angle)
  local now = love.timer.getTime()
  local step = w and w.moving and math.floor(now*5)%2
  local s = scale*0.5
  local breed = breeds.kinds[id]
  local sheet = sprites.painted["base.hens"]
  g.setColor(1,1,1)
  if sheet then
    local col, bob = 1, 0
    if w and math.cos(w.angle)+math.sin(w.angle)<0 then
      col, bob = 4, step or 0                              -- one picture from behind: she bobs instead
    elseif step then col = step+1
    elseif w and (now+breed.row*0.7)%3<1.2 then col = 3    -- standing about: a peck now and then
    end
    g.draw(sheet.image,sheet.quads[breed.row][col],x,y-bob,0,right and -s or s,s,24,46)
  else
    if not cache[id] then cache[id] = standIn(breed) end
    g.setBlendMode("alpha","premultiplied")
    g.draw(cache[id],x,y-(step or 0),0,right and -s or s,s,24,46)
    g.setBlendMode("alpha")
  end
end

function art.coop(box)
  box(2,2,22,22,17,0,"fence_light","fence","fence_dark")
  box(7,21,16,23,11,0,"fence_dark","ink","bark")
  for i=0,4 do
    box(-1,-1+i*2,25,25-i*2,2,17+i*2,"apple","barn_red","barn_dark")
  end
end

function art.add(add)
  if require("src.day").isNight() then return end
  for i,w in ipairs(hens.walk) do
    add(w.x,w.y,function()
      iso.standAt(w.x,w.y,function() art.bird(hens.flock[i].breed,w.x,w.y,0.75,w) end)   -- small enough for the coop
    end)
  end
end
return art
