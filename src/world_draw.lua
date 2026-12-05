-- src/world_draw.lua: draws the farm and the house in the isometric view.
--
-- Nothing in here changes the game; it only draws it. The rules still work
-- on a flat grid in "world" pixels (see src/iso.lua). Drawing happens in
-- three layers:
--   1. the ground: one isometric tile per grid square, back to front
--   2. flat things on the ground (wet patches, mulch, the cursor)
--   3. things that stand up (Thea, animals, trees, crops...), sorted so the
--      ones in front are drawn last

local iso = require("src.iso")
local map = require("src.map")
local farm = require("src.farm")
local player = require("src.player")
local raccoon = require("src.raccoon")
local pickups = require("src.pickups")
local effects = require("src.effects")
local insects = require("src.insects")
local weather = require("src.weather")
local day = require("src.day")
local sprites = require("src.sprites")
local palette = require("data.palette")

local world = {}
local T = map.TILE

-- ------------------------------------------------------------ ground tiles
-- scrabling's sheet: 32x32 tiles, 11 to a row, numbered from 0. Each is a
-- diamond 32 wide and 16 tall on top, with 8 pixels of earth showing below.
local isoSheet, isoQuads
local ISO_TILE = {
  grass_1 = 22, grass_2 = 23, grass_flower = 24,  -- short yard grass
  mowed = 27,                                     -- cut grass, with stripes
  fallow = 33, fallow_2 = 34,                     -- tall, wild grass
  path = 0,                                       -- dry dirt
  soil_hard = 11,                                 -- packed old field
  soil_loose = 17,                                -- loosened, dark soil
  plot = 25, plot_wet = 25,                       -- raked bed (darker when wet)
}

local function loadTiles()
  isoSheet = love.graphics.newImage("assets/thirdparty/scrabling/tiles/isometric_tiles.png")
  isoQuads = {}
  for i = 0, 120 do
    isoQuads[i] = love.graphics.newQuad((i % 11) * 32, math.floor(i / 11) * 32, 32, 32,
      isoSheet:getDimensions())
  end
end

-- The name of the picture for a tile, the same names as the old top-down tiles
local function grassTile(col, row)
  local n = (col * 7 + row * 13) % 11
  if n == 0 then return "grass_flower" end
  if n % 2 == 0 then return "grass_2" end
  return "grass_1"
end
local function groundName(col, row)
  local ch = map.letter(col, row)
  if ch == "g" or ch == "m" or ch == "h" then return farm.tileName(col, row, grassTile(col, row)) end
  if ch == "d" then return "path" end
  if ch == "E" then return "path" end            -- the way out: a dirt doorstep
  if ch == "H" or ch == "B" or ch == "T" or ch == "K" then return "floor" end
  if ch == "W" then return "wall" end
  if ch == "n" then return nil end
  return grassTile(col, row)      -- under fences, the well, trees and the house
end

-- Draw one grid square's ground
local function drawGround(col, row)
  local name = groundName(col, row)
  if not name then return end
  local x, y = (col - 1) * T, (row - 1) * T          -- the tile's top corner, in world pixels
  local n = ISO_TILE[name]
  if n then
    local sx, sy = iso.point(x, y)
    local plot = farm.plotAt(col, row)
    local wet = plot and plot.wet > 0
    if wet then love.graphics.setColor(0.72, 0.72, 0.8) else love.graphics.setColor(1, 1, 1) end
    love.graphics.draw(isoSheet, isoQuads[n], sx - 16, sy - 8)
  else
    -- no isometric picture yet (the house floor): squash the old tile flat
    love.graphics.setColor(1, 1, 1)
    iso.flat(function() sprites.drawTile(name, x, y) end)
  end
end

-- Draw the ground the camera can see, back to front so nearer tiles overlap
local function drawGroundLayer(camX, camY, view, inside)
  local r1, r2 = 1, map.farmRows
  if inside then r1, r2 = map.farmRows + 1, map.rows end
  for row = r1, r2 do
    for col = 1, map.cols do
      local sx, sy = iso.point((col - 1) * T, (row - 1) * T)
      -- skip tiles well off screen (a tile reaches 16 left/right and 32 down)
      if sx + 16 >= camX and sx - 16 <= camX + view and sy + 32 >= camY and sy <= camY + view then
        drawGround(col, row)
      end
    end
  end
end

