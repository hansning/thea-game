-- src/glass_rooms.lua: what's inside a greenhouse, seen through its glass
-- (Hans, 2026-12-22: "it'll have to be visible what's inside, so that roof
-- lift off is seamless").
--
-- The painted greenhouse is see-through. Behind it goes the real room, the
-- same drawing that shows when the roof lifts off (main.lua drawLifted), so
-- walking in only fades the glass away. Drawing a whole room every frame
-- would be slow on the handheld, so it's drawn once into a picture, and again
-- only when something may have changed: a bed indoors, the day, the season, or
-- after Thea has been inside.
local map = require("src.map")
local iso = require("src.iso")
local day = require("src.day")
local farm = require("src.farm")
local liftoff = require("src.liftoff")
local T = map.TILE

local glass = {}
local pictures = {}        -- room's region name -> { canvas, x, y (its corner, in the room's own screen units), key }
local WALL = 44            -- room above the floor for the walls and tall plants

-- A building's room if it has glass walls: its name in map.regions, and the region
local function roomOf(b)
  local name = b.inside or b.def.inside
  local r = name and map.regions[name]
  if r and r.liftoff and r.look and r.look.glass then return name, r end
end
glass.roomOf = roomOf

-- Where a building is on screen, roughly: is it worth a picture?
local function near(b, ctx)
  local x, y = iso.point((b.col1 + b.col2) / 2 * T, (b.row1 + b.row2) / 2 * T)
  local w, h = ctx.viewW or ctx.view, ctx.view
  return x > ctx.camX - 160 and x < ctx.camX + w + 160 and y > ctx.camY - 160 and y < ctx.camY + h + 220
end

local function paint(name, r, ctx, drawWorld, key)
  local x1, y1 = -T, (r.first - 2) * T
  local x2, y2 = (r.cols + 1) * T, (r.last + 1) * T
  local left, right = iso.point(x1, y2), iso.point(x2, y1)
  local _, top = iso.point(x1, y1)
  local _, bottom = iso.point(x2, y2)
  left, top = math.floor(left), math.floor(top - WALL)
  local w, h = math.ceil(right - left), math.ceil(bottom - top)
  local res = ctx.res or 1
  local pic = pictures[name]
  if not pic or pic.res ~= res then
    if pic then pic.canvas:release() end
    pic = { canvas = love.graphics.newCanvas(w * res, h * res), res = res }
    pictures[name] = pic
  end
  pic.x, pic.y, pic.key = left, top, key
  love.graphics.push("all")
  love.graphics.reset()
  love.graphics.setCanvas({ pic.canvas, stencil = true })
  love.graphics.clear(0, 0, 0, 0)
  love.graphics.scale(res)
  love.graphics.translate(-left, -top)
  drawWorld({ state = ctx.state, tools = ctx.tools, region = name, inside = true, roomOnly = true, noCursor = true, noWalls = true,
              night = 0, camX = left, camY = top, view = h, viewW = w, zoom = 1, res = res })
  love.graphics.pop()
end

-- Before an outdoor view is drawn: paint a room that's near and out of date
-- (one a frame at most). drawWorld = world.draw.
function glass.update(ctx, drawWorld)
  if liftoff.door and pictures[liftoff.door.region] then
    pictures[liftoff.door.region].key = nil         -- she's inside: things may change
  end
  for _, b in ipairs(map.buildings) do
    local name, r = roomOf(b)
    if r and b.region == ctx.region and b ~= ctx.hideBuilding and near(b, ctx) then
      local key = farm.roomVersion .. ":" .. day.number .. ":" .. day.season().key
      local pic = pictures[name]
      if not pic or pic.key ~= key or pic.res ~= (ctx.res or 1) then return paint(name, r, ctx, drawWorld, key) end
    end
  end
end

-- Behind a building's painting: its room, if it has glass walls. (The caller
-- has already moved up to the building's ground.)
function glass.draw(b, alpha)
  local name = roomOf(b)
  local pic = name and pictures[name]
  if not pic then return end
  local x, y = iso.point(liftoff.offset(name))
  love.graphics.setColor(alpha, alpha, alpha, alpha)
  love.graphics.setBlendMode("alpha", "premultiplied")      -- (a canvas's colours already have their alpha in them)
  love.graphics.draw(pic.canvas, x + pic.x, y + pic.y, 0, 1 / pic.res, 1 / pic.res)
  love.graphics.setBlendMode("alpha")
  love.graphics.setColor(1, 1, 1)
end

return glass
