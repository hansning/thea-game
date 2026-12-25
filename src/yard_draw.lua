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
local stills = require("src.stills")

-- What Gemini has painted.
local PAINTED = { pump_broken = true, pump_mended = true, board = true, tin = true, rubble = true, cold_frame_broken = true, cold_frame_mended = true }
-- One-tile things on their own sheet (data/painted.lua "base.yard_things"), and how far
-- above the tile's front corner each one stands (screen units).
-- Bigger ones on "base.farm_finds": how far below the tile's middle they stand
-- (they cover 2 x 2 tiles, and are put on the front one)
local FINDS = { brambles = 1, family_cellar = -8, stone_1 = 6, stone_2 = 6, posy = 8 }
-- The farm's old things (data/keepsakes.lua) and Mum's seed tins, on "base.farm_more"
local KEPT = { seed_tin = 4 }
for _, k in ipairs(require("data.keepsakes")) do KEPT[k.pose] = k.down end
local ON_TILE = { leaves = 3, puddle3 = 3, puddle2 = 4, puddle1 = 5, toadHouse = 2, toad = 0,
                  bin_empty = 0, bin_full = 0, bin_ready = 0, cellar = 0,
                  stoneStep = 2, edgeRow = 3, edgeColumn = 3, birdhouse = 5 }
-- The see-through ones: what's under them is drawn first, and shows through.
local COVERS = { cold_frame_mended = "cold_frame", tunnel_alone = "alone", tunnel_front = "front",
                 tunnel_middle = "middle", tunnel_back = "back", net_alone = "net_alone",
                 net_front = "net_front", net_middle = "net_middle", net_back = "net_back" }

local polyQuad      -- one strip of the poly tunnel's picture, reused
local shapes        -- made once, the first time the farm is drawn
local function stone(box, high)
  box(5,8,19,16,high-6,0,"cream","limestone","driftwood")
  box(7,9,17,15,3,high-6,"cream","limestone","driftwood")
  box(9,10,15,14,2,high-3,"cream","limestone","driftwood")
end
local function posy(box)
  box(8,18,15,20,1,0,"leaf","leaf_dark","leaf_dark")
  box(8,18,10,20,2,1,"lavender_light","lavender","lavender")
  box(11,17,13,19,3,1,"wheat_light","wheat","wheat_dark")
  box(14,18,16,20,2,1,"cream","sand_light","limestone")
end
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
    leaves = function()
      box(4,9,17,17,1,0,"carrot_dark","bark","bark")
      box(10,6,18,12,2,0,"carrot","carrot_dark","bark")
      box(7,12,12,16,1,1,"fence_light","carrot","bark")
    end,
    stoneStep = function()
      box(3,5,21,19,1,0,"limestone","driftwood","bark")
      box(6,3,18,21,1,0,"limestone","driftwood","bark")
    end,
    edgeRow = function()
      box(0,10,24,14,4,0,"fence_light","fence","fence_dark")
      box(10,9,14,15,6,0,"fence_light","fence","bark")
    end,
    edgeColumn = function()
      box(10,0,14,24,4,0,"fence_light","fence","fence_dark")
      box(9,10,15,14,6,0,"fence_light","fence","bark")
    end,
    birdhouse = function(tint)
      local c=tint or {"fence_light","fence","fence_dark"}
      box(10,10,14,14,19,0,"fence_light","fence","bark")
      box(5,6,19,18,12,18,c[1],c[2],c[3])
      box(10,18,14,19,4,23,"ink","ink","ink")
      box(3,4,21,20,3,30,"carrot_dark","barn_red","bark")
      box(6,5,18,19,3,33,"carrot","carrot_dark","barn_red")
    end,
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
    toadHouse = function()
      for _,x in ipairs({3,16}) do box(x,5,x+5,19,6,0,"limestone","driftwood","bark") end
      box(2,4,22,20,3,6,"limestone","driftwood","bark")
      box(8,8,16,12,5,0,"ink","ink","ink")
    end,
    toad = function()
      box(12,18,21,23,4,0,"leaf","leaf_dark","bark")
      for _,x in ipairs({13,18}) do box(x,21,x+2,23,2,4,"wheat","ink","ink") end
    end,
    -- simple stand-ins until the paintings come (review/farm-finds)
    stone_1 = function() stone(box, 17) end,
    stone_2 = function() stone(box, 14) end,
    stone_flowers = function() stone(box, 15) posy(box) end,
    brambles = function()
      box(2,3,22,22,8,0,"leaf_dark","grass_dark","soil_dark")
      box(5,5,18,20,6,8,"leaf","leaf_dark","grass_dark")
      box(9,8,19,17,5,14,"leaf_dark","grass_dark","soil_dark")
      box(4,21,20,23,5,0,"driftwood","fence_dark","bark")
      box(6,16,8,18,2,14,"grape","grape_dark","grape_dark")
      box(14,18,16,20,2,8,"grape","grape_dark","grape_dark")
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
end

