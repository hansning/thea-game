-- src/yard_draw.lua: the run-down farm's junk, old pump and cold frames,
-- and the cold frames and tunnels Thea sets down (data/covers.lua).
-- Gemini's paintings where there are some, else simple boxes. Each box kind is
-- baked into one picture at tile (0, 0) and shown wherever it's needed, so a
-- piece costs one drawing call.
-- add, box, bake and vis come from src/world_draw.lua.

local farm = require("src.farm")
local map = require("src.map")
local iso = require("src.iso")
local clutter = require("src.clutter")
local furniture = require("src.furniture")
local sprites = require("src.sprites")
local T = map.TILE

local yard = {}

-- What Gemini has painted.
local PAINTED = { pump_mended = true, board = true, tin = true, rubble = true, cold_frame_broken = true, cold_frame_mended = true }

-- One tile of low tunnel: see-through plastic over a hoop at each end.
-- at(a, b) turns "along the tunnel, across it" into a spot on the tile.
local HOOP = 32          -- how high the hoops reach
local function tunnel(at)
  local palette = require("data.palette")
  local STEPS = 10
  local function point(along, i)          -- a point on the hoop, i = 0..STEPS from one foot to the other
    local turn = math.pi * i / STEPS
    local x, y = at(along, 12 - 11 * math.cos(turn))
    local sx, sy = iso.point(x, y)
    return sx, sy - HOOP * math.sin(turn) ^ 0.8
  end
  local function hoop(along)
    local line = {}
    for i = 0, STEPS do
      local x, y = point(along, i)
      line[#line + 1] = x; line[#line + 1] = y
    end
    love.graphics.setColor(palette.get("limestone"))
    love.graphics.setLineWidth(1.5)
    love.graphics.line(line)
  end
  hoop(0)
  for i = 0, STEPS - 1 do
    local x1, y1 = point(0, i)
    local x2, y2 = point(24, i)
    local x3, y3 = point(24, i + 1)
    local x4, y4 = point(0, i + 1)
    love.graphics.setColor(palette.get(i < STEPS / 2 and "sky" or "cream", i < STEPS / 2 and 0.2 or 0.3))
    love.graphics.polygon("fill", x1, y1, x2, y2, x3, y3, x4, y4)
  end
  hoop(24)
end

-- A walk-in poly tunnel is drawn in slices, so Thea and the crops can stand
-- among them: one slice of plastic and hoop per step along it, and one piece
-- of each end wall per tile. Each is a picture of its own at tile (0, 0).
local RIDGE = 58         -- how high the plastic reaches in the middle
local function ridgeAt(y, width)     -- its height at y, across a tunnel this wide (pixels)
  local u = math.abs(y - width / 2) / (width / 2)
  return RIDGE * math.sqrt(math.max(0, 1 - u ^ 2.6))
end
local function up(x, y, height)
  local sx, sy = iso.point(x, y)
  return sx, sy - height
end
local STEP = 6           -- the curve is drawn in straight bits this long

local function polySlice(width)
  local palette = require("data.palette")
  local function hoop(x)
    local line = {}
    for y = 0, width, STEP do
      local a, b = up(x, y, ridgeAt(y, width))
      line[#line + 1] = a; line[#line + 1] = b
    end
    love.graphics.setColor(palette.get("limestone"))
    love.graphics.setLineWidth(1.5)
    love.graphics.line(line)
  end
  for y = 0, width - STEP, STEP do
    local h1, h2 = ridgeAt(y, width), ridgeAt(y + STEP, width)
    local x1, y1 = up(0, y, h1)
    local x2, y2 = up(24, y, h1)
    local x3, y3 = up(24, y + STEP, h2)
    local x4, y4 = up(0, y + STEP, h2)
    local far = y < width / 2          -- the side facing away from us
    love.graphics.setColor(palette.get(far and "sky" or "cream", far and 0.25 or 0.38))
    love.graphics.polygon("fill", x1, y1, x2, y2, x3, y3, x4, y4)
  end
  hoop(0)
end

-- One tile of an end wall, y1 to y1 + 24 across a tunnel. The middle one has
-- the doorway: a wooden frame, and plastic only above it.
local DOOR = 40
local function polyEnd(y1, width, door)
  local palette = require("data.palette")
  love.graphics.setColor(palette.get("cream", 0.3))
  local low = door and DOOR or 0
  local rim = {}
  for y = y1, y1 + 24 - STEP, STEP do
    local a1, b1 = up(0, y, low)
    local a2, b2 = up(0, y + STEP, low)
    local a3, b3 = up(0, y + STEP, math.max(low, ridgeAt(y + STEP, width)))
    local a4, b4 = up(0, y, math.max(low, ridgeAt(y, width)))
    love.graphics.polygon("fill", a1, b1, a2, b2, a3, b3, a4, b4)
    if #rim == 0 then rim[1], rim[2] = a4, b4 end
    rim[#rim + 1] = a3; rim[#rim + 1] = b3
  end
  love.graphics.setLineWidth(2)
  love.graphics.setColor(palette.get("limestone"))
  love.graphics.line(rim)
  love.graphics.setColor(palette.get("fence"))
  local ax, ay = up(0, y1, 0)
  local bx, by = up(0, y1 + 24, 0)
  if door then
    love.graphics.line(ax, ay, ax, ay - DOOR, bx, by - DOOR, bx, by)
  else
    love.graphics.line(ax, ay - 1, bx, by - 1)       -- the board along the bottom
  end
end

local shapes        -- made once, the first time the farm is drawn
local function makeShapes(box)
  local function bin(fill)
    return function()
      box(3,3,21,21,2,0,"soil_dark","fence","fence_dark")
      for lift=2,11,4 do
        box(3,3,21,5,3,lift,"fence_light","fence","fence_dark")
        box(3,5,5,21,3,lift,"fence_light","fence","fence_dark")
      end
      if fill then
        box(5,5,19,19,10,2,fill,"soil","soil_dark")
        for n=0,2 do
          box(7+n*4,7+n%2*6,10+n*4,10+n%2*6,2,12,
            fill=="wheat" and "leaf" or "soil","soil_dark","bark")
        end
      end
      for lift=2,11,4 do
        box(19,5,21,19,3,lift,"fence_light","fence","fence_dark")
        box(3,19,21,21,3,lift,"fence_light","fence","fence_dark")
      end
    end
  end
  shapes = {
    board = function()
      box(3, 14, 21, 17, 2, 0, "driftwood", "fence", "fence_dark")
      box(6, 6, 9, 20, 2, 1, "fence_light", "fence", "fence_dark")
    end,
    tin = function()
      box(9, 9, 15, 15, 7, 0, "driftwood", "carrot_dark", "bark")
      box(10, 10, 14, 14, 1, 6, "bark", "bark", "ink")
    end,
    rubble = function()
      box(4, 5, 13, 12, 8, 0, "limestone", "driftwood", "bark")
      box(12, 8, 20, 17, 6, 0, "sand_light", "limestone", "driftwood")
      box(5, 13, 13, 20, 5, 0, "limestone", "driftwood", "bark")
      box(9, 9, 15, 14, 5, 7, "sand_light", "limestone", "driftwood")
    end,
    pump_broken = function()
      box(6, 6, 18, 18, 3, 0, "limestone", "driftwood", "bark")
      box(10, 10, 14, 14, 18, 3, "carrot_dark", "carrot_dark", "soil_dark")
      box(8, 14, 16, 16, 2, 3, "carrot_dark", "soil", "soil_dark")               -- its handle, fallen off
    end,
    cellar = function()
      box(1,1,23,23,6,0,"limestone","driftwood","bark")
      for x=3,18,4 do box(x,3,x+4,21,2,6,"fence_light","fence","fence_dark") end
      for y=5,18,12 do box(3,y,19,y+2,1,8,"fence_dark","bark","ink") end
      box(10,12,13,15,2,8,"limestone","driftwood","ink")
    end,
    bin_empty = bin(), bin_full = bin("wheat"), bin_ready = bin("soil_dark"),
    coop = function() require("src.hen_draw").coop(box) end,
    pump_mended = function(shades)
      box(6, 6, 18, 18, 3, 0, "sand_light", "limestone", "driftwood")
      box(10, 10, 14, 14, 18, 3, shades[1], shades[2], shades[3])
      box(14, 11, 18, 13, 2, 14, shades[1], shades[2], shades[3])                    -- the spout
      box(11, 14, 13, 21, 2, 19, "fence_light", "fence", "fence_dark")           -- the handle
      box(9, 9, 15, 15, 2, 21, shades[1], shades[2], shades[3])
    end,
    -- a low wooden rim round the tile; the crop stands inside
    cold_frame_broken = function()
      box(1, 1, 23, 3, 6, 0, "driftwood", "bark", "ink")
      box(1, 3, 3, 23, 5, 0, "driftwood", "bark", "ink")
      box(6, 9, 20, 11, 1, 0, "driftwood", "bark", "ink")
      box(8, 14, 13, 18, 1, 0, "lake_light", "lake", "lake_dark")                -- a pane in the weeds
      box(21, 8, 23, 23, 3, 0, "driftwood", "bark", "ink")
    end,
    cold_frame_mended = function()
      box(1, 1, 23, 2, 14, 0, "sky", "lake_light", "lake")                       -- the glass lid, propped open
      box(1, 1, 23, 3, 7, 0, "fence_light", "fence", "fence_dark")
      box(1, 3, 3, 23, 6, 0, "fence_light", "fence", "fence_dark")
      box(21, 3, 23, 23, 6, 0, "fence_light", "fence", "fence_dark")
      box(3, 21, 21, 23, 4, 0, "fence_light", "fence", "fence_dark")
    end,
  }
  shapes.tunnel_row = function() tunnel(function(a, b) return a, b end) end      -- runs along a row
  shapes.tunnel_col = function() tunnel(function(a, b) return b, a end) end      -- runs down a column
end

-- Which way a tunnel section at this tile runs: in line with its neighbours
function yard.tunnelShape(col, row)
  local function has(c, r)
    local p = farm.plotAt(c, r)
    return p and p.cover == "base.tunnel"
  end
  if not has(col - 1, row) and not has(col + 1, row) and (has(col, row - 1) or has(col, row + 1)) then
    return "tunnel_col"
  end
  return "tunnel_row"
end

-- still = true: the things that stay put; false: hens, tunnels that turn
-- see-through, and what Thea is about to set down (these change every frame)
function yard.draw(add, box, bake, vis, liftOf, placing, target, still)
  if not shapes then makeShapes(box) end
  -- behind = sorted at the tile's back corner, so a crop on it is drawn on top
  -- (front = sorted at the front corner, so the crop and Thea show through it)
  local function put(name, col, row, behind, front, colour)
    local across, down = (col - row) * 16, (col + row - 1) * 8       -- its middle on screen
    if across < vis.x0 or across > vis.x1 or down < vis.y0 or down > vis.y1 then return end
    local wx, wy = (col - 0.5) * T, (row - 0.5) * T
    if behind then wx, wy = wx - 6, wy - 6 end
    if front then wx, wy = wx + 8, wy + 8 end
    add(wx, wy, function()
      local sx, sy = iso.point((col - 1) * T, (row - 1) * T)
      love.graphics.push()
      love.graphics.translate(math.floor(sx + 0.5), math.floor(sy - liftOf(col, row) + 0.5))
      -- Gemini's painting first (one picture, nothing to bake), else the boxes
      if name == "coop" then
        love.graphics.setColor(1, 1, 1)
        if sprites.drawPainted("base.coop", require("src.day").season().key == "winter" and "coop_winter" or "coop",
            0, 0, T * 2 / 3) then love.graphics.pop() return end
      end
      if not (PAINTED[name] and furniture.outdoor(name, 0, T / 3)) then
        local key, draw = "yard:"..name, shapes[name]
        if colour then
          key = key..":"..colour
          draw = function() shapes[name](require("data.paints").tins[colour].shades) end
        end
        bake(key, 1, 0, 0, T, T, 38, 1, draw)
      end
      love.graphics.pop()
    end)
  end

  local function putCover(id, col, row)
    if id == "base.tunnel" then put(yard.tunnelShape(col, row), col, row, false, true)
    else put("cold_frame_mended", col, row, true) end
  end
  local function drawStill()
    for _, c in ipairs(clutter.list) do
      if not farm.cleared[c.id] then put(c.def.kind, c.col, c.row) end
    end
    for _, rep in ipairs(map.repairs) do
      if rep.kind == "pump" or rep.kind == "cold_frame" then
        put(rep.kind .. (map.isMended(rep.id) and "_mended" or "_broken"), rep.tiles[1][1],
          map.regions.farm.first + rep.tiles[1][2] - 1, rep.kind == "cold_frame", false,
          rep.kind == "pump" and map.isMended(rep.id) and farm.paintOf(rep.id))
      end
    end
    for _, p in ipairs(farm.covers) do putCover(p.cover, p.col, p.row) end
  end

  local coop = require("src.hens").coop
  if still and farm.cellar then
    put("cellar", farm.cellar.col, farm.cellar.row)
  elseif not still and placing=="base.cellar" and target.setCellar and target.label then
    put("cellar", target.col, target.row)
  end
  if still and farm.bin then
    local b = farm.bin
    local name = b.left==0 and "bin_ready" or require("src.compost").empty(b) and "bin_empty" or "bin_full"
    put(name,b.col,b.row)
  elseif not still and placing=="base.compost_bin" and target.label and target.binAction=="setBin" then
    put("bin_empty",target.col,target.row)
  end
  if still and coop then put("coop",coop.col,coop.row) end
  if still then drawStill(); return end
  if coop then
    local sx,sy = iso.point((coop.col-0.5)*T,(coop.row-0.5)*T)
    local margin = require("data.breeds").radius+24
    if sx>=vis.x0-margin and sx<=vis.x1+margin and sy>=vis.y0-margin and sy<=vis.y1+margin then
      require("src.hen_draw").add(add)
    end
  elseif placing=="base.coop" and target.kind=="place" and target.label then
    put("coop",target.col,target.row)
  end
  -- the walk-in poly tunnels (alpha = how solid; they fade while she's inside)
  local function putPoly(t, alpha)
    local width = t.h * T
    local lift = liftOf(t.col, t.row)
    local x0, y0 = (t.col - 1) * T, (t.row - 1) * T
    local door = math.floor(t.h / 2)
    -- a picture whose own corner is x across the tunnel's length, sorted at (wx, wy)
    local function piece(name, x, wx, wy, y1, y2, drawFn)
      local across, down = iso.point(x0 + x, y0 + (y1 + y2) / 2)
      local reach = (y2 - y1) / 3 + 24
      if across < vis.x0 - reach or across > vis.x1 + reach or down < vis.y0 - reach or down > vis.y1 + reach then return end
      add(wx, wy, function()
        local sx, sy = iso.point(x0 + x, y0)
        love.graphics.push()
        love.graphics.translate(math.floor(sx + 0.5), math.floor(sy - lift + 0.5))
        bake("yard:poly_" .. name, 1, 0, y1, T, y2, RIDGE + 4, alpha, drawFn)
        love.graphics.pop()
      end)
    end
    for i = 0, t.w - 1 do
      piece("slice", i * T, x0 + (i + 0.5) * T, y0 + width - 1, 0, width, function() polySlice(width) end)
    end
    for j = 0, t.h - 1 do
      local function wall() polyEnd(j * T, width, j == door) end
      piece("end_" .. j, 0, x0 + 1, y0 + (j + 0.5) * T, j * T, (j + 1) * T, wall)
      piece("end_" .. j, t.w * T, x0 + t.w * T - 1, y0 + (j + 0.5) * T, j * T, (j + 1) * T, wall)
    end
  end
  local liftoff = require("src.liftoff")
  liftoff.roofs = farm.polyTunnels
  for _, t in ipairs(farm.polyTunnels) do
    putPoly(t, 0.4 + 0.6 * liftoff.roofAlpha(t))       -- (the hoops stay faintly there)
  end

  -- carrying one: a preview where it would go
  if target.kind == "place" and target.corner then
    local def = farm.coverDefs[placing]
    putPoly({ col = target.corner.col, row = target.corner.row, w = def.w, h = def.h }, 0.7)
  elseif farm.coverDefs[placing or ""] and target.kind == "place" and target.label then
    putCover(placing, target.col, target.row)
  end
end

return yard
