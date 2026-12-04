-- src/player.lua: Thea, drawn from assets/sprites/thea.png.
-- She is drawn about 24x48 pixels (one tile wide, two tall), but only her
-- feet (a small box at the bottom) bump into fences. That way her head can
-- overlap the fence row above her, like in most top-down games.

local map = require("src.map")
local palette = require("data.palette")
local sprites = require("src.sprites")

local player = {
  x = map.startX, y = map.startY,   -- position of her FEET, in game pixels
  width = 20,         -- drawn body width
  height = 44,        -- drawn body height
  footW = 16,         -- size of the box that bumps into things
  footH = 10,
  speed = 90,         -- pixels per second
  facing = "down",    -- down, left, right or up
  animTime = 0,       -- how long she has been walking, for the animation
  action = nil,       -- what she is busy doing right now, if anything
  actionTime = 0,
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

-- Which way is "facing" as a step in x and y?
local FACING_STEP = {
  down = { 0, 1 }, up = { 0, -1 }, left = { -1, 0 }, right = { 1, 0 },
}

function player.facingVector()
  local v = FACING_STEP[player.facing]
  return v[1], v[2]
end

-- The tile under her feet, as column and row (counting from 1)
function player.feetTile()
  return math.floor(player.x / map.TILE) + 1, math.floor(player.y / map.TILE) + 1
end

-- The tile she is facing: the one just in front of her feet.
-- This is where the A button acts, and where the cursor is drawn.
function player.facingTile()
  local fx, fy = player.facingVector()
  local px = player.x + fx * 16
  local py = player.y + fy * 14
  return math.floor(px / map.TILE) + 1, math.floor(py / map.TILE) + 1
end

-- Turn to look at a point (used to face the raccoon before shooing it)
function player.faceToward(x, y)
  local dx, dy = x - player.x, y - player.y
  if math.abs(dx) > math.abs(dy) then
    player.facing = dx < 0 and "left" or "right"
  else
    player.facing = dy < 0 and "up" or "down"
  end
end

-- Actions: a short pose that she holds while doing something.
--   "crouch" for planting and picking, "reach" for shooing, "sweep" for the broom.
-- While an action plays she can't walk, so it reads clearly.
local ACTION_TIME = { crouch = 0.35, reach = 0.35, sweep = 0.4 }

-- icon (optional) = a tool picture from tools.png to show in her hands
function player.startAction(kind, icon)
  player.action = kind
  player.actionTime = 0
  player.actionIcon = icon
end

function player.isBusy()
  return player.action ~= nil
end

-- Walking animation: stand, step A, stand, step B, and repeat.
local WALK_CYCLE = { 1, 2, 1, 3 }
local FRAME_TIME = 0.14   -- seconds per frame
local CROUCH, REACH = 4, 5  -- columns in thea.png

function player.animate(dt, dx, dy)
  if player.action then
    player.actionTime = player.actionTime + dt
    if player.actionTime >= ACTION_TIME[player.action] then player.action = nil end
    return
  end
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

-- The broom swings in an arc in front of her during a sweep
local function drawBroom(x, feetY)
  local t = player.actionTime / ACTION_TIME.sweep           -- 0 to 1
  local fx, fy = player.facingVector()
  local base = math.atan2(fy, fx) - math.pi / 2              -- broom head points this way
  local angle = base + (0.5 - t) * 2.4                       -- swing from one side to the other
  local hx = x + fx * 4
  local hy = feetY - 22 + fy * 4
  love.graphics.setColor(1, 1, 1)
  -- the broom image is 8x24 with the handle at the top; rotate around the handle end
  love.graphics.draw(sprites.broomImage, math.floor(hx), math.floor(hy), angle, 1, 1, 4, 0)
end

function player.draw()
  local frame = 1
  if player.action == "crouch" then
    frame = CROUCH
  elseif player.action == "reach" or player.action == "sweep" then
    frame = REACH
  elseif player.animTime > 0 then
    frame = WALK_CYCLE[math.floor(player.animTime / FRAME_TIME) % #WALK_CYCLE + 1]
  end
  local feetY = math.floor(player.y + player.footH / 2 + 0.5)
  local x = math.floor(player.x + 0.5)
  -- soft shadow under her feet
  love.graphics.setColor(palette.get("ink", 0.3))
  love.graphics.ellipse("fill", x, feetY - 2, 8, 3)
  -- When facing up, the broom is behind her, so draw it first
  if player.action == "sweep" and player.facing == "up" then drawBroom(x, feetY) end
  -- the sprite is 24x48; its feet are at the bottom, 2 pixels up from the edge
  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(sprites.theaImage, sprites.thea[player.facing][frame], x - 12, feetY - 46)
  if player.action == "sweep" and player.facing ~= "up" then drawBroom(x, feetY) end
  if player.action and player.actionIcon then
    -- the tool she's using, held out toward the tile she faces, with a little bob
    local fx, fy = player.facingVector()
    local bob = math.floor(math.sin(player.actionTime / ACTION_TIME[player.action] * math.pi) * 3)
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(sprites.toolsImage, sprites.tools[player.actionIcon],
      x - 8 + fx * 14, feetY - 22 + fy * 10 - bob)
  end
end

return player
