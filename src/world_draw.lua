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
local LEVEL = 8          -- screen pixels per level of raised ground

-- Raised ground lifts whatever stands on it
local function liftOf(col, row)
  local h = map.heightAt(col, row)
  return h > 0 and h * LEVEL or 0
end
iso.liftAt = function(x, y) return liftOf(map.tileOf(x, y)) end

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
local WATER = 88          -- pond water
local EARTH = 0           -- the sides of raised ground
local FOREST_FLOOR = { 33, 34, 35, 22, 23, 29 }   -- outside the fence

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
    local h = plot and plot.height or 0
    if h < 0 then
      -- a pond: water sits a little lower than the ground around it
      love.graphics.setColor(1, 1, 1)
      love.graphics.draw(isoSheet, isoQuads[WATER], sx - 16, sy - 8 + 5)
      return
    end
    -- raised ground: earth blocks stacked up, then the top
    love.graphics.setColor(1, 1, 1)
    for level = 0, h - 1 do
      love.graphics.draw(isoSheet, isoQuads[EARTH], sx - 16, sy - 8 - level * LEVEL)
    end
    local wet = plot and plot.wet > 0
    if wet then love.graphics.setColor(0.72, 0.72, 0.8) end
    love.graphics.draw(isoSheet, isoQuads[n], sx - 16, sy - 8 - h * LEVEL)
  else
    -- no isometric picture yet (the house floor): squash the old tile flat
    love.graphics.setColor(1, 1, 1)
    iso.flat(function() sprites.drawTile(name, x, y) end)
  end
end