-- ------------------------------------------------------------ the cursor
local function drawBrackets(x, y, w, h, colour, alpha)
  local L = 7   -- length of each bracket arm
  local function corners(ox, oy)
    love.graphics.rectangle("fill", x + ox, y + oy, L, 2)                  -- top left
    love.graphics.rectangle("fill", x + ox, y + oy, 2, L)
    love.graphics.rectangle("fill", x + w - L + ox, y + oy, L, 2)          -- top right
    love.graphics.rectangle("fill", x + w - 2 + ox, y + oy, 2, L)
    love.graphics.rectangle("fill", x + ox, y + h - 2 + oy, L, 2)          -- bottom left
    love.graphics.rectangle("fill", x + ox, y + h - L + oy, 2, L)
    love.graphics.rectangle("fill", x + w - L + ox, y + h - 2 + oy, L, 2)  -- bottom right
    love.graphics.rectangle("fill", x + w - 2 + ox, y + h - L + oy, 2, L)
  end
  love.graphics.setColor(palette.get("ink", alpha * 0.6))   -- a dark edge so it shows on any ground
  corners(1, 1)
  love.graphics.setColor(palette.get(colour, alpha))
  corners(0, 0)
end

local CURSOR_KINDS = { plot = true, well = true, bed = true, pickup = true, stove = true,
                       place = true, hotel = true }
local function drawCursor(target, inside)
  local pulse = 1 + math.floor((love.timer.getTime() * 4) % 2)   -- 1 or 2 pixels out
  if target.kind == "raccoon" then
    -- brackets stand up around the raccoon
    iso.standAt(raccoon.x, raccoon.y, function()
      local x, y = math.floor(raccoon.x), math.floor(raccoon.y)
      drawBrackets(x - 14 - pulse, y - 16 - pulse, 28 + pulse * 2, 26 + pulse * 2, "apple", 1)
    end)
    return
  end
  -- everything else: brackets lying flat on the tile, so they look like a diamond
  iso.flat(function()
    if CURSOR_KINDS[target.kind] then
      local x, y = (target.col - 1) * T, (target.row - 1) * T
      local active = target.label ~= nil
      local p = active and pulse or 0
      drawBrackets(x - p, y - p, T + p * 2, T + p * 2, active and "cream" or "sand_light", active and 1 or 0.6)
    elseif target.col and not inside then
      drawBrackets((target.col - 1) * T, (target.row - 1) * T, T, T, "cream", 0.35)
    end
  end)
end

-- ------------------------------------------------------------ standing things
local wellTile = map.find("w")[1]
local bedTile = map.find("B")[1]
local tableTile = map.find("T")[1]
local stoveTile = map.find("K")[1]

-- A picture that stands on tile (col, row). It's drawn the old way, with its
-- bottom edge at the bottom of the tile; iso stands it on the tile's middle.
local function onTile(list, col, row, image, quad, height, alpha)
  local footX, footY = (col - 0.5) * T, row * T
  local wx, wy = (col - 0.5) * T, (row - 0.5) * T
  if list.inside ~= nil and (wy > map.farmHeight) ~= list.inside then return end
  table.insert(list, { depth = iso.depth(wx, wy), draw = function()
    iso.standAt(footX, footY - 4, function()
      love.graphics.setColor(1, 1, 1, alpha or 1)
      if quad then love.graphics.draw(image, quad, footX - 12, footY - height)
      else love.graphics.draw(image, footX - 12, footY - height) end
    end, wx, wy)
  end })
end

-- Firelight: a soft, flickering warm glow around the stove. "add" blending
-- brightens whatever is underneath, so it shows best when it's dark.
local function drawFirelight(strength)
  local cx, cy = iso.point((stoveTile.col - 0.5) * T, (stoveTile.row - 0.5) * T)
  cy = cy - 14
  local flicker = 1 + 0.08 * math.sin(love.timer.getTime() * 9) + 0.05 * math.sin(love.timer.getTime() * 23)
  love.graphics.setBlendMode("add")
  for i, r in ipairs({ 90, 60, 34 }) do
    love.graphics.setColor(palette.get(i == 3 and "wheat" or "pumpkin", strength * 0.09 * i))
    love.graphics.ellipse("fill", cx, cy, r * flicker, r * flicker * 0.6)
  end
  love.graphics.setBlendMode("alpha")
end

