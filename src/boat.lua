-- The canoe (Hans, 2026-12-22): kept bow-in in the boathouse's slip in
-- Bramblewick. Thea sits near the back (the stern) facing the bow, and
-- backs it out of the slip (Hans: "sit in a canoe near the back and row
-- backwards out"). Face it and press A to get in, paddle about on open water (~),
-- face a beach, the dock or the boathouse walkway and press A to step out.
-- The boat stays where she leaves it until the game is closed; a new game or
-- a loaded one finds it back home in the slip (where it is isn't saved).
-- For now the boat stays in the bay: rowing home to the farm can come later.
local map = require("src.map")
local palette = require("data.palette")

-- On screen a step along a grid row (+x) goes right and down, and a step
-- along a column (+y) goes left and down: the canoe lies along one of those.
local GX, GY = { 2 / math.sqrt(5), 1 / math.sqrt(5) }, { -2 / math.sqrt(5), 1 / math.sqrt(5) }

local boat = {
  aboard = false,      -- is Thea sitting in it?
  x = nil, y = nil,    -- where it floats, in world pixels (its middle)
  facing = "up",       -- which way its bow points (a grid direction); Thea faces it too
  stroke = 0,          -- how far through a pull of the oars (for drawing)
}

-- Home: the middle of the boathouse slip (data/interiors.lua "slip")
function boat.home()
  for name, r in pairs(map.regions) do
    if r.look and r.look.slip then
      local col = r.look.slip + 1
      local row = math.floor((r.first + r.last) / 2) + 1
      -- bow in, towards the back wall, so she backs out onto the bay
      boat.x, boat.y, boat.facing = (col - 0.5) * map.TILE, (row - 0.5) * map.TILE, "up"
      return
    end
  end
end
boat.home()

-- Is this tile open water a boat can float on?
function boat.water(col, row)
  return map.letter(col, row) == "~"
end

-- Can the boat (Thea's feet box, with her in it) sit at (x, y)? Every
-- corner of the box has to be over open water.
function boat.fits(x, y, hw, hh)
  for _, c in ipairs({ { -hw, -hh }, { hw - 1, -hh }, { -hw, hh - 1 }, { hw - 1, hh - 1 } }) do
    if not boat.water(map.tileOf(x + c[1], y + c[2])) then return false end
  end
  return true
end

-- Is the boat within reach of Thea standing at (x, y)?
function boat.near(x, y)
  return boat.x and not boat.aboard and (boat.x - x) ^ 2 + (boat.y - y) ^ 2 < (1.4 * map.TILE) ^ 2
end

function boat.board(player)
  boat.aboard = true
  player.x, player.y, player.facing, player.aim = boat.x, boat.y, boat.facing, nil
end

-- Where Thea sits on screen, from the canoe's middle: back towards the stern
function boat.seat(facing)
  local along = (facing == "left" or facing == "right") and GX or GY
  local sign = (facing == "right" or facing == "down") and -1 or 1
  return along[1] * 7 * sign, along[2] * 7 * sign * 0.8      -- (7: the canoe is drawn at 0.75)
end

-- Step out onto the tile (col, row); the boat stays floating where it is
function boat.leave(player, col, row)
  boat.aboard = false
  boat.x, boat.y = player.x, player.y
  player.x, player.y = (col - 0.5) * map.TILE, (row - 0.5) * map.TILE
end

local BACK = { up = "down", down = "up", left = "right", right = "left" }

-- While she's in it, the boat goes where she goes
function boat.follow(player, dt, moving)
  if not boat.aboard then return end
  if not boat.water(map.tileOf(player.x, player.y)) then
    -- she was moved onto land (woke up in bed, loaded a game): the boat's
    -- back home in the slip
    boat.aboard = false
    boat.home()
    return
  end
  boat.x, boat.y = player.x, player.y
  if moving then
    -- forward or turning: the bow swings round that way; straight back
    -- (the D-pad away from the bow) she backs up, bow still pointing ahead
    if player.facing ~= BACK[boat.facing] then boat.facing = player.facing end
    boat.stroke = (boat.stroke + dt * 1.2) % 1
  end
  player.facing, player.aim = boat.facing, nil      -- she sits facing the bow
end

-- Draw the boat at screen point (x, y) (its middle, at the waterline).
-- part = "back" (the hull and inside, under Thea) or "front" (the near
-- side of the hull, over her legs, and the oars). Plain shapes, a handful
-- of points: cheap enough to draw each frame.
local function axes(facing)
  if facing == "left" or facing == "right" then return GX, GY end
  return GY, GX
end
local function hull(x, y, facing, scale)
  local along, side = axes(facing)
  local pts = {}
  for i = 0, 17 do
    local a = i / 18 * math.pi * 2
    -- a canoe: long and slim, pointed at both ends
    local l = math.cos(a) * 27 * scale
    local w = math.sin(a) * 7 * scale * math.abs(math.sin(a)) ^ 0.6
    pts[#pts + 1] = x + along[1] * l + side[1] * w
    pts[#pts + 1] = y + (along[2] * l + side[2] * w) * 0.8
  end
  return pts
end

-- Hans's painted canoe: it lies along a column, or mirrored, along a row.
-- (+2, +20: the painting's middle on the boat's own point, measured
-- 2026-12-23. Drawn at 0.75 so it fits the one-tile slip: Hans, "did the
-- canoe get fatter? It doesn't even fit inside now")
local SIZE = 0.75
local function spot(x, y, facing)
  local iso = require("src.iso")
  return iso.snap(x + 2), iso.snap(y + 20), facing == "left" or facing == "right", require("data.painted").scale * SIZE
end
-- near = only its near side, over whoever sits in it (data/seats.lua)
local function paintedHull(x, y, facing, near)
  love.graphics.setColor(1, 1, 1)
  local px, py, flip, scale = spot(x, y, facing)
  if near then
    if not require("src.sprites").painted["base.farm_things"] then return false end
    require("src.sit").cover(require("data.seats").canoe, "base.farm_things", "canoe", px, py, flip, scale)
    return true
  end
  return require("src.sprites").drawPainted("base.farm_things", "canoe", 0, px, py, flip, SIZE)
end

-- The hero on the canoe's seat, legs bent. mirrored = the hero's picture is.
-- Returns false if there's no picture.
function boat.drawRower(x, y, facing, mirrored)
  local sit, marks = require("src.sit"), require("data.seats").canoe
  if not require("src.sprites").painted["base.farm_things"] then return false end
  local px, py, flip, scale = spot(x, y, facing)
  local place = (facing == "down" or facing == "right") and marks.bow or marks.stern
  local hx, hy = sit.point(place.hips, "base.farm_things", px, py, flip, scale)
  local kx, ky
  if place.knees then kx, ky = sit.point(place.knees, "base.farm_things", px, py, flip, scale) end
  return sit.figure(hx, hy, kx, ky, mirrored)
end

function boat.draw(x, y, facing, part, stroke)
  local outer = hull(x, y, facing, 1)
  if part ~= "front" then
    love.graphics.setColor(palette.get("lake_dark", 0.35))          -- its shadow on the water
    love.graphics.ellipse("fill", x, y + 3, 24, 7)
  end
  if part ~= "front" and not paintedHull(x, y, facing) then
    love.graphics.setColor(palette.get("fence"))
    love.graphics.polygon("fill", outer)
    love.graphics.setColor(palette.get("fence_dark"))
    love.graphics.polygon("fill", (hull(x, y - 2, facing, 0.78)))
    love.graphics.setColor(palette.get("fence_light"))
    love.graphics.setLineWidth(1)
    love.graphics.polygon("line", outer)
  end
  if part == "front" or part == nil and not require("src.sprites").painted["base.farm_things"] then
    -- the near half of the hull (screen-lower), so she sits down inside it
    local near = {}
    for i = 1, #outer, 2 do
      if outer[i + 1] >= y - 1 then near[#near + 1] = outer[i]; near[#near + 1] = outer[i + 1] end
    end
    if #near >= 6 and not (part == "front" and paintedHull(x, y, facing, true)) then
      love.graphics.setColor(palette.get("fence"))
      love.graphics.polygon("fill", near)
      love.graphics.setColor(palette.get("fence_light"))
      love.graphics.line(near)
    end
    if stroke then
      -- the oars, sweeping back and forth as she rows
      -- one paddle, dipped on one side then the other as she paddles
      local along, side = axes(facing)
      local sx, sy = boat.seat(facing)
      local s = (stroke or 0) < 0.5 and 1 or -1
      local pull = math.sin((stroke or 0) * math.pi * 4) * 6
      local tx, ty = x + sx + side[1] * s * 16 + along[1] * pull, y + sy + (side[2] * s * 16 + along[2] * pull) * 0.8
      love.graphics.setColor(palette.get("bark"))
      love.graphics.setLineWidth(2)
      love.graphics.line(x + sx - side[1] * s * 4, y + sy - 8, tx, ty)      -- (-8: in her lap, she sits)
      love.graphics.setColor(palette.get("fence_light"))
      love.graphics.ellipse("fill", tx, ty, 3, 2)               -- its blade in the water
      love.graphics.setLineWidth(1)
    end
  end
  love.graphics.setColor(1, 1, 1)
end

-- The boat floating on its own (not with Thea in it): drawn on the water,
-- under everything that stands. region = the place being drawn.
function boat.drawParked(region, iso)
  if boat.aboard or not boat.x then return end
  if map.regionAt(map.tileOf(boat.x, boat.y)) ~= region then return end
  iso.standSmooth(boat.x, boat.y, function()
    boat.draw(boat.x, boat.y, boat.facing, nil, nil)
  end)
end

return boat
