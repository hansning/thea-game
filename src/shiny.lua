-- Same visitor all day, including after a reload. Keep the farm RNG untouched.
local data = require("data.wildlife")
local palette = require("data.palette")
local guide = require("src.field_guide")
local shiny = {}

function shiny.roll(patch, day)
  local seed = day*day % 2147483647
  for i=1,#patch do seed=(seed*131+patch:byte(i))%2147483647 end
  seed=(seed*16807)%2147483647
  return seed%data.shinyOdds==0
end

function shiny.record(id)
  local key = "shiny."..id
  if guide.has(key) then return end
  guide.see(key)
  return data.colours[id].name
end

function shiny.found(id) return guide.has("shiny."..id) end

function shiny.tint(a)
  if a.shiny then
    local variant = data.colours[a.def.rescue and "base.raccoon" or a.id]
    love.graphics.setColor(palette.get(variant.tint))
  else
    love.graphics.setColor(1,1,1)
  end
end

-- A four-point glint remains readable even when the tint is hard to see.
function shiny.glint(x,y)
  local g = love.graphics
  local size = 5+math.sin(love.timer.getTime()*3)
  g.setColor(palette.get("bark"))
  g.circle("fill",x,y,4)
  g.setColor(palette.get("wheat_light"))
  g.polygon("fill",x-size,y,x,y-1.5,x+size,y,x,y+1.5)
  g.polygon("fill",x,y-size-1,x+1.5,y,x,y+size+1,x-1.5,y)
end

return shiny