-- Which way a tunnel (or netting) section at this tile runs: in line with its neighbours of the same kind
function yard.tunnelShape(col, row)
  local here = farm.plotAt(col, row)
  local kind = here and here.cover
  local function has(c, r)
    local p = farm.plotAt(c, r)
    return p and p.cover == kind
  end
  if not has(col - 1, row) and not has(col + 1, row) and (has(col, row - 1) or has(col, row + 1)) then
    return "tunnel_col"
  end
  return "tunnel_row"
end

-- Which of the painted pieces a section is: the end nearest us (front), the far
-- end (back), one in between, or a section on its own. The painting runs down a
-- column, so along a row it's mirrored (the second answer).
function yard.tunnelPiece(col, row)
  local alongRow = yard.tunnelShape(col, row) == "tunnel_row"
  local dc, dr = alongRow and 1 or 0, alongRow and 0 or 1
  local function joins(c, r)
    local p = farm.plotAt(c, r)
    return p and p.cover == farm.plotAt(col, row).cover and (yard.tunnelShape(c, r) == "tunnel_row") == alongRow
  end
  local near, far = joins(col + dc, row + dr), joins(col - dc, row - dr)
  return near and (far and "middle" or "back") or (far and "front" or "alone"), alongRow
end

-- Bake all decorations into a single sheet before stills starts recording.
-- A separate canvas per shape would break the batch on every colour change.
local sheet, quads, sheetRes, shared
local function bakeDecor(res)
  local g = love.graphics
  local paints = require("data.paints")
  local names = {"stoneStep", "edgeRow", "edgeColumn", "birdhouse"}
  local w, h = 40 * res, 50 * res
  local width = 2 * w
  local canvas = g.newCanvas(width, math.ceil((#names + #paints.order)/2) * h)
  quads = {}
  g.push("all")
  g.setCanvas(canvas)
  g.setShader()
  g.setScissor()
  g.clear(0, 0, 0, 0)
  g.origin()
  g.scale(res)
  local function cell(index, name, tint)
    local x, y = (index-1)%2 * w, math.floor((index-1)/2) * h
    g.push()
    g.translate(x / res + 20, y / res + 34)
    local down = T * 2 / 3 - ON_TILE[name]
    g.setColor(1, 1, 1)
    -- the edging is painted along a row: mirrored, it runs down a column
    if not sprites.drawPainted("base.yard_things", name:find("^edge") and "edge" or name, 0, 0, down, name == "edgeColumn") then
      shapes[name](tint and paints.tins[tint].shades)
    elseif tint then
      g.setColor(require("data.palette").get(paints.tins[tint].shades[1]))
      sprites.drawPainted("base.yard_things", "birdhouse_walls", 0, 0, down)
    end
    g.pop()
    quads[tint or name] = {x, y}
  end
  for i, name in ipairs(names) do cell(i, name) end
  for i, tin in ipairs(paints.order) do cell(#names + i, "birdhouse", tin) end
  g.pop()

  -- Like the fence atlas, use ordinary alpha for stills.sprite.
  local pixels = canvas:newImageData()
  pixels:mapPixel(function(_, _, r, green, b, a)
    if a > 0 then return r/a, green/a, b/a, a end
    return 0, 0, 0, 0
  end)
  local image, ox, oy = sprites.shareDecor(pixels)
  shared = image ~= nil
  sheet = image or g.newImage(pixels)
  if not shared then sheet:setFilter("linear", "linear") end
  for key, pos in pairs(quads) do
    quads[key] = g.newQuad((ox or 0)+pos[1], (oy or 0)+pos[2], w, h, sheet:getDimensions())
  end
  sheetRes = res
  pixels:release()
  canvas:release()
end

-- still = true: the things that stay put; false: hens, tunnels that turn
-- see-through, and what Thea is about to set down (these change every frame)
function yard.draw(add, box, bake, vis, liftOf, placing, target, still, res)
  if not shapes then makeShapes(box) end
  -- behind = sorted at the tile's back corner, so a crop on it is drawn on top
  -- (front = sorted at the front corner, so the crop and Thea show through it)
  local function put(name, col, row, behind, front, colour, flip)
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
      -- glass and plastic (data/painted.lua "base.covers"; the anchor is the tile's middle)
      if COVERS[name] then
        love.graphics.setColor(1, 1, 1)
        local snow = require("src.day").season().key == "winter" and "_winter" or ""
        if sprites.drawPainted("base.covers", COVERS[name] .. snow, 0, 0, T / 3, flip) then love.graphics.pop() return end
      end
      if KEPT[name] then
        love.graphics.setColor(1, 1, 1)
        if sprites.drawPainted("base.farm_more", name, 0, 0, T / 3 + KEPT[name]) then love.graphics.pop() return end
      end
      if FINDS[name] then
        love.graphics.setColor(1, 1, 1)
        if sprites.drawPainted("base.farm_finds", name, 0, 0, T / 3 + FINDS[name]) then love.graphics.pop() return end
      end
      if ON_TILE[name] then
        love.graphics.setColor(1, 1, 1)
        if sprites.drawPainted("base.yard_things", name, 0, 0, T * 2 / 3 - ON_TILE[name]) then love.graphics.pop() return end
      end
      if not (PAINTED[name] and furniture.outdoor(name, 0, T / 3)) then
        local key, draw = "yard:"..name, shapes[name] or name == "family_cellar" and shapes.cellar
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
    if id == "base.tunnel" or id == "base.insect_net" then
      local piece, flip = yard.tunnelPiece(col, row)
      put((id == "base.tunnel" and "tunnel_" or "net_") .. piece, col, row, false, true, nil, flip)
    else put("cold_frame_mended", col, row, false, true) end
  end
  local function drawStill()
    for _, c in ipairs(clutter.list) do
      if not farm.cleared[c.id] then put(c.def.kind, c.col, c.row) end
    end
    for _, rep in ipairs(map.repairs) do
      if rep.kind == "pump" or rep.kind == "cold_frame" then
        put(rep.kind .. (map.isMended(rep.id) and "_mended" or "_broken"), rep.tiles[1][1],
          map.regions.farm.first + rep.tiles[1][2] - 1, rep.kind == "cold_frame" and not map.isMended(rep.id),
          rep.kind == "cold_frame" and map.isMended(rep.id),
          rep.kind == "pump" and map.isMended(rep.id) and farm.paintOf(rep.id))
      end
    end
    for _, p in ipairs(farm.covers) do putCover(p.cover, p.col, p.row) end
  end

  local coop = require("src.hens").coop
  if still then
    local litter = require("src.ground_litter")
    local size = litter.stage()
    for _,t in ipairs(farm.leaves) do
      if litter.open(farm,t.col,t.row) then put("leaves",t.col,t.row,true) end
    end
    if size>0 then
      local name="puddle"..size
      shapes[name]=shapes[name] or function()
        local w=size*3
        box(12-w,13-w,12+w,11+w,0.5,0,"lake","lake","lake")
        box(12-w,12,12,14,0.5,0.5,"lake_light","lake","lake")
      end
      for _,t in ipairs(farm.puddles) do
        if litter.open(farm,t.col,t.row) then put(name,t.col,t.row,true) end
      end
    end
  end
  if (still and #farm.decor > 0) or (not still and target.setDecor and target.label) then
    local decor = require("src.decor")
    if sheetRes ~= res or (shared and sheet ~= sprites.sharedSheet()) then bakeDecor(res) end
    local texture = sheet
    local function putDecor(p)
      local sx, sy = iso.point((p.col - 1) * T, (p.row - 1) * T)
      if sx < vis.x0 or sx > vis.x1 or sy + 8 < vis.y0 or sy + 8 > vis.y1 then return end
      local quad = quads[p.tint] or quads[decor.shape(farm, p)]
      local x = math.floor(sx + 0.5) - 20
      local y = math.floor(sy - liftOf(p.col, p.row) + 0.5) - 34
      local behind = p.decor == "base.birdhouse" and 0 or 6
      add((p.col - 0.5)*T - behind, (p.row - 0.5)*T - behind, function()
        love.graphics.setColor(1, 1, 1)
        stills.sprite(texture, quad, x, y, 0, 1/res, 1/res)
      end)
    end
    if still then
      for _, p in ipairs(farm.decor) do putDecor(p) end
    else
      putDecor({decor=placing, col=target.col, row=target.row})
    end
  end
  local h=farm.toadHouse
  if still and h then
    put("toadHouse",h.col,h.row)
  elseif not still and h and h.occupied and require("src.day").isNight() then
    put("toad",h.col,h.row,false,true)
  elseif not still and target.setToadHouse and target.label then
    put("toadHouse",target.col,target.row)
  end
  if still and farm.finds then                -- the stones and the brambles (data/farm_finds.lua)
    require("src.keepsakes").draw(farm, put)
    local finds, words = require("src.farm_finds"), require("data.farm_finds")
    local top = map.regions.farm.first - 1
    for i, s in ipairs(words.stones.spots) do
      put("stone_" .. i, s[1], top + s[2])
      if finds.flowers(farm) then put("posy", s[1], top + s[2], false, true) end
    end
    for _, t in ipairs(words.tins) do
      if finds.tinAt(farm, t.spot[1], top + t.spot[2]) then put("seed_tin", t.spot[1], top + t.spot[2]) end
    end
    if not farm.finds.open then put("brambles", words.cellar.spot[1], top + words.cellar.spot[2]) end
  end
  if still and farm.cellar then
    -- (Mum's is the old stone one, dug into its mound)
    put(farm.cellar.family and "family_cellar" or "cellar", farm.cellar.col, farm.cellar.row)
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
  -- the walk-in poly tunnels. One painting (art_raw/buildings/poly_tunnel) is
  -- shown in upright strips, one for each tile along the two sides that face
  -- us, so Thea is sorted properly beside it. alpha = how solid the plastic is;
  -- as it fades, the bare hoops show instead.
  local function putPoly(t, alpha)
    local world = require("src.world_draw")
    local lift = liftOf(t.col, t.row)
    local x0, y0 = (t.col - 1) * T, (t.row - 1) * T
    local x1, y1 = x0 + t.w * T, y0 + t.h * T
    local left, right = iso.point(x0, y1), iso.point(x1, y0)
    local _, top = iso.point(x0, y0)
    local _, bottom = iso.point(x1, y1)
    if right < vis.x0 - 20 or left > vis.x1 + 20 or bottom < vis.y0 - 20 or top - 60 > vis.y1 + 20 then return end
    -- strip i of n between a and b across the picture (the end ones reach to its edges)
    local function strip(i, n, first, wx, wy)
      add(wx, wy, function()
        for _, look in ipairs(alpha < 1 and { "poly_tunnel_frame", "poly_tunnel" } or { "poly_tunnel" }) do
          local see = look == "poly_tunnel" and alpha or (1 - alpha) * 0.6
          local image, place, base = world.placeBuildingArt(look, false, x0, y0, x1, y1)
          if image and see > 0 then
            local w, h = image:getDimensions()
            local a, b = first and base[1] or base[3], first and base[3] or base[5]
            local from, to = a + (b - a) * (i - 1) / n, a + (b - a) * i / n
            if first and i == 1 then from = 0 end
            if not first and i == n then to = w end
            polyQuad = polyQuad or love.graphics.newQuad(0, 0, 1, 1, w, h)
            polyQuad:setViewport(from, 0, to - from, h, w, h)
            love.graphics.push()
            love.graphics.translate(0, -math.floor(lift + 0.5))
            love.graphics.applyTransform(place)
            love.graphics.setColor(1, 1, 1, see)
            love.graphics.draw(image, polyQuad, from, 0)
            love.graphics.pop()
          end
        end
        love.graphics.setColor(1, 1, 1)
      end)
    end
    for i = 1, t.w do strip(i, t.w, true, x0 + (i - 0.5) * T, y1 - 1) end
    for i = 1, t.h do strip(i, t.h, false, x1 - 1, y1 - (i - 0.5) * T) end
  end
  local liftoff = require("src.liftoff")
  liftoff.roofs = require("src.workshop").roofs()
  for _, t in ipairs(farm.polyTunnels) do
    putPoly(t, liftoff.roofAlpha(t))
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
