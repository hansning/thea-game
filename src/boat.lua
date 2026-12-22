-- The rowboat (Hans, 2026-12-22): kept in the boathouse's slip in
-- Bramblewick. Face it and press A to get in, row about on open water (~),
-- face a beach, the dock or the boathouse walkway and press A to step out.
-- The boat stays where she leaves it until the game is closed; a new game or
-- a loaded one finds it back home in the slip (where it is isn't saved).
-- For now the boat stays in the bay: rowing home to the farm can come later.
local map = require("src.map")
local palette = require("data.palette")

local boat = {
  aboard = false,      -- is Thea sitting in it?
  x = nil, y = nil,    -- where it floats, in world pixels (its middle)
  facing = "up",       -- which way its bow points (a grid direction)
  stroke = 0,          -- how far through a pull of the oars (for drawing)
}

-- Home: the middle of the boathouse slip (data/interiors.lua "slip")
function boat.home()
  for name, r in pairs(map.regions) do
    if r.look and r.look.slip then
      local col = r.look.slip + 1
      local row = math.floor((r.first + r.last) / 2) + 1
      boat.x, boat.y, boat.facing = (col - 0.5) * map.TILE, (row - 0.5) * map.TILE, "down"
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
  player.x, player.y = boat.x, boat.y
end

-- Step out onto the tile (col, row); the boat stays floating where it is
function boat.leave(player, col, row)
  boat.aboard = false
  boat.x, boat.y = player.x, player.y
  player.x, player.y = (col - 0.5) * map.TILE, (row - 0.5) * map.TILE
end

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
  boat.x, boat.y, boat.facing = player.x, player.y, player.facing
  if moving then boat.stroke = (boat.stroke + dt * 1.2) % 1 end
end

-- Draw the boat at screen point (x, y) (its middle, at the waterline).
-- part = "back" (the hull and inside, under Thea) or "front" (the near
-- side of the hull, over her legs, and the oars). Plain shapes, a handful
-- of points: cheap enough to draw each frame.
-- On screen a step along a grid row (+x) goes right and down, and a step
-- along a column (+y) goes left and down: the boat lies along one of those.
local GX, GY = { 2 / math.sqrt(5), 1 / math.sqrt(5) }, { -2 / math.sqrt(5), 1 / math.sqrt(5) }
local function axes(facing)
  if facing == "left" or facing == "right" then return GX, GY end
  return GY, GX
end
local function hull(x, y, facing, scale)
  local along, side = axes(facing)
  local pts = {}
  for i = 0, 17 do
    local a = i / 18 * math.pi * 2
    -- a pointed bow and stern: narrower towards the ends
    local l = math.cos(a) * 22 * scale
    local w = math.sin(a) * 9 * scale * (0.55 + 0.45 * math.abs(math.sin(a)))
    pts[#pts + 1] = x + along[1] * l + side[1] * w
    pts[#pts + 1] = y + (along[2] * l + side[2] * w) * 0.8
  end
  return pts
end

function boat.draw(x, y, facing, part, stroke)
  local outer = hull(x, y, facing, 1)
  if part ~= "front" then
    love.graphics.setColor(palette.get("lake_dark", 0.35))          -- its shadow on the water
    love.graphics.ellipse("fill", x, y + 3, 24, 7)
    love.graphics.setColor(palette.get("fence"))
    love.graphics.polygon("fill", outer)
    love.graphics.setColor(palette.get("fence_dark"))
    love.graphics.polygon("fill", (hull(x, y - 2, facing, 0.78)))
    love.graphics.setColor(palette.get("fence_light"))
    love.graphics.setLineWidth(1)
    love.graphics.polygon("line", outer)
  end
  if part ~= "back" then
    -- the near half of the hull (screen-lower), so she sits down inside it
    local near = {}
    for i = 1, #outer, 2 do
      if outer[i + 1] >= y - 1 then near[#near + 1] = outer[i]; near[#near + 1] = outer[i + 1] end
    end
    if #near >= 6 then
      love.graphics.setColor(palette.get("fence"))
      love.graphics.polygon("fill", near)
      love.graphics.setColor(palette.get("fence_light"))
      love.graphics.line(near)
    end
    if stroke then
      -- the oars, sweeping back and forth as she rows
      local swing = math.sin((stroke or 0) * math.pi * 2) * 0.5
      local along, side = axes(facing)
      love.graphics.setColor(palette.get("bark"))
      love.graphics.setLineWidth(2)
      for _, s in ipairs({ -1, 1 }) do
        local ox, oy = side[1] * s, side[2] * s * 0.8         -- out to that side
        local fx, fy = along[1] * swing, along[2] * swing     -- fore and aft
        love.graphics.line(x + ox * 6, y + oy * 6 - 5, x + ox * 20 + fx * 8, y + oy * 20 + fy * 8 + 1)
      end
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
