local sprites = require("src.sprites")
local palette = require("data.palette")
local critters = require("src.critters")
local iso = require("src.iso")
local T = require("src.map").TILE
local wildlife = require("src.wildlife")
local function drawVisitor(a)
  local g, t = love.graphics, love.timer.getTime()
  local x, y = a.x, a.y
  g.setColor(palette.get("ink", 0.24))
  g.ellipse("fill", x, y, 8, 2)
  g.setColor(1,1,1)
  local bob = a.moving and math.abs(math.sin(t * 10)) * 1.5 or 0
  if a.id == "base.cottontail" then
    critters.drawOne(a)
  elseif a.id == "base.raccoon" then
    local pose = a.state == "forage" and "eat" or (a.moving and "prowl" or "sit")
    if not sprites.drawPainted("base.raccoon_painted", pose, t, x, y-bob, not a.facingRight) then
      g.draw(sprites.raccoonImage, sprites.raccoon[1], x, y, 0, a.facingRight and -1 or 1, 1, 12, 22)
    end
  else
    sprites.drawPainted(a.id, "stand", t, x, y-bob, a.facingRight)
  end
  if a.state == "alert" or a.state == "chase" then
    g.setColor(palette.get("cream"))
    g.circle("fill", x, y-35, 6)
    g.setColor(palette.get("apple"))
    g.rectangle("fill", x-1, y-39, 2, 5)
    g.circle("fill", x, y-32, 1)
    if a.state == "alert" and a.spec.territorial then
      -- The shrinking bar shows how long Thea has to back away.
      g.setColor(palette.get("cream"))
      g.rectangle("fill", x-9, y-28, 18, 3)
      g.setColor(palette.get("apple"))
      g.rectangle("fill", x-8, y-27, 16*math.max(0,a.timer)/a.spec.alert, 1)
    end
  end
end

return function(add, player)
  for _, a in ipairs(wildlife.list) do
    if math.abs(a.x-player.x) < 16*T and math.abs(a.y-player.y) < 16*T then
      add(a.x, a.y, function() iso.standAt(a.x, a.y, function() drawVisitor(a) end) end)
    end
  end
end
