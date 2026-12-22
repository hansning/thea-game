-- tests/walking.lua: Thea's walking rules, without the game.
-- Hans, 2026-12-16: "getting stuck everywhere" in the woods. Natural hills
-- never block her, piled earth steps do, and she slips round a tree trunk
-- instead of stopping dead.
-- Run from the repo folder with:  luajit tests/walking.lua

love = {
  graphics = {},
  keyboard = { isDown = function() return false end },
  joystick = { getJoysticks = function() return {} end },
  timer = { getDelta = function() return 0 end },
}
package.path = "./?.lua;" .. package.path

local map = require("src.map")
local farm = require("src.farm")

local function check(ok, msg)
  print((ok and "PASS " or "FAIL ") .. msg)
  if not ok then os.exit(1) end
end

local player = require("src.player")
local r = map.regions.north_woods
-- the steepest natural slope in the North Woods: she walks straight up it
local best, bc, br, bdc = 0
for row = r.first + 2, r.last - 2 do
  for col = 3, r.cols - 3 do
    local h, h2 = map.heightAt(col, row), map.heightAt(col + 1, row)
    if h >= 0 and h2 >= 0 and h2 - h > best and not map.isSolid((col - 0.5) * map.TILE, (row - 0.5) * map.TILE)
       and not map.isSolid((col + 0.5) * map.TILE, (row - 0.5) * map.TILE)
       and #map.shapeOf(col, row - 1) == 0 and #map.shapeOf(col + 1, row - 1) == 0
       and #map.shapeOf(col, row + 1) == 0 and #map.shapeOf(col + 1, row + 1) == 0 then
      best, bc, br = h2 - h, col, row
    end
  end
