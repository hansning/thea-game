-- src/player.lua: Thea. For now she is made of coloured rectangles.
-- She is drawn about 24x48 pixels (one tile wide, two tall), but only her
-- feet (a small box at the bottom) bump into fences. That way her head can
-- overlap the fence row above her, like in most top-down games.

local map = require("src.map")
local palette = require("data.palette")

local player = {
  x = 180, y = 270,   -- position of her FEET, in game pixels
  width = 20,         -- drawn body width
  height = 44,        -- drawn body height
  footW = 16,         -- size of the box that bumps into things
  footH = 10,
  speed = 90,         -- pixels per second
}

-- Can her feet stand at (x, y) without touching a fence?
local function fits(x, y)
  local hw, hh = player.footW / 2, player.footH / 2
  return not (map.isSolid(x - hw, y - hh) or map.isSolid(x + hw - 1, y - hh)
    or map.isSolid(x - hw, y + hh - 1) or map.isSolid(x + hw - 1, y + hh - 1))
end

function player.update(dt, dx, dy)
  -- Move sideways and up/down separately, so Thea slides along fences
  local nx = player.x + dx * player.speed * dt
  if fits(nx, player.y) and nx > 0 and nx < map.width then player.x = nx end
  local ny = player.y + dy * player.speed * dt
  if fits(player.x, ny) and ny > 0 and ny < map.height then player.y = ny end
end

function player.distanceTo(x, y)
  return math.sqrt((player.x - x) ^ 2 + (player.y - y) ^ 2)
end

function player.draw()
  -- Round to whole pixels so she stays crisp
  local x = math.floor(player.x - player.width / 2 + 0.5)
  local top = math.floor(player.y + player.footH / 2 - player.height + 0.5)
  -- shadow
  love.graphics.setColor(palette.get("ink", 0.3))
  love.graphics.rectangle("fill", x + 2, top + player.height - 4, player.width - 4, 4)
  -- legs, jacket, head, hair
  love.graphics.setColor(palette.get("bark"))
  love.graphics.rectangle("fill", x + 4, top + 32, 5, 10)
  love.graphics.rectangle("fill", x + 11, top + 32, 5, 10)
  love.graphics.setColor(palette.get("thea"))
  love.graphics.rectangle("fill", x + 1, top + 16, player.width - 2, 18)
  love.graphics.setColor(palette.get("skin"))
  love.graphics.rectangle("fill", x + 3, top + 2, 14, 14)
  love.graphics.setColor(palette.get("ink"))
  love.graphics.rectangle("fill", x + 2, top, 16, 5)   -- hair
  love.graphics.rectangle("fill", x + 6, top + 8, 2, 2)  -- eyes
  love.graphics.rectangle("fill", x + 12, top + 8, 2, 2)
end

return player
