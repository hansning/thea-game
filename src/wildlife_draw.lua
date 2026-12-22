local sprites = require("src.sprites")
local palette = require("data.palette")
local critters = require("src.critters")
local iso = require("src.iso")
local T = require("src.map").TILE
local shiny = require("src.shiny")
local wildlife = require("src.wildlife")
local function drawVisitor(a)
  local g, t = love.graphics, love.timer.getTime()
  local x, y = a.x, a.y
  g.setColor(palette.get("ink", 0.24))
  g.ellipse("fill", x, y, 8, 2)
  shiny.tint(a)
  local bob = a.moving and math.abs(math.sin(t * 10)) * 1.5 or 0
  if a.id == "base.cottontail" then
    critters.drawOne(a)
  elseif a.id == "base.raccoon" then
    local pose = (a.sleeping or a.dozing) and "rest" or a.state == "forage" and "eat" or (a.moving and "prowl" or "sit")
    if not sprites.drawPainted("base.raccoon_painted", pose, t, x, y-bob, not a.facingRight) then
      g.draw(sprites.raccoonImage, sprites.raccoon[1], x, y, 0, a.facingRight and -1 or 1, 1, 12, 22)
    end
  else
    local pose = (a.sleeping or a.dozing) and "rest" or a.state == "forage" and "eat" or (a.moving and "walk" or "stand")
    sprites.drawPainted(a.id, pose, t, x, y-bob, a.facingRight)
  end
  if a.shiny and a.id~="base.cottontail" then shiny.glint(x-17,y-22) end
  if a.tired then
    local fraction = math.max(0,a.tired/require("data.encounter").tired)
    g.setColor(palette.get("ink"))
    g.rectangle("fill",x-15,y-30,30,5)
    g.setColor(palette.get("wheat_light"))
    g.rectangle("fill",x-14,y-29,28*fraction,3)
    g.ellipse("line",x,y,13,6)
  elseif a.sleeping or a.dozing then
    g.setColor(palette.get("ink"))
    g.print("z",x+4,y-33,0,0.4,0.4)
  elseif a.combat then
    local s = a.combat
    g.setColor(palette.get("ink"))
    g.rectangle("fill",x-13,y-34,26,5)
    g.setColor(palette.get(s.flash > 0 and "cream" or "apple"))
    g.rectangle("fill",x-12,y-33,24*s.hp/s.rival.stamina,3)
    if s.enemy == "warn" then
      g.setColor(palette.get("wheat_light"))
      g.rectangle("fill",x-12,y-27,24*s.clock/s.warning,2)
    end
  elseif a.state == "alert" or a.state == "chase" then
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
      if a.throw then
        local ratio = 1-a.throw/require("data.encounter").lasso.flight
        add(a.x,a.y+1,function()
          local g = love.graphics
          local x,y = iso.point(a.x,a.y)
          local px,py = iso.point(player.x,player.y)
          py = py-iso.liftAt(player.x,player.y)-16
          y = y-iso.liftAt(a.x,a.y)-6
          x,y = px+(x-px)*ratio,py+(y-py)*ratio-16*math.sin(math.pi*ratio)
          g.push("all")
          g.setLineWidth(1.5)
          g.setColor(palette.get("wheat_light"))
          g.line(px,py,x-10,y)
          g.ellipse("line",x,y,10,5)
          g.pop()
        end)
      end
      local s = a.combat
      if s and s.aim then
        local aim = s.aim
        add(aim.x,aim.y,function()
          iso.standAt(aim.x,aim.y,function()
            love.graphics.setColor(palette.get("lake_light",0.8))
            love.graphics.ellipse("fill",aim.x,aim.y,9,4)
          end)
        end)
      end
      if s and s.mark then
        local p = s.mark
        add(p.x,p.y+1,function()
          iso.standAt(p.x,p.y,function()
            local g = love.graphics
            g.push("all")
            g.setColor(palette.get("apple",0.85))
            g.setLineWidth(1.5)
            g.ellipse("line",p.x,p.y,14,7)
            g.pop()
          end)
        end)
      end
      add(a.x, a.y, function() iso.standAt(a.x, a.y, function() drawVisitor(a) end) end)
    end
  end
end
