-- src/player.lua: Thea, drawn from assets/sprites/thea.png.
-- She is drawn about 24x48 pixels (one tile wide, two tall), but only her
-- feet (a small box at the bottom) bump into fences. That way her head can
-- overlap the fence row above her, like in most top-down games.

local map = require("src.map")
local palette = require("data.palette")
local sprites = require("src.sprites")
local heroes = require("data.heroes")
local wardrobe = require("src.wardrobe")
local heldTools = require("data.held_tools")
local painted = require("data.painted")

local player = {
  hero = "thea",        -- who's playing (data/heroes.lua); main.lua sets it from the save
  x = map.startX, y = map.startY,   -- position of her FEET, in game pixels
  width = 20,         -- drawn body width
  height = 44,        -- drawn body height
  footW = 16,         -- size of the box that bumps into things
  footH = 10,
  speed = 90,         -- pixels per second
  facing = "down",    -- which picture: down, left, right or up along the grid
  aim = nil,          -- the exact way she faces, one of eight (see player.facingVector)
  animTime = 0,       -- how long she has been walking, for the animation
  action = nil,       -- what she is busy doing right now, if anything
  actionTime = 0,
  energy = 100,       -- goes down as she works; sleep fills it again
}

-- Can her feet stand at (x, y) without touching a fence? She can't walk
-- into water, and can't climb a step of earth she piled more than one
-- level high (or jump down into a hole that deep).
-- Natural hills (data/places.lua "hills", the farm's and the town's) never
-- stop her: they're drawn as smooth slopes, so a wall there would be
-- invisible (Hans, 2026-12-16: "I'm getting stuck everywhere" in the woods).
-- Only the part of the height that digging and piling made counts as a step
-- (map.stepAt), and only where the middle of her feet crosses into the next
-- tile, so brushing a corner never snags her.
local function stepOK(c0, r0, c1, r1)
  return math.abs(map.stepAt(c1, r1) - map.stepAt(c0, r0)) <= 1
end