local function standingThings(ctx)
  local list = { inside = ctx.inside }
  -- only things on the same side as Thea (the farm, or inside the house)
  local function here(wy) return (wy > map.farmHeight) == ctx.inside end
  local function add(wx, wy, fn)
    if here(wy) then table.insert(list, { depth = iso.depth(wx, wy), draw = fn }) end
  end

  add(player.x, player.y, function() iso.standAt(player.x, player.y, player.draw) end)
  add(raccoon.x, raccoon.y, function() iso.standAt(raccoon.x, raccoon.y, raccoon.draw) end)

  -- crops and things lying on the ground
  for _, plot in ipairs(farm.plots) do
    if farm.stage(plot) then
      add(plot.x, plot.y, function()
        iso.standAt(plot.x, plot.y + 8, function() farm.drawCrop(plot) end)
      end)
    end
  end
  for _, p in ipairs(pickups.list) do
    add(p.x, p.y, function() iso.standAt(p.x, p.y + 6, function() pickups.drawOne(p) end) end)
  end

  -- the well, the furniture and the bee hotel
  onTile(list, wellTile.col, wellTile.row, sprites.wellImage, nil, 40)
  onTile(list, tableTile.col, tableTile.row, sprites.tableImage, nil, 24)
  onTile(list, stoveTile.col, stoveTile.row, sprites.stoveImage, nil, 40)
  onTile(list, bedTile.col, bedTile.row + 1, sprites.bedImage, nil, 48)
  if ctx.state.beeHotel then
    onTile(list, ctx.state.beeHotel.col, ctx.state.beeHotel.row, sprites.beeHotelImage, nil, 40)
  end
  -- while carrying the bee hotel: a see-through preview where it would go
  local t = ctx.state.target
  if t.kind == "place" and not ctx.doorway then
    onTile(list, t.col, t.row, sprites.beeHotelImage, nil, 40, t.label and 0.6 or 0.25)
  end

  -- fences: the old fence pictures, standing on their tiles for now
  -- trees: the maple changes with the seasons, the pine stays green;
  -- on windy days they sway, leaning a little from the base of the trunk
  local frame = ({ spring = 1, summer = 2, autumn = 3, winter = 4 })[day.season().key]
  for i, tree in ipairs(map.trees) do
    local wx, wy = (tree.col - 0.5) * T, (tree.row - 0.5) * T
    add(wx, wy, function()
      local sx, sy = iso.point(wx, wy)
      local lean = 0
      if weather.today.wind then lean = 0.06 * math.sin(love.timer.getTime() * 2.2 + i) end
      love.graphics.setColor(1, 1, 1)
      love.graphics.draw(sprites.treesImage, sprites.trees[tree.kind == "maple" and frame or 5],
        math.floor(sx), math.floor(sy) + 4, 0, 1, 1, 24, 72, lean, 0)
    end)
  end

  -- the house from outside: its picture stands at the front middle of its plot
  local h = map.house
  local hx, hy = h.x + h.w / 2, h.y + h.h
  add(hx, hy - T, function()
    local sx, sy = iso.point(hx, hy)
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(sprites.houseImage, math.floor(sx - sprites.houseImage:getWidth() / 2),
      math.floor(sy - sprites.houseImage:getHeight()))
  end)

  -- fences and the room's back walls stand up; front walls stay low so we
  -- can see into the room
  local room = map.room
  local topRow, leftCol = room.y / T + 1, room.x / T + 1
  for row = 1, map.rows do
    for col = 1, map.cols do
      local ch = map.letter(col, row)
      local wall = ch == "W" and (row == topRow or col == leftCol)
      if (ch == "f" and row <= map.farmRows) or wall then
        local name = wall and "wall" or nil
        local wx, wy = (col - 0.5) * T, (row - 0.5) * T
        add(wx, wy, function()
          iso.standAt((col - 0.5) * T, row * T, function()
            love.graphics.setColor(1, 1, 1)
            if name then sprites.drawTile(name, (col - 1) * T, (row - 1) * T)
            else map.drawFence(col, row) end
          end, wx, wy + 6)
        end)
      end
    end
  end

  table.sort(list, function(a, b) return a.depth < b.depth end)
  return list
end

-- ------------------------------------------------------------ everything
-- ctx: state, doorway, inside, camX, camY, view
function world.draw(ctx)
  if not isoSheet then loadTiles() end
  drawGroundLayer(ctx.camX, ctx.camY, ctx.view, ctx.inside)
  iso.flat(function()
    farm.drawWet(palette)
    farm.drawFlat()
  end)
  for _, thing in ipairs(standingThings(ctx)) do thing.draw() end
  effects.draw()

  if not ctx.inside then
    insects.draw()
    weather.draw(ctx.camX, ctx.camY, ctx.view, ctx.view)   -- rain, snow, or a warm or grey wash
  end

  -- Evening and night: a blue wash over the world (softer indoors, by the fire)
  local dark = day.darkness() * (ctx.inside and 0.5 or 1)
  if dark > 0 then
    love.graphics.setColor(palette.get("lake_dark", dark))
    love.graphics.rectangle("fill", ctx.camX, ctx.camY, ctx.view, ctx.view)
  end
  if ctx.inside then
    -- keep the glow inside the room: clip it to a box around the room's
    -- diamond (the scissor box is measured in canvas pixels)
    local r = map.room
    local left = iso.point(r.x, r.y + r.h)
    local right = iso.point(r.x + r.w, r.y)
    local _, top = iso.point(r.x, r.y)
    local _, bottom = iso.point(r.x + r.w, r.y + r.h)
    local z = ctx.zoom
    love.graphics.setScissor(math.max(0, (left - ctx.camX) * z), math.max(0, (top - 24 - ctx.camY) * z),
      (right - left) * z, (bottom - top + 24) * z)
    drawFirelight(0.15 + dark * 1.2)
    love.graphics.setScissor()
  end

  if not ctx.doorway then drawCursor(ctx.state.target, ctx.inside) end
end

return world
