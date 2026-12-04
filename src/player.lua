-- src/player.lua: Thea, drawn from assets/sprites/thea.png.
-- She is drawn about 24x48 pixels (one tile wide, two tall), but only her
-- feet (a small box at the bottom) bump into fences. That way her head can
-- overlap the fence row above her, like in most top-down games.

local map = require("src.map")
local palette = require("data.palette")
local sprites = require("src.sprites")

local player = {
  x = 180, y = 270,   -- position of her FEET, in game pixels
  width = 20,         -- drawn body width
  height = 44,        -- drawn body height
  footW = 16,         -- size of the box that bumps into things
  footH = 10,
  speed = 90,         -- pixels per second
  facing = "down",    -- down, left, right or up
  animTime = 0,       -- how long she has been walking, for the animation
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

-- Walking animation: stand, step A, stand, step B, and repeat.
local WALK_CYCLE = { 1, 2, 1, 3 }
local FRAME_TIME = 0.14   -- seconds per frame

function player.animate(dt, dx, dy)
  if dx ~= 0 or dy ~= 0 then
    -- face the way she is mostly moving
    if math.abs(dx) > math.abs(dy) then
      player.facing = dx < 0 and "left" or "right"
    else
      player.facing = dy < 0 and "up" or "down"
    end
    player.animTime = player.animTime + dt
  else
    player.animTime = 0   -- standing still
  end
end

function player.draw()
  local frame = 1
  if player.animTime > 0 then
    frame = WALK_CYCLE[math.floor(player.animTime / FRAME_TIME) % #WALK_CYCLE + 1]
  end
  local feetY = math.floor(player.y + player.footH / 2 + 0.5)
  local x = math.floor(player.x + 0.5)
  -- soft shadow under her feet
  love.graphics.setColor(palette.get("ink", 0.3))
  love.graphics.ellipse("fill", x, feetY - 2, 8, 3)
  -- the sprite is 24x48; its feet are at the bottom, 2 pixels up from the edge
  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(sprites.theaImage, sprites.thea[player.facing][frame], x - 12, feetY - 46)
end

return player