end
check(best > 1, "the North Woods has a slope steeper than one level a tile (" .. best .. ")")
player.x, player.y = (bc - 0.5) * map.TILE, (br - 0.5) * map.TILE
for _ = 1, 30 do player.update(1 / 60, 1, 0) end
check(player.x > bc * map.TILE, "she walks up a steep natural slope (no invisible wall)")
-- piled earth: two levels up from level ground is too high a step
farm.setup()
local plot = farm.plotAt(20, 5)
farm.apply({ type = "pile", plot = plot.id }); farm.apply({ type = "pile", plot = plot.id })
check(plot.height == 2, "earth piled two high")
player.x, player.y = 18.5 * map.TILE, 4.5 * map.TILE
for _ = 1, 40 do player.update(1 / 60, 1, 0) end
check(player.x < 19 * map.TILE, "she can't step straight up onto a mound two levels high")
-- a tree trunk straight ahead, a little off her line: she slips past it
farm.setup()
local tree = map.trees[1]
local tx, ty = (tree.col - 0.5) * map.TILE, (tree.row - 0.5) * map.TILE
player.x, player.y = tx - 2 * map.TILE, ty + 5
local clear = true
for c = tree.col - 2, tree.col + 2 do
  if c ~= tree.col and (#map.shapeOf(c, tree.row) > 0 or #map.shapeOf(c, tree.row + 1) > 0) then clear = false end
end
if clear then
  for _ = 1, 90 do player.update(1 / 60, 1, 0) end
  check(player.x > tx + 12, "she slips round a tree trunk instead of stopping dead")
end

-- Hans, 2026-12-22: "down is down, and up is up" on screen
local iso = require("src.iso")
local function near(a, b) return math.abs(a - b) < 0.01 end
for name, way in pairs({ up = { 0, -1 }, down = { 0, 1 }, left = { -1, 0 }, right = { 1, 0 } }) do
  local wx, wy = iso.walkDirection(way[1], way[2])
  local sx, sy = iso.point(wx, wy)
  local ok
  if way[1] == 0 then ok = near(sx, 0) and sy * way[2] > 0 else ok = near(sy, 0) and sx * way[1] > 0 end
  check(ok, name .. " on the D-pad goes straight " .. name .. " on screen")
end
local h = math.sqrt(0.5)
local wx, wy = iso.walkDirection(h, -h)
check(near(wx, 0) and near(wy, -1), "up and right together walk along a row of tiles")
wx, wy = iso.walkDirection(0.75, -0.66)
check(wx == 0, "a stick pushed nearly along a row goes exactly along it")

-- facing: on open ground she faces the tile straight above her on screen
local col, row
for r0 = 3, map.farmRows - 3 do
  for c0 = 3, 40 do
    local open = true
    for r1 = r0 - 2, r0 + 2 do
      for c1 = c0 - 2, c0 + 2 do
        if #map.shapeOf(c1, r1) > 0 or map.heightAt(c1, r1) < 0 then open = false end
      end
    end
    if open and not col then col, row = c0, r0 end
  end
end
local function press(sx, sy, frames)
  for _ = 1, frames do player.animate(1 / 60, iso.walkDirection(sx, sy)) end
end
local function faces(dc, dr)
  local c, r1 = player.facingTile()
  return c == col + dc and r1 == row + dr
end
player.x, player.y = (col - 0.5) * map.TILE, (row - 0.5) * map.TILE
player.action = nil
press(0, 0, 1); press(0, -1, 1)
check(faces(-1, -1), "a tap of Up faces the tile straight above on screen")
press(0, 0, 1); press(0, 1, 1)
check(faces(1, 1), "a tap of Down faces the tile straight below")
press(0, 0, 1); press(1, 0, 1)
check(faces(1, -1), "a tap of Right faces the tile straight to the right")
press(0, 0, 1); press(-1, 0, 1)
check(faces(-1, 1), "a tap of Left faces the tile straight to the left")
press(h, -h, 30); press(1, 0, 2); press(0, 0, 1)
check(faces(0, -1), "letting go of Up a moment before Right doesn't turn her away")
press(h, -h, 30); press(1, 0, 10)
check(faces(1, -1), "holding on to Right does turn her")
player.faceToward(player.x, player.y - 50)
check(faces(0, -1), "turning to a tapped tile faces exactly that tile")
local steady = true
for ox = 1, 23, 2 do
  for oy = 1, 23, 2 do
    player.x, player.y = (col - 1) * map.TILE + ox, (row - 1) * map.TILE + oy
    press(0, 0, 1); press(0, -1, 1)
    steady = steady and faces(-1, -1)
  end
end
check(steady, "Up faces the same tile wherever she stands on her own")
-- walking straight up at the farmhouse door goes in, not along the wall
local door
for _, d in ipairs(map.doors) do if d.region == "house" and not d.stairs then door = d end end
player.x, player.y = door.outX, door.outY
local entered = false
for _ = 1, 60 do
  player.update(1 / 60, iso.walkDirection(0, -1))
  if map.doorAt(player.feetTile()) then entered = true; break end
end
check(entered, "walking straight up at a door goes through it")
-- the farmhouse stairs, against the wall: from beside their foot she can walk
-- round and up them, and from the top back down; never on from the side
do
  local up
  for _, d in ipairs(map.doors) do if d.region == "house_up" then up = d end end
  local T = map.TILE
  local function walk(dx, dy, frames)
    for _ = 1, frames do
      player.update(1 / 60, dx, dy)
      local d, goingIn = map.doorAt(player.feetTile())
      if d == up then return goingIn and "up" or "down" end
    end
  end
  player.x, player.y = (up.col + 0.5) * T, (up.row + 1.5) * T      -- the tile to the right of the foot
  walk(-1, 0, 60)
  check(walk(0, -1, 180) == "up", "she can walk up the stairs along the wall")
  player.x, player.y = up.inX, up.inY
  check(not map.isSolid(up.inX, up.inY) and walk(0, 1, 120) == "down", "and down the stairwell again")
  player.x, player.y = up.outX, up.outY
  check(walk(0, 1, 120) == nil and map.stairRise(player.x, player.y) == nil, "all the way to the floor")
  player.x, player.y = (up.col + 0.5) * T, (up.row + 0.5) * T
  check(walk(-1, 0, 90) == nil and map.stairRise(player.x, player.y) == nil, "the rail keeps her off the side of the stairs")
  player.x, player.y = (up.exit.col + 0.5) * T, (up.exit.row - 0.5) * T
  check(walk(-1, 0, 90) == nil, "and out of the stairwell from the side")
end
-- pressed up against a tree, Up means the tree
farm.setup()
local tc, tr
for _, t in ipairs(map.trees) do
  local clear = map.regionOfRow(t.row) == "farm"
  for r1 = t.row - 1, t.row + 2 do
    for c1 = t.col - 1, t.col + 2 do
      if (c1 ~= t.col or r1 ~= t.row) and (#map.shapeOf(c1, r1) > 0 or map.heightAt(c1, r1) < 0) then clear = false end
    end
  end
  if clear then tc, tr = t.col, t.row; break end
end
check(tc ~= nil, "there's a tree standing in the open")
player.x, player.y = (tc + 0.4) * map.TILE, (tr + 0.4) * map.TILE   -- straight below it on screen
press(0, 0, 1)
local faced = false
for _ = 1, 60 do
  local dx, dy = iso.walkDirection(0, -1)
  player.update(1 / 60, dx, dy); player.animate(1 / 60, dx, dy)
  local c, r1 = player.facingTile()
  if c == tc and r1 == tr then faced = true end
end
check(faced, "walking up into a tree faces the tree")
check(player.y < (tr - 1) * map.TILE, "and she slides on past it")

print("All walking checks passed.")