-- Draw the ground the camera can see, back to front so nearer tiles overlap
-- The forest beyond the fence: just for looks (Thea can't go there yet).
-- What grows where comes from the tile's position, so it never changes.
local FOREST = 8          -- how many tiles deep it reaches past the fence
local function hash(col, row) return (col * 73856093 + row * 19349663) % 1000 end
local function inFarm(col, row) return col >= 1 and col <= map.cols and row >= 1 and row <= map.farmRows end

local function onScreen(sx, sy, camX, camY, view, reach)
  return sx + reach >= camX and sx - reach <= camX + view and sy + 32 >= camY and sy - 80 <= camY + view
end

local function drawGroundLayer(camX, camY, view, inside)
  local r1, r2, c1, c2 = 1 - FOREST, map.farmRows + FOREST, 1 - FOREST, map.cols + FOREST
  if inside then r1, r2, c1, c2 = map.farmRows + 1, map.rows, 1, map.cols end
  for row = r1, r2 do
    for col = c1, c2 do
      local sx, sy = iso.point((col - 1) * T, (row - 1) * T)
      -- skip tiles off screen (a tile reaches 16 left and right, and 32 down)
      if onScreen(sx, sy, camX, camY, view, 16) then
        if inside or inFarm(col, row) then
          drawGround(col, row)
        else
          love.graphics.setColor(0.85, 0.9, 0.85)    -- a little shadier under the trees
          love.graphics.draw(isoSheet, isoQuads[FOREST_FLOOR[hash(col, row) % #FOREST_FLOOR + 1]], sx - 16, sy - 8)
        end
      end
    end
  end
end

-- Forest trees on the screen right now, added to the standing list
local function addForest(add, ctx, frame)
  for row = 1 - FOREST, map.farmRows + FOREST do
    for col = 1 - FOREST, map.cols + FOREST do
      local n = hash(col, row)
      -- not inside the farm, not hard against the fence, and only some tiles
      local nearFence = col >= 0 and col <= map.cols + 1 and row >= 0 and row <= map.farmRows + 1
      if not inFarm(col, row) and not nearFence and n % 5 < 2 then
        local wx, wy = (col - 0.5) * T + (n % 7) - 3, (row - 0.5) * T + (n % 5) - 2
        local sx, sy = iso.point(wx, wy)
        if onScreen(sx, sy, ctx.camX, ctx.camY, ctx.view, 30) then
          local pine = n % 3 == 0
          add(wx, wy, function()
            love.graphics.setColor(1, 1, 1)
            love.graphics.draw(sprites.treesImage, sprites.trees[pine and 5 or frame],
              math.floor(sx), math.floor(sy) + 4, 0, 1, 1, 24, 72)
          end)
        end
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
  -- (lifted up onto raised ground)
  love.graphics.push()
  if target.col then love.graphics.translate(0, -liftOf(target.col, target.row)) end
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
  love.graphics.pop()
end

-- ------------------------------------------------------------ standing things
-- Trees shake for a moment when the axe hits them: shaking["col,row"] = time left
local shaking = {}
function world.shakeTree(col, row, felled)
  shaking[col .. "," .. row] = felled and 0 or 0.35
end

local HOUSE_ISO_ORIGIN = { 65, 50 }   -- keep in step with tools/make_sprites.py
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

-- ------------------------------------------------------------ simple 3D boxes
-- A box standing on the ground: world rectangle x0..x1, y0..y1, h screen
-- pixels tall, lifted off the ground by lift. Only the top and the two sides
-- that face us (south and east) are drawn. Colours are palette names.
local function box(x0, y0, x1, y1, h, lift, top, south, east)
  local function pt(x, y, up)
    local sx, sy = iso.point(x, y)
    return sx, sy - (lift or 0) - (up or 0)
  end
  local ax, ay = pt(x0, y0, h)
  local bx, by = pt(x1, y0, 0); local bxu, byu = pt(x1, y0, h)
  local cx, cy = pt(x1, y1, 0); local cxu, cyu = pt(x1, y1, h)
  local dx, dy = pt(x0, y1, 0); local dxu, dyu = pt(x0, y1, h)
  love.graphics.setColor(palette.get(south))
  love.graphics.polygon("fill", dx, dy, cx, cy, cxu, cyu, dxu, dyu)
  love.graphics.setColor(palette.get(east))
  love.graphics.polygon("fill", cx, cy, bx, by, bxu, byu, cxu, cyu)
  love.graphics.setColor(palette.get(top))
  love.graphics.polygon("fill", ax, ay, bxu, byu, cxu, cyu, dxu, dyu)
  love.graphics.setColor(palette.get("ink", 0.8))
  love.graphics.setLineWidth(1)
  love.graphics.polygon("line", ax, ay, bxu, byu, bx, by, cx, cy, dx, dy, dxu, dyu)
end

-- A fence tile: a post in the middle, and rails reaching toward each
-- neighbouring fence tile (they meet the neighbour's rails halfway)
local function drawFence(col, row)
  local cx, cy = (col - 0.5) * T, (row - 0.5) * T
  local function isFence(c, r) return map.letter(c, r) == "f" and r <= map.farmRows end
  for _, d in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
    if isFence(col + d[1], row + d[2]) then
      local x0, x1 = math.min(cx, cx + d[1] * 12), math.max(cx, cx + d[1] * 12)
      local y0, y1 = math.min(cy, cy + d[2] * 12), math.max(cy, cy + d[2] * 12)
      if d[1] == 0 then x0, x1 = cx - 1, cx + 1 else y0, y1 = cy - 1, cy + 1 end
      box(x0, y0, x1, y1, 2, 4, "fence_light", "fence", "fence_dark")
      box(x0, y0, x1, y1, 2, 10, "fence_light", "fence", "fence_dark")
    end
  end
  box(cx - 2, cy - 2, cx + 2, cy + 2, 15, 0, "fence_light", "fence", "fence_dark")
end

-- The well: a round-ish stone ring with water, two posts and a little roof
local function drawWellBox(col, row)
  local cx, cy = (col - 0.5) * T, (row - 0.5) * T
  box(cx - 9, cy - 9, cx + 9, cy + 9, 10, 0, "lake_dark", "limestone", "driftwood")
  box(cx - 9, cy - 1, cx - 7, cy + 1, 26, 10, "fence_light", "fence", "fence_dark")
  box(cx + 7, cy - 1, cx + 9, cy + 1, 26, 10, "fence_light", "fence", "fence_dark")
  box(cx - 11, cy - 8, cx + 11, cy + 8, 3, 36, "barn_red", "barn_dark", "barn_dark")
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
  -- the well and the furniture, as simple boxes in the isometric view
  local function at(col, row) return (col - 1) * T, (row - 1) * T end
  add((wellTile.col - 0.5) * T, (wellTile.row - 0.5) * T, function() drawWellBox(wellTile.col, wellTile.row) end)
  do
    local x, y = at(tableTile.col, tableTile.row)
    add(x + 12, y + 12, function()
      box(x + 4, y + 4, x + 20, y + 20, 3, 9, "fence_light", "fence", "fence_dark")    -- table top
      box(x + 6, y + 16, x + 8, y + 18, 9, 0, "fence", "fence_dark", "fence_dark")      -- front legs
      box(x + 16, y + 16, x + 18, y + 18, 9, 0, "fence", "fence_dark", "fence_dark")
      box(x + 16, y + 6, x + 18, y + 8, 9, 0, "fence", "fence_dark", "fence_dark")
    end)
  end
  do
    local x, y = at(stoveTile.col, stoveTile.row)
    add(x + 12, y + 12, function()
      box(x + 3, y + 3, x + 21, y + 21, 18, 0, "bark", "fence_dark", "ink")             -- iron body
      local fx, fy = iso.point(x + 12, y + 21)                                          -- the fire door
      local flicker = math.floor(love.timer.getTime() * 8) % 2
      love.graphics.setColor(palette.get(flicker == 0 and "pumpkin" or "carrot"))
      love.graphics.polygon("fill", fx - 4, fy - 4, fx + 2, fy - 1, fx + 2, fy - 9, fx - 4, fy - 12)
      box(x + 15, y + 6, x + 18, y + 9, 22, 18, "driftwood", "bark", "ink")             -- chimney pipe
    end)
  end
  do
    local x, y = at(bedTile.col, bedTile.row)
    add(x + 12, y + 24, function()
      box(x + 2, y + 2, x + 22, y + 46, 6, 0, "fence_light", "fence", "fence_dark")     -- frame
      box(x + 3, y + 14, x + 21, y + 45, 3, 6, "lavender_light", "grape", "grape")     -- quilt
      box(x + 5, y + 4, x + 19, y + 12, 3, 6, "cream", "sand_light", "sand_light")      -- pillow
      box(x + 2, y + 1, x + 22, y + 3, 14, 0, "fence_light", "fence", "fence_dark")     -- headboard
    end)
  end
  -- the bee hotel: a little wooden box of hollow stems on a post
  local function hotel(col, row)
    local x, y = at(col, row)
    local lift = liftOf(col, row)
    box(x + 10, y + 10, x + 14, y + 14, 14, lift, "fence", "fence", "fence_dark")
    box(x + 5, y + 7, x + 19, y + 17, 14, lift + 14, "wheat_dark", "fence_light", "fence")
    local fx, fy = iso.point(x + 12, y + 17)
    love.graphics.setColor(palette.get("ink"))
    for i = 0, 2 do for j = 0, 1 do
      love.graphics.rectangle("fill", math.floor(fx - 7 + i * 3 + j), math.floor(fy - lift - 24 + j * 4 - i * 1.5), 1, 1)
    end end
    box(x + 3, y + 5, x + 21, y + 19, 2, lift + 28, "barn_red", "barn_dark", "barn_dark")
  end
  if ctx.state.beeHotel then
    local h = ctx.state.beeHotel
    add((h.col - 0.5) * T, (h.row - 0.5) * T, function() hotel(h.col, h.row) end)
  end
  -- while carrying the bee hotel: a see-through preview where it would go
  local t = ctx.state.target
  if t.kind == "place" and not ctx.doorway then
    add((t.col - 0.5) * T, (t.row - 0.5) * T, function()
      if t.label then hotel(t.col, t.row) end
    end)
  end

  -- fences: the old fence pictures, standing on their tiles for now
  -- trees: the maple changes with the seasons, the pine stays green;
  -- on windy days they sway, leaning a little from the base of the trunk
  local frame = ({ spring = 1, summer = 2, autumn = 3, winter = 4 })[day.season().key]
  for i, tree in ipairs(map.trees) do
    local wx, wy = (tree.col - 0.5) * T, (tree.row - 0.5) * T
    local key = tree.col .. "," .. tree.row
    add(wx, wy, function()
      local sx, sy = iso.point(wx, wy)
      if farm.isStump(tree.col, tree.row) then
        -- just a stump until it sprouts again
        love.graphics.setColor(1, 1, 1)
        love.graphics.draw(isoSheet, isoQuads[52], math.floor(sx) - 16, math.floor(sy) - 24)
        return
      end
      local lean = 0
      if weather.today.wind then lean = 0.06 * math.sin(love.timer.getTime() * 2.2 + i) end
      local shake = shaking[key]
      if shake and shake > 0 then
        shaking[key] = shake - love.timer.getDelta()
        lean = lean + 0.05 * math.sin(shake * 60) * shake / 0.35
      end
      love.graphics.setColor(1, 1, 1)
      love.graphics.draw(sprites.treesImage, sprites.trees[tree.kind == "maple" and frame or 5],
        math.floor(sx), math.floor(sy) + 4, 0, 1, 1, 24, 72, lean, 0)
    end)
  end

  -- the house from outside (drawn for the isometric view by the sprite
  -- script; HOUSE_ISO_ORIGIN is where world point 0, 0 sits in its picture).
  -- It's sorted by the middle of its plot.
  local h = map.house
  add(h.x + h.w / 2, h.y + h.h / 2, function()
    love.graphics.setColor(1, 1, 1)
    love.graphics.draw(sprites.houseIsoImage, -HOUSE_ISO_ORIGIN[1], -HOUSE_ISO_ORIGIN[2])
  end)
  if not ctx.inside then addForest(add, ctx, frame) end

  -- fences and the room's back walls stand up; front walls stay low so we
  -- can see into the room
  local room = map.room
  local topRow, leftCol = room.y / T + 1, room.x / T + 1
  for row = 1, map.rows do
    for col = 1, map.cols do
      local ch = map.letter(col, row)
      local wall = ch == "W" and (row == topRow or col == leftCol)
      local wx, wy = (col - 0.5) * T, (row - 0.5) * T
      if ch == "f" and row <= map.farmRows then
        add(wx, wy, function() drawFence(col, row) end)
      elseif ch == "W" then
        -- back walls stand tall; front walls stay low so we can see in
        local x, y = (col - 1) * T, (row - 1) * T
        add(wx, wy, function()
          box(x, y, x + T, y + T, wall and 36 or 6, 0, "sand_light", "limestone", "driftwood")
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
  -- straw mulch lying on plots (wet ground is already shaded darker)
  for _, plot in ipairs(farm.plots) do
    if plot.mulched then
      love.graphics.push()
      love.graphics.translate(0, -liftOf(plot.col, plot.row))
      iso.flat(function() farm.drawMulch(plot) end)
      love.graphics.pop()
    end
  end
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