local function fits(x, y)
  local hw, hh = player.footW / 2, player.footH / 2
  -- in the rowboat (src/boat.lua): only open water will do
  local boat = package.loaded["src.boat"]
  if boat and boat.aboard then return boat.fits(x, y, hw, hh) end
  local c0, r0 = map.tileOf(player.x, player.y)
  local here = map.heightAt(c0, r0)
  if here >= 0 then        -- (if she's somehow standing in water already, let her walk out)
    for _, corner in ipairs({ { -hw, -hh }, { hw - 1, -hh }, { -hw, hh - 1 }, { hw - 1, hh - 1 } }) do
      if map.heightAt(map.tileOf(x + corner[1], y + corner[2])) < 0 then return false end
    end
    local c1, r1 = map.tileOf(x, y)
    if (c1 ~= c0 or r1 ~= r0) and not (stepOK(c0, r0, c1, r1)
        and stepOK(c0, r0, c1, r0) and stepOK(c0, r0, c0, r1)) then
      return false
    end
  end
  return not (map.isSolid(x - hw, y - hh) or map.isSolid(x + hw - 1, y - hh)
    or map.isSolid(x - hw, y + hh - 1) or map.isSolid(x + hw - 1, y + hh - 1))
end

-- If something has just been built around her feet (a mended fence span she
-- was standing in), step her out to the nearest spot she fits, leaning
-- toward (towardX, towardY) (the farm's middle), so she's never stuck.
-- (walking only checks the corners of her feet, which is quick; here points
-- all over her feet are checked, so a thin fence rail running between
-- the corners counts as well: that's how she got stuck inside a mended fence)
local function fitsFully(x, y)
  if not fits(x, y) then return false end
  local hw, hh = player.footW / 2, player.footH / 2
  for px = -hw, hw - 1, 3 do          -- (every 3 pixels: rails are 4 wide)
    for py = -hh, hh - 1, 3 do
      if map.isSolid(x + px, y + py) then return false end
    end
  end
  return true
end

function player.unstick(towardX, towardY)
  local fits = fitsFully
  if fits(player.x, player.y) then return end
  for r = 4, 72, 4 do
    local best, bestScore
    for a = 0, 15 do
      local angle = a * math.pi / 8
      local x, y = player.x + math.cos(angle) * r, player.y + math.sin(angle) * r
      if fits(x, y) then
        local score = (towardX - x) ^ 2 + (towardY - y) ^ 2
        if not best or score < bestScore then best, bestScore = { x, y }, score end
      end
    end
    if best then player.x, player.y = best[1], best[2]; return end
  end
end

-- Slide around things: walking straight into a tree trunk, a fence post or
-- the corner of a wall, if there's room a little to one side, ease her that
-- way so she slips past instead of stopping dead (like water round a stone).
-- Also lines her up with doorways, so little hands don't have to aim.
-- tryAt(offset) says whether she'd fit, moved that far sideways.
local SLIP = 12            -- how far to the side she looks for room, in pixels
local function slip(along, step, tryAt)
  -- a doorway first: ease into line with the middle of the tile beside her
  local centre = (math.floor(along / map.TILE) + 0.5) * map.TILE
  if math.abs(centre - along) >= 1 and math.abs(centre - along) <= SLIP and tryAt(centre - along) then
    if centre > along then return math.min(centre, along + step) end
    return math.max(centre, along - step)
  end
  -- otherwise the nearest side with room
  for o = 2, SLIP, 2 do
    for _, side in ipairs({ o, -o }) do
      if tryAt(side) then
        if side > 0 then return along + math.min(step, side) end
        return along - math.min(step, -side)
      end
    end
  end
  return along
end

-- Doors are set in walls that run along the grid, so walking straight up the
-- screen at one would slide her along the wall and past it. If the very next
-- tile on one side of her way is a door, she heads for the door.
local function towardDoor(dx, dy)
  if math.abs(dx) < 0.3 or math.abs(dy) < 0.3 then return dx, dy end
  local c, r = player.feetTile()
  local len = math.sqrt(dx * dx + dy * dy)
  local sx, sy = dx < 0 and -1 or 1, dy < 0 and -1 or 1
  if map.doorAt(c, r + sy) then return 0, sy * len end
  if map.doorAt(c + sx, r) then return sx * len, 0 end
  return dx, dy
end

function player.update(dt, dx, dy, run)
  local x0, y0 = player.x, player.y
  local step = player.speed * dt
  local cost
  player.running, player.tooTired = false, false
  if run and (dx ~= 0 or dy ~= 0) and not player.action and not map.isInside(player.feetTile()) then
    local rules, testing = require("data.farming"), require("data.testing")
    local price = (testing.on and testing.freeEnergy) and 0
      or require("src.stats").energyCost(rules.runEnergyPerSecond) * dt
    if player.energy >= price then
      step, cost = step * rules.runSpeed, price
    else
      player.tooTired = true
    end
  end
  dx, dy = towardDoor(dx, dy)
  -- Move sideways and up/down separately, so Thea slides along fences
  local nx = player.x + dx * step
  if fits(nx, player.y) and nx > 0 and nx < map.width then player.x = nx
  elseif dx ~= 0 and dy == 0 then
    local y = slip(player.y, step, function(o) return fits(nx, player.y + o) end)
    -- (only move if the new spot fits from where she is now)
    if y ~= player.y and fits(player.x, y) then player.y = y end
  end
  local ny = player.y + dy * step
  if fits(player.x, ny) and ny > 0 and ny < map.height then player.y = ny
  elseif dy ~= 0 and dx == 0 then
    local x = slip(player.x, step, function(o) return fits(player.x + o, ny) end)
    if x ~= player.x and fits(x, player.y) then player.x = x end
  end
  if cost and (player.x ~= x0 or player.y ~= y0) then
    player.running = true
    player.energy = player.energy - cost
  end
end

function player.distanceTo(x, y)
  return math.sqrt((player.x - x) ^ 2 + (player.y - y) ^ 2)
end

-- Which way is "facing" as a step in x and y?
local FACING_STEP = {
  down = { 0, 1 }, up = { 0, -1 }, left = { -1, 0 }, right = { 1, 0 },
}

-- She has four pictures but can face eight ways: straight up the screen is
-- across a tile's corner, between "up" and "left" on the grid. player.aim
-- remembers that while she walks. Anything that sets player.facing itself (a
-- door, a cutscene) wins: the aim only counts for the facing it was made with.
local function facingStep()
  local aim = player.aim
  if aim and aim.facing == player.facing then return aim.x, aim.y end
  local v = FACING_STEP[player.facing]
  return v[1], v[2]
end

-- The way she faces, as a direction one long
function player.facingVector()
  local x, y = facingStep()
  if x ~= 0 and y ~= 0 then return x * math.sqrt(0.5), y * math.sqrt(0.5) end
  return x, y
end

-- The tile under her feet, as column and row (counting from 1)
function player.feetTile()
  return math.floor(player.x / map.TILE) + 1, math.floor(player.y / map.TILE) + 1
end

-- The tile she is facing: the one just in front of her feet.
-- This is where the A button acts, and where the cursor is drawn.
function player.facingTile()
  local fx, fy = facingStep()
  if fx ~= 0 and fy ~= 0 then
    -- Facing across a corner, but pressed up against something (a door, a
    -- tree, the well, a pond's edge)? Then that's what she means.
    local function touching(x, y)
      local c, r = map.thingAt(x, y)
      if c then return c, r end
      c, r = map.tileOf(x, y)
      if map.heightAt(c, r) < 0 then return c, r end
    end
    local c, r = touching(player.x, player.y + fy * (player.footH / 2 + 5))
    if not c then c, r = touching(player.x + fx * (player.footW / 2 + 5), player.y) end
    if c then return c, r end
    -- otherwise always the next tile that way, wherever she stands on her own
    c, r = player.feetTile()
    return c + fx, r + fy
  end
  local px = player.x + fx * 16
  local py = player.y + fy * 14
  -- something solid there (a tree trunk, the bed)? Then that's what she faces,
  -- even when it sits off-centre or spills into the next tile
  local col, row = map.thingAt(px, py)
  if col then return col, row end
  return math.floor(px / map.TILE) + 1, math.floor(py / map.TILE) + 1
end

-- Turn to look at a point (used to face the raccoon before shooing it)
function player.faceToward(x, y)
  player.aim = nil
  local dx, dy = x - player.x, y - player.y
  if math.abs(dx) > math.abs(dy) then
    player.facing = dx < 0 and "left" or "right"
  else
    player.facing = dy < 0 and "up" or "down"
  end
end

-- Actions: short animations she plays while doing something. While one
-- plays she can't walk, so it reads clearly. Each has a length in seconds.
local ACTION_TIME = {
  mow = 0.45, loosen = 0.7, rake = 0.6, plant = 0.4, water = 0.7, mulch = 0.5,
  dig = 0.7, pile = 0.55, chop = 0.6, fork = 0.6,
  fill = 0.45, pick = 0.35, shoo = 0.35, sweep = 0.4,
}

-- icon (optional) = the tool picture from tools.png she uses
-- held (optional) = how she holds it (data/held_tools.lua), if not as the job usually does
function player.startAction(kind, icon, held)
  player.action = kind
  player.held = held or kind
  player.actionTime = 0
  player.actionIcon = icon
end

function player.isBusy()
  return player.action ~= nil
end

-- How far through the current action she is, from 0 to 1
function player.actionProgress()
  if not player.action then return 0 end
  return math.min(1, player.actionTime / ACTION_TIME[player.action])
end

-- Walking animation: stand, step A, stand, step B, and repeat.
local WALK_CYCLE = { 1, 2, 1, 3 }
local FRAME_TIME = 0.14   -- seconds per frame
local STAND, CROUCH, REACH = 1, 4, 5  -- columns in thea.png

-- How each tool moves while she uses it. Given t (0 to 1), each returns:
--   frame (her pose), along (how far in front the tool is), up (how high),
--   rot (how much the tool is tipped, in radians).
local function ease(x) return x * x * (3 - 2 * x) end
local TOOL_MOVES = {
  -- a wide sweep of the scythe, low across the grass
  mow = function(t) return t < 0.5 and REACH or CROUCH, 11, 2, -1.3 + ease(t) * 2.4 end,
  -- lift the broadfork, step it into the ground, then lean back on the handles
  loosen = function(t)
    if t < 0.3 then return REACH, 10, 8 * (t / 0.3), 0 end
    if t < 0.6 then return CROUCH, 10, 8 - 12 * ((t - 0.3) / 0.3), 0 end
    return REACH, 10, -4, -0.5 * ease((t - 0.6) / 0.4)
  end,
  -- pull the rake back and forth twice
  rake = function(t)
    local pull = math.sin(t * math.pi * 4)
    return pull > 0 and REACH or STAND, 9 + 5 * pull, 0, 0.2
  end,
  -- crouch and drop the seeds in
  plant = function(t) return CROUCH, 8, -2 - 4 * math.sin(t * math.pi), 0.3 end,
  -- scatter straw over the ground
  mulch = function(t) return t < 0.5 and REACH or CROUCH, 9, 4 - 8 * t, 0.6 * math.sin(t * math.pi * 3) end,
  -- tip the can forward and pour
  water = function(t) return REACH, 12, 3, 0.8 * math.min(1, t * 4) end,
  -- push the shovel in, then lever the earth up and out
  dig = function(t)
    if t < 0.4 then return REACH, 10, 6 - 14 * (t / 0.4), 0.2 end
    return CROUCH, 10, -8 + 12 * ease((t - 0.4) / 0.6), 0.2 - 0.9 * ease((t - 0.4) / 0.6)
  end,
  -- tip the earth out and pat it down
  pile = function(t) return t < 0.5 and REACH or CROUCH, 9, 4 - 8 * t, -0.8 * math.sin(t * math.pi) end,
  -- dip the can into the well
  fill = function(t) return REACH, 10, -6 * math.sin(t * math.pi), 0.4 end,
  -- the axe: wind up over the shoulder, swing down hard into the trunk
  -- (the hit lands at t = 0.55), then pull it back out
  chop = function(t)
    if t < 0.4 then return REACH, 2, 14 * ease(t / 0.4), -1.6 * ease(t / 0.4) end
    if t < 0.55 then local k = (t - 0.4) / 0.15; return CROUCH, 2 + 10 * k, 14 - 16 * k, -1.6 + 3.0 * k end
    return CROUCH, 12, -2 + 4 * ease((t - 0.55) / 0.45), 1.4 - 0.6 * ease((t - 0.55) / 0.45)
  end,
}

-- Turn to face the way she walks, to the nearest of eight ways.
-- Three small things keep it steady:
--  * a stick has to move well past halfway before she turns, so it doesn't flick;
--  * once she's walking, a new way has to last a moment. Letting go of Up and
--    Right never happens at quite the same time, and without this she'd
--    turn away from the tile just as she stopped;
--  * straight up or down the screen, two pictures fit: she keeps the one she has.
local TURN_AFTER = 0.07     -- seconds
local KEEP = math.cos(math.rad(30))
local turning = 0
local function faceAlong(dt, dx, dy)
  local len = math.sqrt(dx * dx + dy * dy)
  local fx, fy = player.facingVector()
  if (dx * fx + dy * fy) / len > KEEP then turning = 0; return end
  turning = turning + dt
  if player.animTime > 0.1 and turning < TURN_AFTER then return end
  turning = 0
  local eighth = math.floor(math.atan2(dy, dx) / (math.pi / 4) + 0.5) * math.pi / 4
  local x = math.floor(math.cos(eighth) + 0.5)
  local y = math.floor(math.sin(eighth) + 0.5)
  local facing = player.facing
  if y == 0 then facing = x < 0 and "left" or "right"
  elseif x == 0 then facing = y < 0 and "up" or "down"
  elseif x < 0 and y < 0 then                      -- up the screen: her back
    if facing ~= "left" then facing = "up" end
  elseif x > 0 and y > 0 then                      -- down the screen: her front
    if facing ~= "right" then facing = "down" end
  else facing = x > 0 and "right" or "down" end    -- sideways: her front, turned that way
  player.facing = facing
  player.aim = { x = x, y = y, facing = facing }
end

function player.animate(dt, dx, dy)
  if player.action then
    player.actionTime = player.actionTime + dt
    if player.actionTime >= ACTION_TIME[player.action] then player.action = nil end
    return
  end
  if dx ~= 0 or dy ~= 0 then
    faceAlong(dt, dx, dy)
    player.animTime = player.animTime + dt * (player.running and 2 or 1)
  else
    player.animTime, turning = 0, 0   -- standing still
  end
end

-- The broom swings in an arc in front of her during a sweep
local function drawBroom(x, feetY)
  local t = player.actionTime / ACTION_TIME.sweep           -- 0 to 1
  local wx, wy = player.facingVector()
  local fx, fy = (wx - wy) * 0.9, (wx + wy) * 0.45          -- on screen (isometric)
  local base = math.atan2(fy, fx) - math.pi / 2              -- broom head points this way
  local angle = base + (0.5 - t) * 2.4                       -- swing from one side to the other
  local hx = x + fx * 4
  local hy = feetY - 22 + fy * 4
  love.graphics.setColor(1, 1, 1)
  -- the broom image is 8x24 with the handle at the top; rotate around the handle end
  love.graphics.draw(sprites.broomImage, hx, hy, angle, 1, 1, 4, 0)
end

-- Which way "facing" points on screen. In the isometric view the grid is
-- turned, so "up" along the grid looks up and to the right.
local function screenFacing()
  local fx, fy = player.facingVector()
  local sx, sy = (fx - fy) * 0.9, (fx + fy) * 0.45
  return sx, sy
end

-- Draw the tool she's using, moving as TOOL_MOVES says
local function drawTool(x, feetY, move, t)
  local _, along, up, rot = move(t)
  local fx, fy = screenFacing()
  local flip = player.facing == "left" and -1 or 1
  local px = x + fx * along
  local py = feetY - 18 - up + fy * along * 0.6
  love.graphics.setColor(1, 1, 1)
  sprites.drawToolIcon(player.actionIcon, px, py, rot * flip, flip, 1, 8, 8)
end

-- Gemini's painted Thea (data/painted.lua "base.thea_walk").
-- Facing on the grid -> which diagonal she looks along on screen.
-- Gemini's batch 1 left-facing rows actually face right (its own note), so
-- the left-hand directions use the right-facing rows, mirrored.
local PAINTED_FACING = { down = "bottomright", left = "topright", right = "bottomright", up = "topright" }
local MIRRORED = { down = true, left = true }

-- Draws her painted picture and returns true, or false if it isn't loaded.
-- Two pictures a step, about two a second (chunky on purpose); she still
-- glides smoothly across the ground. Watering has its own two pictures; other
-- tool work shows her standing for now, with the tool moving in front.
-- Which chibi work picture each job uses (data/painted.lua "base.thea_tools")
local WORK_POSE = { mow = "sickle", loosen = "hoe", rake = "hoe", dig = "hoe", pile = "hoe",
  chop = "hoe", plant = "hoe", mulch = "hoe", sweep = "net" }
-- The Canva chibi Thea (2026-12-08) has a picture for each tool, seen from the
-- front only (data/painted.lua "base.thea_work"); used when that sheet is in.
local WORK_POSE_NEW = { mow = "scythe", loosen = "broadfork", rake = "rake", dig = "shovel",
  pile = "shovel", chop = "axe", plant = "plant", mulch = "plant", sweep = "net" }

-- Front or back picture, and is it mirrored? (The pictures face right.)
local function sideOf()
  return (player.facing == "down" or player.facing == "right") and "front" or "back",
    player.facing == "down" or player.facing == "left"
end

-- The sheet she walks in: her outfit's own, or her usual one
local function walkSheet()
  return wardrobe.sheet(player.hero) or (heroes[player.hero] or heroes.thea).walk
end

-- Leo's jobs still have the tool painted in (seen from the front, in his usual clothes),
-- until he has pictures with empty hands like Thea's. Returns the sheet and the pose.
local function paintedWork()
  local held = heldTools[player.held]
  if wardrobe.sheet(player.hero) or sideOf() == "back" or (held and held.roll) then return nil end
  local work = (heroes[player.hero] or heroes.thea).work
  if sprites.hasPainted(work) then
    if sprites.painted[work].def.hands then return nil end      -- empty hands: drawHeld fills them
    local pose = WORK_POSE_NEW[player.action]
    return pose and work, pose
  end
  local pose = WORK_POSE[player.action]
  return pose and sprites.hasPainted("base.thea_tools") and "base.thea_tools", pose
end

-- How high she is lifted in her step: 0 as a foot lands, up to 1.5 world
-- units mid-stride, in time with the walk pictures (their fps)
local function stepLift(sheet, poseName)
  local pose = sprites.painted[sheet] and sprites.painted[sheet].def.poses[poseName]
  local fps = pose and pose.fps or 3
  return 1.5 * math.abs(math.sin(player.animTime * fps * math.pi))
end

-- The first of these poses that a sheet has
local function firstPose(sheet, side, names)
  local def = sprites.painted[sheet] and sprites.painted[sheet].def
  for _, name in ipairs(def and names or {}) do
    if def.poses[name .. "_" .. side] then return name .. "_" .. side end
  end
end

-- Which picture of her shows now: the sheet, the pose's name, its time, and how high
-- her step lifts her. Jobs use her job pictures (data/heroes.lua "work"), or the
-- outfit's own; a sheet without the pose a tool asks for uses its "work" picture.
local function body()
  local side, sheet = sideOf(), walkSheet()
  if player.action then
    local held = heldTools[player.held]
    local want = held and held.pose or "stand"
    local names = want == "stand" and { "stand" } or { want, "work" }
    if held and held.swing and ease(math.min(1, player.actionProgress() / (held.hit or 1))) < 0.5 then
      table.insert(names, 1, "windup")
    end
    local jobs = (heroes[player.hero] or heroes.thea).work
    if not wardrobe.sheet(player.hero) and sprites.hasPainted(jobs) and sprites.painted[jobs].def.hands then
      local name = firstPose(jobs, side, names)
      if name then return jobs, name, 0, 0 end
    end
    return sheet, firstPose(sheet, side, names) or "stand_" .. side, 0, 0
  elseif player.animTime > 0 then
    -- a soft rise and fall with each step (one step per picture), so the
    -- step pictures read as walking rather than flicking
    local run = "run_" .. side
    if player.running and sprites.painted[sheet].def.poses[run] then
      return sheet, run, player.animTime / 2, 0
    end
    return sheet, "walk_" .. side, player.animTime, stepLift(sheet, "walk_" .. side)
  end
  return sheet, "stand_" .. side, 0, 0
end

-- Drops falling from the watering can's spout, at (x, y) on screen
local function drawDrops(x, y, ahead, s)
  love.graphics.setColor(palette.get("lake_light"))
  for i = 0, 5 do
    local fall = (player.actionTime * 2.5 + i / 6) % 1
    love.graphics.circle("fill", x + ahead * (6 + i % 3 * 5) * fall * s, y + 34 * fall * fall * s, 1.6 * s)
  end
end

-- Is her hand in front of her body in the picture showing now?
local function handInFront()
  local sheet, name, time = body()
  local def = sprites.painted[sheet] and sprites.painted[sheet].def
  if not (def and def.hands) then return false end
  local pose = def.poses[name]
  return def.hands[pose.row][sprites.poseFrame(pose, time)].front == true
end

local handQuad
-- The tool in her hand, working or walking about. It's a separate picture
-- (data/held_tools.lua), drawn BEFORE her (unless handInFront), so her hand closes over the handle
-- and the tool is beside her, never across her front (Hans, 2026-12-22).
local function drawHeld(x, feetY)
  local sheet, name, time, lift = body()
  local held = heldTools[player.action and player.held or player.carry]
  local tool = held and held.icon and sprites.painted[held.sheet]
  local def = sprites.painted[sheet] and sprites.painted[sheet].def
  if not (tool and def and def.hands) or (player.action and held.bag) then return end
  local pose = def.poses[name]
  local hand = def.hands[pose.row][sprites.poseFrame(pose, time)]
  local side, flip = sideOf()

  local degrees, grip, out, t = held.carry, held.carryGrip or held.grip, 0, 0
  local stage = held.icon
  if player.action then
    t, grip = player.actionProgress(), held.grip
    if held.from then degrees = held.from + (held.to - held.from) * ease(math.min(1, t / (held.hit or 1))) end
    out = (held.push or 0) * math.sin(t * math.pi * 4)
    -- facing away, "ahead" is up the screen, so a long tool points a little higher
    if side == "back" and not (held.level or held.back) then degrees = degrees - 35 end
  end
  -- hands in front of her: raise the tool ahead of her, not across her face
  if player.action and hand.front and not name:find("windup") then degrees = math.max(degrees, -50) end
  local big = held.size
  if held.back and side == "back" then degrees, big = held.back[1], held.back[2] end
  local s = painted.scale * ((heroes[player.hero] or heroes.thea).size or 1)
  local mirror = flip and -1 or 1
  local gx, gy = held.head[1] - held.grip[1], held.head[2] - held.grip[2]
  if player.action and held.ground then
    -- it stands in the ground, sinking in a first push, and she holds on
    local spot = held.ground[side]
    degrees, stage = 90, held.stages[t < 0.2 and 1 or 2]
    local sunk = t < 0.2 and 5 or 1                -- how far the crossbar still is above the soil
    grip = { spot[1], held.head[2] - (spot[2] - sunk - (hand[2] - def.anchor[2])) / big }
  end
  local turn = math.rad(degrees)
  local hx = x + mirror * (hand[1] - def.anchor[1] + math.cos(turn) * out) * s
  local hy = feetY + (hand[2] - def.anchor[2] + math.sin(turn) * out) * s
    - lift * ((heroes[player.hero] or heroes.thea).size or 1)
  local over = held.flip and -1 or 1
  local rot = turn - math.atan2(gy, gx * over)
  local picture = tool.def.poses[held.sides and stage .. "_" .. side or stage]
  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(tool.image, tool.quads[picture.row][picture.frames[1]], hx, hy, rot * mirror,
    s * big * mirror * over, s * big, grip[1], grip[2])
  if player.action == "water" and t > 0.25 then
    local reach = math.sqrt(gx * gx + gy * gy) * held.size * s      -- from her hand to the spout
    drawDrops(hx + mirror * math.cos(turn) * reach, hy + math.sin(turn) * reach, mirror, s)
  end
  if def.poses[name .. "_over"] and player.action then    -- her fists and boot, painted for this
    sprites.drawPainted(sheet, name .. "_over", 0, x, feetY, flip, (heroes[player.hero] or heroes.thea).size)
  elseif hand.front then            -- her hands once more, over the handle
    local image = sprites.painted[sheet].image
    local fx, fy = sprites.painted[sheet].quads[pose.row][sprites.poseFrame(pose, time)]:getViewport()
    handQuad = handQuad or love.graphics.newQuad(0, 0, 1, 1, 1, 1)
    handQuad:setViewport(fx + hand[1] - 7, fy + hand[2] - 4, 13, 8,
      image:getDimensions())
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(image, handQuad, hx - mirror * math.cos(turn) * out * s, hy - math.sin(turn) * out * s, 0,
      s * mirror, s, 7, 4)
  end
end

local function drawPaintedThea(x, feetY)
  local hero = heroes[player.hero] or heroes.thea
  local size = hero.size or 1        -- how big she's drawn (data/heroes.lua)
  local side, flip = sideOf()
  local sheet, work = paintedWork()
  if sheet then
    return sprites.drawPainted(sheet, work, player.actionProgress(), x, feetY, flip, size)
  end
  local walk, name, time, lift = body()
  if sprites.hasPainted(walk) then
    -- (Leo was painted looking left from behind)
    if side == "back" and sprites.painted[walk].def.backLooksLeft then flip = not flip end
    return sprites.drawPainted(walk, name, time, x, feetY - lift * size, flip, size)
  end
  -- batch 1 has one stride picture per direction: she holds it while walking
  -- and bobs a pixel three times a second, so there's no standing picture
  -- between steps (Hans) until the chibi left / right steps arrive
  local dir = PAINTED_FACING[player.facing]
  local walking = not player.action and player.animTime > 0
  local bob = walking and math.floor(player.animTime * 3) % 2 or 0
  local run = walking and player.running and painted.sheets["base.thea_walk"].poses["run_" .. dir]
  local pose = run and "run_" or walking and "walk_" or "stand_"
  return sprites.drawPainted("base.thea_walk", pose .. dir,
    run and player.animTime / 2 or player.animTime, x, feetY - bob, MIRRORED[player.facing], size)
end

function player.draw()
  local frame = STAND
  local t = player.actionProgress()
  local move = player.action and TOOL_MOVES[player.action]
  if move then
    frame = move(t)
  elseif player.action == "pick" then
    frame = CROUCH
  elseif player.action then           -- shoo, sweep
    frame = REACH
  elseif player.animTime > 0 then
    frame = WALK_CYCLE[math.floor(player.animTime / FRAME_TIME) % #WALK_CYCLE + 1]
  end
  -- (not rounded here: world_draw places her with iso.standSmooth, on the
  -- nearest canvas pixel; rounding twice made her judder as she walked)
  -- Her feet are drawn at (player.x, player.y), the middle of the box that
  -- bumps into things. (They used to be drawn at the bottom edge of that box,
  -- which on screen put her about half a tile in front of where the game
  -- thought she was: she looked clear of the porch railing but bumped into
  -- it. Hans, 2026-12-14.)
  local feetY = player.y
  local x = player.x
  -- a push tool: she walks forward with it, and back again
  local held = player.action and heldTools[player.held]
  if held and held.roll then
    local sx, sy = screenFacing()
    local along = held.roll * math.sin(t * math.pi)
    x, feetY = x + sx * along, feetY + sy * along
  end
  local toolBehind = player.facing == "up"   -- facing away, her body hides the tool
  -- in the rowboat: the hull under her, and she sits a little lower in it
  local boat = package.loaded["src.boat"]
  local rowing = boat and boat.aboard
  if rowing then
    boat.draw(x, feetY, boat.facing, "back")
    local sx, sy = boat.seat(boat.facing)          -- she sits near the stern
    x, feetY = x + sx, feetY + sy + 4
  else
    -- soft shadow under her feet
    love.graphics.setColor(palette.get("ink", 0.3))
    love.graphics.ellipse("fill", x, feetY - 2, 8, 3)
  end
  -- the tool is in the painted picture, or drawHeld draws it before her
  local inPicture = sprites.hasPainted(walkSheet())
  local separate = not paintedWork()
  -- pulling back on a tool set in the ground: she and the tool tip back together
  local tipped = held and held.lean and separate
  if tipped then
    local side, flip = sideOf()
    local size = painted.scale * ((heroes[player.hero] or heroes.thea).size or 1)
    local spot, mirror = held.ground[side], flip and -1 or 1
    local px, py = x + mirror * spot[1] * size, feetY + spot[2] * size
    love.graphics.push()
    love.graphics.translate(px, py)
    love.graphics.rotate(-mirror * math.rad(held.lean) * math.sin(math.pi * math.max(0, (t - 0.3) / 0.7)))
    love.graphics.translate(-px, -py)
  end
  local over = separate and handInFront()
  if separate and not over then drawHeld(x, feetY) end
  if toolBehind and player.action == "sweep" and not inPicture then drawBroom(x, feetY) end
  if toolBehind and move and player.actionIcon and not inPicture then drawTool(x, feetY, move, t) end
  love.graphics.setColor(1, 1, 1)
  sprites.exact = true
  local painted = drawPaintedThea(x, feetY)
  sprites.exact = false
  if not painted then
    -- the old sprite is 24x48; its feet are at the bottom, 2 pixels up from the edge
    love.graphics.draw(sprites.theaImage, sprites.thea[player.facing][frame], x - 12, feetY - 46)
  end
  if over then drawHeld(x, feetY) end
  if tipped then love.graphics.pop() end
  if not toolBehind and player.action == "sweep" and not inPicture then drawBroom(x, feetY) end
  if not toolBehind and move and player.actionIcon and not inPicture then drawTool(x, feetY, move, t) end
  if rowing then boat.draw(player.x, player.y, boat.facing, "front", boat.stroke) end
end

-- A faint copy of Thea drawn over everything, when a tree crown or a roof
-- in front of her hides her (Hans, 2026-12-16: in the woods she vanished
-- under the leaves, so he couldn't tell where she was or why she'd stopped).
-- Only her picture, no shadow or tools: one extra sprite, cheap on the R36.
function player.drawGhost(alpha)
  love.graphics.setColor(1, 1, 1, alpha)
  sprites.exact = true
  local painted = drawPaintedThea(player.x, player.y)
  sprites.exact = false
  if not painted then
    love.graphics.draw(sprites.theaImage, sprites.thea[player.facing][STAND], player.x - 12, player.y - 46)
  end
  love.graphics.setColor(1, 1, 1)
end

return player
