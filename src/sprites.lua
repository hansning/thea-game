-- src/sprites.lua: loads the sprite sheets once and cuts them into frames.
-- A "sheet" is one PNG holding many frames side by side. A "quad" is LÖVE's
-- word for a rectangle cut out of a sheet. The sheets are made by
-- tools/make_sprites.py (or you can paint over them in any pixel-art app).

local sprites = {}

local TILE = 24

-- Order of the tiles in assets/sprites/tiles.png, left to right.
local TILE_NAMES = {
  "grass_1", "grass_2", "grass_flower", "path", "plot",
  "fence_h", "fence_v", "fence_tl", "fence_tr", "fence_bl", "fence_br",
  "fence_end_up", "fence_end_down", "soil_hard", "soil_loose", "plot_wet",
  "fallow", "fallow_2", "mowed", "floor", "wall",
}

-- Cut a sheet into a grid of quads: quads[row][col]
local function cut(image, w, h)
  local quads = {}
  local iw, ih = image:getDimensions()
  for row = 1, ih / h do
    quads[row] = {}
    for col = 1, iw / w do
      quads[row][col] = love.graphics.newQuad((col - 1) * w, (row - 1) * h, w, h, iw, ih)
    end
  end
  return quads
end

-- Tufts of tall grass that sway and bend as Thea walks through
-- (src/world_draw.lua). They're painted here, blade by blade, in palette
-- colours: a stand-in until ChatGPT paints proper ones (docs/AI_HANDOFF.md).
-- Three tufts side by side, each 24x24, base at the bottom middle.
sprites.TUFT_W, sprites.TUFT_H = 24, 24
function sprites.makeGrassTufts()
  local palette = require("data.palette")
  local W, H = sprites.TUFT_W, sprites.TUFT_H
  local data = love.image.newImageData(W * 3, H)
  local colours = { "grass_dark", "leaf", "grass", "grass_light", "wheat" }
  local rng = love.math.newRandomGenerator(7)      -- the same tufts every time
  for t = 0, 2 do
    for b = 1, 14 do
      local c = { palette.get(colours[rng:random(1, b > 11 and 5 or 4)]) }
      local x0 = t * W + 4 + rng:random(0, W - 9)   -- where the blade grows from
      local tall = rng:random(11, H - 2)
      local lean = (rng:random() - 0.5) * 0.7      -- how much it leans sideways
      for h = 0, tall do
        local x = math.floor(x0 + lean * h + 0.5)
        local y = H - 1 - h
        if x >= t * W and x < (t + 1) * W then data:setPixel(x, y, c[1], c[2], c[3], 1) end
      end
      -- a seed head on some blades
      if b % 4 == 0 then
        local x = math.floor(x0 + lean * tall + 0.5)
        local w = { palette.get("wheat_light") }
        for y = H - 1 - tall, H - tall + 1 do
          if x >= t * W and x < (t + 1) * W and y >= 0 then data:setPixel(x, y, w[1], w[2], w[3], 1) end
        end
      end
    end
  end
  sprites.tuftImage = love.graphics.newImage(data)
  sprites.tuftImage:setFilter("nearest", "nearest")
  sprites.tufts = {}
  for t = 1, 3 do sprites.tufts[t] = love.graphics.newQuad((t - 1) * W, 0, W, H, W * 3, H) end
end

-- A soft puff of mist for the fog of war on the area map (src/overworld.lua):
-- white, a small billow, see-through at its edges, tinted with a palette colour when drawn.
-- Made once here, so it costs nothing to load.
sprites.MIST_W, sprites.MIST_H = 64, 32
function sprites.makeMist()
  local W, H = sprites.MIST_W, sprites.MIST_H
  local data = love.image.newImageData(W, H)
  for y = 0, H - 1 do
    for x = 0, W - 1 do
      -- a few soft round lobes side by side, so it's a billow and not an oval
      local clear = 1
      for _, l in ipairs({ { 20, 19, 17, 11 }, { 33, 14, 18, 13 }, { 46, 19, 16, 10 }, { 33, 21, 28, 9 } }) do
        local dx, dy = (x + 0.5 - l[1]) / l[3], (y + 0.5 - l[2]) / l[4]
        local a = math.max(0, 1 - dx * dx - dy * dy)
        clear = clear * (1 - a * a * 0.8)
      end
      data:setPixel(x, y, 1, 1, 1, 1 - clear)
    end
  end
  sprites.mistImage = love.graphics.newImage(data)
  sprites.mistImage:setFilter("linear", "linear")
end

function sprites.load()
  sprites.tilesImage = love.graphics.newImage("assets/sprites/tiles.png")
  sprites.theaImage = love.graphics.newImage("assets/sprites/thea.png")
  sprites.raccoonImage = love.graphics.newImage("assets/sprites/raccoon.png")
  sprites.carrotImage = love.graphics.newImage("assets/sprites/carrot.png")
  sprites.wellImage = love.graphics.newImage("assets/sprites/well.png")
  sprites.toolsImage = love.graphics.newImage("assets/sprites/tools.png")
  sprites.houseImage = love.graphics.newImage("assets/sprites/house.png")
  sprites.houseIsoImage = love.graphics.newImage("assets/sprites/house_iso.png")
  -- the painted farmhouse (data/farmhouse.lua outside.painted), when there is one
  local paintedHouse = require("data.farmhouse").outside.painted
  if paintedHouse and love.filesystem.getInfo(paintedHouse.file) then
    sprites.farmhousePainted = love.graphics.newImage(paintedHouse.file)
    sprites.farmhousePainted:setFilter("linear", "linear")
    -- its porch railing on its own, drawn over Thea when she's on the porch
    -- and its porch floor, railings and steps on their own (tools/cut_porch.py),
    -- which stay while the rest of the house fades for the roof lift-off
    local porch = paintedHouse.file:gsub("%.png$", "_porch.png")
    if love.filesystem.getInfo(porch) then
      sprites.farmhousePaintedPorch = love.graphics.newImage(porch)
      sprites.farmhousePaintedPorch:setFilter("linear", "linear")
    end
    local rail = paintedHouse.file:gsub("%.png$", "_rail.png")
    if love.filesystem.getInfo(rail) then
      sprites.farmhousePaintedRail = love.graphics.newImage(rail)
      sprites.farmhousePaintedRail:setFilter("linear", "linear")
    end
  end
  sprites.bedImage = love.graphics.newImage("assets/sprites/bed.png")
  sprites.tableImage = love.graphics.newImage("assets/sprites/table.png")
  sprites.stoveImage = love.graphics.newImage("assets/sprites/stove.png")
  sprites.itemsImage = love.graphics.newImage("assets/sprites/items.png")
  sprites.beeHotelImage = love.graphics.newImage("assets/sprites/bee_hotel.png")
  sprites.insectsImage = love.graphics.newImage("assets/sprites/insects.png")
  sprites.treesImage = love.graphics.newImage("assets/sprites/trees.png")
  sprites.critterImage = love.graphics.newImage("assets/sprites/critters.png")
  sprites.cropsImage = love.graphics.newImage("assets/sprites/crops.png")
  sprites.vineImage = love.graphics.newImage("assets/sprites/crops_vine.png")   -- a squash vine tile
  sprites.meadowImage = love.graphics.newImage("assets/sprites/meadow_plants.png")
  sprites.makeGrassTufts()
  sprites.makeMist()
  -- the watercolour paper finish (src/paper.lua; made by tools/make_paper.py)
  sprites.paperImage = love.graphics.newImage("assets/sprites/paper.png")
  sprites.paperImage:setWrap("repeat", "repeat")
  sprites.paperImage:setFilter("linear", "linear")
  sprites.paperEdgeImage = love.graphics.newImage("assets/sprites/paper_edge.png")
  sprites.paperEdgeImage:setFilter("linear", "linear")
  -- scrabling's isometric ground tiles (a free pack; see CREDITS.md)
  sprites.isoTilesImage = love.graphics.newImage("assets/thirdparty/scrabling/tiles/isometric_tiles.png")
  -- Gemini's painted ground, laid out like scrabling's sheet at 2x (64x64 cells;
  -- tools/make_painted_ground.py). The farm and village use it when painted
  -- art is on; the area map keeps scrabling's.
  local PAINTED_GROUND = "assets/sprites/painted/ground.png"
  if require("data.painted").on and love.filesystem.getInfo(PAINTED_GROUND) then
    sprites.groundImage = love.graphics.newImage(PAINTED_GROUND)
    sprites.groundImage:setFilter("linear", "linear")
  end
  -- The same painted ground with soft edges (92x64 cells, the diamond in the
  -- middle fading out past its edges), so tiles blend into each other.
  -- groundSoftCells[n] = true for each cell that has a painting.
  local SOFT_GROUND = "assets/sprites/painted/ground_soft.png"
  sprites.groundSoftCells = {}
  if sprites.groundImage and love.filesystem.getInfo(SOFT_GROUND) then
    local data = love.image.newImageData(SOFT_GROUND)
    sprites.groundSoftImage = love.graphics.newImage(data)
    sprites.groundSoftImage:setFilter("linear", "linear")
    for n = 0, 11 * (data:getHeight() / 64) - 1 do
      local _, _, _, a = data:getPixel((n % 11) * 92 + 46, math.floor(n / 11) * 64 + 32)
      if a > 0.5 then sprites.groundSoftCells[n] = true end
    end
  end

  -- One painting across many tiles (data/painted.lua groundWorld): pictures
  -- that repeat, so they wrap ("repeat") instead of stopping at their edge.
  -- groundWorld[n] = { image = ..., tiles = ... } for each ground cell n.
  sprites.groundWorld = {}
  if sprites.groundSoftImage then
    local defs, byFile = require("data.painted"), {}
    local function load(n, def, into)
      local path = "assets/sprites/painted/ground_world/" .. def.file .. ".png"
      if not byFile[def.file] and love.filesystem.getInfo(path) then
        local img = love.graphics.newImage(path)
        img:setFilter("linear", "linear")
        img:setWrap("repeat", "repeat")
        byFile[def.file] = img
      end
      if byFile[def.file] then into[n] = { image = byFile[def.file], tiles = def.tiles } end
    end
    for n, def in pairs(defs.groundWorld or {}) do load(n, def, sprites.groundWorld) end
    -- and the same cells under snow, for winter
    sprites.groundWinter = {}
    for n, def in pairs(defs.groundWinter or {}) do load(n, def, sprites.groundWinter) end
    -- the same pictures by name ("short_grass"), for the area map
    sprites.groundWorldByFile = {}
    for n, def in pairs(defs.groundWorld or {}) do
      if byFile[def.file] then sprites.groundWorldByFile[def.file] = sprites.groundWorld[n] end
    end
    local wash = defs.groundWash
    local washPath = wash and "assets/sprites/painted/" .. wash.file
    if washPath and love.filesystem.getInfo(washPath) then
      sprites.groundWash = love.graphics.newImage(washPath)
      sprites.groundWash:setFilter("linear", "linear")
      sprites.groundWash:setWrap("repeat", "repeat")
      sprites.groundWashTiles = wash.washTiles
    end
  end

  local tileQuads = cut(sprites.tilesImage, TILE, TILE)[1]
  sprites.tiles = {}
  for i, name in ipairs(TILE_NAMES) do sprites.tiles[name] = tileQuads[i] end

  -- Thea: rows are directions, columns are stand / step A / step B / crouch / reach
  local t = cut(sprites.theaImage, 24, 48)
  sprites.thea = { down = t[1], left = t[2], right = t[3], up = t[4] }

  sprites.raccoon = cut(sprites.raccoonImage, 24, 24)[1]   -- walk A, walk B, eating
  sprites.carrot = cut(sprites.carrotImage, 24, 24)[1]     -- stages 1, 2, 3
  sprites.crops = cut(sprites.cropsImage, 24, 24)          -- [crop row][stage], see data/crops.lua
  -- native meadow plants (ChatGPT's): [plant][season] - milkweed, black-eyed Susan,
  -- wild bergamot, goldenrod, New England aster, little bluestem; spring to winter
  sprites.meadow = cut(sprites.meadowImage, 24, 24)
  -- broadfork, rake, seeds, can, broom, scythe, mulch, wood, stone, fibre, bee hotel, big can
  sprites.tools = cut(sprites.toolsImage, 16, 16)[1]
  sprites.items = cut(sprites.itemsImage, 24, 24)[1]       -- branch, stone, mulch (on a plot)
  -- foraged food, sap and syrup (tools/make_forage_icons.py): icons 101 and up
  sprites.forageImage = love.graphics.newImage("assets/sprites/forage_icons.png")
  sprites.forageImage:setFilter("linear", "linear")
  sprites.forage = cut(sprites.forageImage, 32, 32)[1]
  -- maple in spring, summer, autumn, winter; then the white pine
  sprites.trees = cut(sprites.treesImage, 48, 72)[1]
  -- ChatGPT's 20 native trees: [species row][season] (data/tree_art.lua)
  sprites.nativeTreesImage = love.graphics.newImage("assets/sprites/native_trees.png")
  sprites.nativeTrees = cut(sprites.nativeTreesImage, 48, 72)
  sprites.insects = cut(sprites.insectsImage, 8, 8)[1]
  -- animals with their own two-way sheet (front row, back row), by file name
  sprites.sheets = {}
  for _, def in pairs(require("data.animals")) do
    if def.sheet and not sprites.sheets[def.sheet] then
      local image = love.graphics.newImage(def.sheet)
      sprites.sheets[def.sheet] = { image = image, rows = cut(image, 24, 24) }
    end
  end
  -- barn cat, cottontail, red fox: each a row of walk A, walk B, resting
  sprites.critters = {}
  for _, row in ipairs(cut(sprites.critterImage, 24, 24)) do
    for _, q in ipairs(row) do table.insert(sprites.critters, q) end
  end     -- bee A/B, monarch A/B, firefly on/off
  sprites.loadPainted()
end

-- ------------------------------------------------------------------
-- Painted sprites (data/painted.lua, docs/ART_GUIDE.md section 10).
-- Only loaded when data/painted.lua says on = true; a sheet whose file
-- isn't there yet is skipped, and the game keeps the old picture.

local painted = require("data.painted")
local stills = require("src.stills")     -- (lets a drawing be kept: see there)
local iso = require("src.iso")
-- true while Thea is drawn: she's already placed on a canvas pixel
-- (iso.standSmooth), so her pictures aren't rounded again
sprites.exact = false
local PAINTED_DIR = "assets/sprites/painted/"
sprites.painted = {}   -- by sheet ID: { image, quads = [row][col], def }

-- A sheet that's only read from its file the first time something asks for its
-- picture. The heroes' outfits: 39 sheets, and one or two in use.
-- (def.size = the whole picture's width and height, so it can be cut before it's read.)
local function lazySheet(def, path)
  local size = { getDimensions = function() return def.size[1], def.size[2] end }
  return setmetatable({ def = def, quads = cut(size, def.frame[1], def.frame[2]) }, {
    __index = function(sheet, key)
      if key ~= "image" then return nil end
      local image = love.graphics.newImage(path)
      image:setFilter("linear", "linear")
      sheet.image = image
      return image
    end })
end

function sprites.loadPainted()
  sprites.painted = {}
  if not painted.on then
    require("src.garden_marks").load(sprites)
    return
  end
  for id, def in pairs(painted.sheets) do
    local path = PAINTED_DIR .. def.file
    if def.lazy then
      if love.filesystem.getInfo(path) then sprites.painted[id] = lazySheet(def, path) end
    elseif love.filesystem.getInfo(path) then
      local image = love.graphics.newImage(path)
      image:setFilter("linear", "linear")   -- painted art is smoothed, not crisp pixels
      local iw, ih = image:getDimensions()
      local fw, fh = def.frame[1], def.frame[2]
      -- Grand sheets may use smaller squares than the 96 px maximum.
      if def.companionLook == "grand" and iw%3==0 and iw/3==ih/2 and iw/3<=fw then
        fw, fh = iw/3, ih/2
        def = {file=def.file, frame={fw,fh}, anchor={fw/2,fh-2},
          poses=def.poses, companionLook=def.companionLook}
      end
      if def.companionLook and (iw~=3*fw or ih~=2*fh) then
        print("Skipping "..def.file.." (expected three columns and two rows)")
      elseif iw % fw ~= 0 or ih % fh ~= 0 then
        -- a sheet that doesn't divide into whole frames would cut badly: skip it
        print("painted sheet " .. def.file .. " is " .. iw .. "x" .. ih
          .. ", not a grid of " .. fw .. "x" .. fh .. " frames: skipped")
      else
        sprites.painted[id] = { image = image, quads = cut(image, fw, fh), def = def }
      end
    end
  end
  require("src.garden_marks").load(sprites)
  sprites.makeShared()
  -- Gemini's rail fence: one span, drawn many times (data/painted.lua fenceSpan)
  local span = painted.fenceSpan and PAINTED_DIR .. painted.fenceSpan.file
  if span and love.filesystem.getInfo(span) then
    sprites.fenceSpan = love.graphics.newImage(span)
    sprites.fenceSpan:setFilter("linear", "linear")
  end
  -- Gemini's painted buildings (data/building_art.lua): one picture each,
  -- loaded the first time it's drawn (sprites.building), not here: with a
  -- picture per season there are too many to keep all in video memory.
  sprites.buildings = {}
  for name, def in pairs(require("data.building_art")) do
    if love.filesystem.getInfo(PAINTED_DIR .. def.file) then
      sprites.buildings[name] = { def = def }
    end
  end
  -- painted farm structures (data/structure_art.lua): the garden shed,
  -- a fallen fence span and the dock, each broken and mended
  sprites.structures = {}
  for name, def in pairs(require("data.structure_art")) do
    local path = PAINTED_DIR .. def.file
    if love.filesystem.getInfo(path) then
      local image = love.graphics.newImage(path)
      image:setFilter("linear", "linear")
      sprites.structures[name] = { image = image, def = def }
    end
  end
end

-- The shared picture (data/painted.lua "shared"): copy the listed sheets
-- into one picture and point their quads at it. Sheets that are missing or
-- don't fit keep their own picture, so nothing breaks; it's only slower.
local sharedData, sharedImage, sharedUsers
-- Free space between the shrubs and the reeds in the farm sheet. Check
-- actual sheet sizes at load time so larger replacement art is safe.
local decorSlot
local function reserve(x, y, w, h)
  if x < 864 and x+w > 672 and y < 976 and y+h > 576 then decorSlot = false end
end
local function rebuildShared()
  local old = sharedImage
  sharedImage = love.graphics.newImage(sharedData)
  sharedImage:setFilter("linear", "linear")
  for _, sheet in ipairs(sharedUsers) do sheet.image = sharedImage end
  if old then old:release() end
end

-- Keep the original pose indices and depth order. Only the texture and
-- the origin within each cropped rectangle change, including when flipped.
local function shareCovers(def)
  local sheet = sprites.painted["base.covers"]
  if not (sheet and def.covers) then return end
  local data = love.image.newImageData(PAINTED_DIR .. sheet.def.file)
  local w,h = data:getDimensions()
  if w ~= 460 or h ~= 432 then return end
  sheet.trim = {}
  for _,strip in ipairs(def.covers) do
    local col,row,n,x,y,dx,dy,left,width = unpack(strip)
    for i=0,n-1 do
      local u,v = x+i*dx, y+i*dy
      sharedData:paste(data,u,v,(col-1)*92+left,(row+i-1)*108+32,width,76)
      local quad = love.graphics.newQuad(u,v,width,76,def.w,def.h)
      sheet.quads[row+i][col] = quad
      sheet.trim[quad] = {left,32}
    end
  end
  sheet.image:release()
  sharedUsers[#sharedUsers+1] = sheet
end

function sprites.makeShared()
  local def = painted.shared
  sharedData, sharedImage, sharedUsers = nil, nil, {}
  if not def then return end
  local allW, allH = def.w, def.h
  decorSlot = allW >= 864 and allH >= 976
  if def.spare then reserve(unpack(def.spare)) end
  sharedData = love.image.newImageData(allW, allH)
  for _, entry in ipairs(def.sheets) do
    local id, x, y = entry[1], entry[2], entry[3]
    local sheet = sprites.painted[id]
    if sheet then
      local data = sheet.data or love.image.newImageData(PAINTED_DIR .. sheet.def.file)
      local w, h = data:getDimensions()
      if x + w <= allW and y + h <= allH then
        reserve(x, y, w, h)
        sharedData:paste(data, x, y, 0, 0, w, h)
        sheet.at = { x, y }
        sheet.image:release()
        -- the same frames, cut from where the sheet now sits
        local fw, fh = sheet.def.frame[1], sheet.def.frame[2]
        for row = 1, h / fh do
          for col = 1, w / fw do
            sheet.quads[row][col] = love.graphics.newQuad(x + (col - 1) * fw, y + (row - 1) * fh, fw, fh, allW, allH)
          end
        end
        sharedUsers[#sharedUsers + 1] = sheet
      else
        print("shared picture: " .. id .. " doesn't fit at " .. x .. "," .. y)
      end
    end
  end
  shareCovers(def)
  rebuildShared()
end

-- Upload only these pixels. Keep the CPU copy in sync for fence rebuilds.
function sprites.sharedSheet() return sharedImage end
function sprites.shareDecor(data)
  if not (sharedData and decorSlot) then return end
  local w, h = data:getDimensions()
  if w > 192 or h > 400 then return end
  sharedData:paste(data, 672, 576, 0, 0, w, h)
  sharedImage:replacePixels(data, 1, 1, 672, 576)
  return sharedImage, 672, 576
end

-- The trees, shrubs and meadow plants for this part of the year (day.look()).
-- A look's pictures are laid out exactly like the sheet they replace, and are
-- copied over it, so the year takes no more video memory than one season did.
-- Costs nothing until the look changes.
local lookNow
function sprites.seasonLook(look)
  if look == lookNow then return end
  lookNow = look
  for id, files in pairs(painted.looks or {}) do
    local sheet = sprites.painted[id]
    local file = sheet and (files[look] or sheet.def.file)
    if file and file ~= (sheet.shows or sheet.def.file) and love.filesystem.getInfo(PAINTED_DIR .. file) then
      local data = love.image.newImageData(PAINTED_DIR .. file)
      if sheet.at then
        sharedData:paste(data, sheet.at[1], sheet.at[2], 0, 0, data:getDimensions())
        sharedImage:replacePixels(data, 1, 1, sheet.at[1], sheet.at[2])
      else
        sheet.image:replacePixels(data)
      end
      sheet.shows = file
    end
  end
end

-- Put a picture made while playing (world_draw's fence pictures) into the
-- shared picture's spare room. Returns the shared picture and where the
-- picture went (x, y), or nil if it doesn't fit (then keep your own).
function sprites.shareSpare(data)
  local spare = painted.shared and painted.shared.spare
  if not (sharedData and spare) then return nil end
  local w, h = data:getDimensions()
  if w > spare[3] or h > spare[4] then return nil end
  sharedData:paste(data, spare[1], spare[2], 0, 0, w, h)
  rebuildShared()
  return sharedImage, spare[1], spare[2]
end

-- The clothes the hero has on: one painted sheet, "base.worn", made by laying
-- pieces over each other (src/wardrobe.lua). Made once when something is put on,
-- never per frame, so it costs no more to draw than a painting.
--   lookId  the painted outfit (data/painted.lua) whose poses and hands it has
--   layers  a list from the bottom up: { file = in assets/sprites/painted/,
--           with, outfit = its colours (wardrobe.colour),
--           tall = its pictures have HAT_ROOM more pixels at the top (hats),
--           cut = see-through where what's under it goes away (hair under a hat) }
local HAT_ROOM = 16                   -- (TALL in tools/fit_hats.py)

-- The same sheet with room for a hat over every picture
local function withHatRoom(def)
  local new = {}
  for k, v in pairs(def) do new[k] = v end
  new.frame = { def.frame[1], def.frame[2] + HAT_ROOM }
  new.anchor = { def.anchor[1], def.anchor[2] + HAT_ROOM }
  new.size = { def.size[1], def.size[2] / def.frame[2] * new.frame[2] }
  new.hands = {}
  for r, row in ipairs(def.hands) do
    new.hands[r] = {}
    for c, hand in pairs(row) do new.hands[r][c] = { hand[1], hand[2] + HAT_ROOM, front = hand.front } end
  end
  return new
end

--   colour, breathe  wardrobe.colour and wardrobe.breathe
function sprites.wear(lookId, layers, colour, breathe)
  local second = require("src.second_step")
  local plain = second.describe(painted.sheets[lookId])      -- (with rows for the steps we make)
  local def, tall = plain, layers[#layers].tall         -- (the hat is always on top)
  if tall then def = withHatRoom(plain) end
  local w, h = def.size[1], def.size[2]
  local fw, high, room = def.frame[1], def.frame[2], def.frame[2] - plain.frame[2]
  -- First the pictures, in their colours; and the box round each pose, so the last part below only looks there
  local images, boxes, columns = {}, {}, math.floor(w / fw)
  for n, layer in ipairs(layers) do
    local data = love.image.newImageData(PAINTED_DIR .. layer.file)
    breathe()
    local art = not layer.cut and require("data.hero_art")[layer.file]
    local places = {}
    for i, box in ipairs(art and art.cells or {}) do
      if box then
        local col, row = (i - 1) % columns, math.floor((i - 1) / columns)
        places[#places + 1] = { col * fw + box[1], row * (layer.tall and high or plain.frame[2]) + box[2], box[3], box[4] }
        local spot = layer.spots and layer.spots[row + 1][col + 1] or { 0, 0 }
        local x0, y0 = math.max(0, box[1] + spot[1]), math.max(0, box[2] + spot[2] + (layer.tall and 0 or room))
        local x1, y1 = math.min(fw, box[1] + spot[1] + box[3]), math.min(high, box[2] + spot[2] + (layer.tall and 0 or room) + box[4])
        local b = boxes[i]
        boxes[i] = b and { math.min(b[1], x0), math.min(b[2], y0), math.max(b[3], x1), math.max(b[4], y1) } or { x0, y0, x1, y1 }
      end
    end
    if art then colour(data, layer, art, "assets/sprites/masks/" .. layer.file, places) end
    images[n] = love.graphics.newImage(data)
    breathe()
  end
  -- then lay them over each other
  local canvas = love.graphics.newCanvas(w, h, { dpiscale = 1 })
  love.graphics.push("all")
  love.graphics.reset()
  love.graphics.setCanvas(canvas)
  love.graphics.clear(0, 0, 0, 0)
  for n, layer in ipairs(layers) do
    local image = images[n]
    if layer.cut then love.graphics.setBlendMode("multiply", "premultiplied") end
    if layer.spots then                                 -- hair and hats go where this outfit's head is
      local fw, fh = plain.frame[1], (layer.tall and def or plain).frame[2]
      local iw, ih, down = image:getWidth(), image:getHeight(), tall and not layer.tall and HAT_ROOM or 0
      for row = 0, ih / fh - 1 do
        for col = 0, iw / fw - 1 do
          local spot = layer.spots[row + 1][col + 1] or { 0, 0 }
          love.graphics.draw(image, love.graphics.newQuad(col * fw, row * fh, fw, fh, iw, ih),
            col * fw + spot[1], row * def.frame[2] + down + spot[2])
        end
      end
    elseif tall and not layer.tall then                 -- each row a bit further down
      local iw, fh = image:getWidth(), plain.frame[2]
      for row = 0, image:getHeight() / fh - 1 do
        love.graphics.draw(image, love.graphics.newQuad(0, row * fh, iw, fh, iw, image:getHeight()),
          0, row * def.frame[2] + HAT_ROOM)
      end
    else
      love.graphics.draw(image)
    end
    love.graphics.setBlendMode("alpha")
    image:release()
  end
  love.graphics.setCanvas()
  love.graphics.pop()
  -- back to an ordinary picture. (On a canvas, colours are already multiplied by
  -- how see-through they are: undo that, or the soft edges would come out dark.)
  local data = canvas:newImageData()
  canvas:release()
  local rich = require("data.look").heroRichness or 1
  breathe()
  local function finish(_, _, r, g, b, a)
    if a < 0.06 then return 0, 0, 0, 0 end       -- (too faint to know its colour: it would smooth to white)
    if a < 1 then r, g, b = r / a, g / a, b / a end
    -- a little richer than the muted world: each colour a bit further from its own grey
    local grey = r * 0.3 + g * 0.59 + b * 0.11
    r, g, b = grey + (r - grey) * rich, grey + (g - grey) * rich, grey + (b - grey) * rich
    return math.max(0, math.min(1, r)), math.max(0, math.min(1, g)), math.max(0, math.min(1, b)), a
  end
  for i = 1, columns * 2 do
    local box = boxes[i]
    if box then
      data:mapPixel(finish, (i - 1) % columns * fw + box[1], math.floor((i - 1) / columns) * high + box[2], box[3] - box[1], box[4] - box[2])
      breathe()
    end
  end
  second.add(data, lookId:match("look_(%a+)_"), room, breathe)
  for _, layer in ipairs(layers) do
    if layer.file:find("_full_") then second.closeAnkles(data, room) end
  end
  breathe()
  second.swing(data, room, breathe)
  local image = love.graphics.newImage(data)
  image:setFilter("linear", "linear")
  local old = sprites.painted["base.worn"]
  if old then old.image:release() end
  sprites.painted["base.worn"] = { image = image, def = def,
    quads = old and old.def.frame[2] == def.frame[2] and old.quads or second.quads(cut(image, def.frame[1], def.frame[2])) }
end

-- Is this painted sheet ready to use? (Flag on and the file loaded.)
function sprites.hasPainted(id)
  return sprites.painted[id] ~= nil
end

-- Which frame of a pose shows at this time (in seconds), counting from 1.
-- Plain maths, no pictures, so tests/sim.lua can check it. Frames step at
-- the pose's fps; a pose with one frame (or no fps) stays still.
function sprites.poseFrame(pose, time)
  local n = #pose.frames
  if n == 1 or not pose.fps then return pose.frames[1] end
  return pose.frames[math.floor(time * pose.fps) % n + 1]
end

-- Draw a painted sprite with its anchor (the point on the ground) at the
-- world-canvas point (x, y). flip = true mirrors it left to right.
-- time = seconds since the pose started (so a walk starts on its first step).
-- Returns false if the sheet or pose isn't there, so the caller can draw
-- the old picture instead.
-- scale (optional) shrinks or grows it, e.g. the little trees on the area map
function sprites.drawPainted(id, poseName, time, x, y, flip, scale)
  local sheet = sprites.painted[id]
  local pose = sheet and sheet.def.poses[poseName]
  if not pose then return false end
  local quad = sheet.quads[pose.row] and sheet.quads[pose.row][sprites.poseFrame(pose, time)]
  if not quad then return false end
  local s = painted.scale * (scale or 1)
  -- positions are rounded to whole canvas pixels; the smoothing hides the rest
  if not sprites.exact then x, y = iso.snap(x), iso.snap(y) end
  local ax,ay = sheet.def.anchor[1],sheet.def.anchor[2]
  if sheet.trim then
    local trim = sheet.trim[quad]
    if not trim then return false end
    ax,ay = ax-trim[1],ay-trim[2]
  end
  stills.sprite(sheet.image, quad, x, y, 0, flip and -s or s, s, ax, ay)
  return true
end

-- A tool icon by its old tools.png number (data/tools.lua icon): the
-- painted one if there is one (data/painted.lua toolIcons), else the old
-- 16x16 picture. Returns image, quad and f: multiply the scale by f and
-- divide the origin by f, so callers keep sizes as if it were 16x16.
function sprites.toolIcon(n)
  local pose = painted.toolIcons and painted.toolIcons[n]
  pose = pose and require("src.farm_finds").look(pose)       -- (rusty until she cleans it)
  -- look in Gemini's tool icons first, then Claude's craft icons and push tools
  local sheet, p
  for _, id in ipairs({ "base.tool_icons", "base.dad_tools", "base.craft_icons", "base.push_tools", "base.goods_icons", "base.coop", "base.bakery_icons", "base.bag_icons" }) do
    local s = pose and sprites.painted[id]
    if s and s.def.poses[pose] then sheet, p = s, s.def.poses[pose]; break end
  end
  if p then
    return sheet.image, sheet.quads[p.row][p.frames[1]], 16 / sheet.def.frame[1]
  end
  -- 101 and up without a painting: the simple foraging icons (32x32, so half the scale)
  if type(n) == "string" then n = 8 end
  if n >= 101 and sprites.forage and sprites.forage[n - 100] then
    return sprites.forageImage, sprites.forage[n - 100], 0.5
  end
  return sprites.toolsImage, sprites.tools[n] or sprites.tools[8], 1      -- (8 = wood, for a new icon with no old picture)
end

-- Draw a tool icon like love.graphics.draw(toolsImage, tools[n], ...) would
function sprites.drawToolIcon(n, x, y, r, sx, sy, ox, oy)
  local egg = type(n)=="string" and require("data.breeds").eggs[n]
  if egg and not sprites.hasPainted("base.goods_icons") then
    local g,p = love.graphics, require("data.palette")
    g.push("all")
    g.translate(x,y)
    g.scale(sx or 1,sy or sx or 1)
    g.setColor(p.get("driftwood"))
    g.ellipse("fill",8,8,5.5,7)
    g.setColor(p.get(egg.colour))
    g.ellipse("fill",8,7.5,4.8,6)
    g.setColor(p.get("sand_light"))
    g.ellipse("fill",6,6,1,1.6)
    g.pop()
    return
  end
  local tin = type(n)=="string" and require("data.paints").tins[n]
  if tin and not sprites.hasPainted("base.bag_icons") then
    local g, palette = love.graphics, require("data.palette")
    g.push("all")
    g.translate(x,y)
    g.scale(sx or 1,sy or sx or 1)
    g.setColor(palette.get("bark"))
    g.rectangle("fill",2,3,12,11,2)
    g.setColor(palette.get(tin.shades[3]))
    g.rectangle("fill",2.5,3.5,11,10,2)
    g.setColor(palette.get(tin.shades[2]))
    g.rectangle("fill",3,4,8,9,2)
    g.setColor(palette.get("limestone"))
    g.ellipse("fill",8,3.5,6,2)
    g.setColor(palette.get(tin.shades[1]))
    g.ellipse("fill",8,3.5,4.8,1.3)
    g.setColor(palette.get("cream"))
    g.rectangle("fill",4,6,1,5,0.5)
    g.pop()
    return
  end
  local image, quad, f = sprites.toolIcon(n)
  sx = sx or 1
  love.graphics.draw(image, quad, x, y, r or 0, sx * f, (sy or sx) * f, (ox or 0) / f, (oy or 0) / f)
end

-- Draw something sold like produce: the picked vegetable (24x24), or, for
-- goods that aren't crops (honey, beeswax: data/market.lua goods), its item
-- icon at the same size. Same arguments as drawing the crop picture.
function sprites.drawProduce(id, x, y, s)
  local crop = require("data.crops")[id]
  local bloom = crop and (crop.flower or crop.looks)    -- (looks: a stand-in picture)
  if bloom then
    -- a cut flower's bloom: a painted 48x48 picture, at half size
    local sheet = sprites.painted[bloom[3][1]]
    local pose = sheet and sheet.def.poses[bloom[3][2]]
    if pose then
      love.graphics.draw(sheet.image, sheet.quads[pose.row][pose.frames[1]], x, y, 0, s * painted.scale, s * painted.scale)
    end
  elseif crop then
    local picked, plant = sprites.painted["base.produce"], sprites.painted["base.crops"]
    local pose = picked and picked.def.poses[id]
    local ripe = plant and plant.def.poses[id .. "/3"]
    if pose then            -- a 64x64 picture, 22 across, a little low like the plants were
      love.graphics.draw(picked.image, picked.quads[pose.row][pose.frames[1]], x + s, y + 3 * s, 0, s * 22 / 64, s * 22 / 64)
    elseif ripe then        -- not painted on its own yet: the ripe plant
      love.graphics.draw(plant.image, plant.quads[ripe.row][ripe.frames[1]], x, y, 0, s * painted.scale, s * painted.scale)
    else
      love.graphics.draw(sprites.cropsImage, sprites.crops[crop.row][4], x, y, 0, s, s)
    end
  elseif require("data.items")[id] and require("data.items")[id].seedlingOf then
    -- a seedling: the crop's young plant
    local kind = require("data.items")[id].seedlingOf
    local pots = sprites.painted["base.seedling_pots"]
    local pose = pots and pots.def.poses[kind]
    if pose then
      love.graphics.draw(pots.image, pots.quads[1][pose.frames[1]], x, y, 0, s * painted.scale, s * painted.scale)
      return
    end
    local def = require("data.crops")[kind]
    love.graphics.draw(sprites.cropsImage, sprites.crops[def.row][2], x, y, 0, s, s)
  else
    local item = require("data.items")[id]
    -- a 16x16 icon drawn 1.5x bigger fills the same 24x24 square, a little in
    sprites.drawToolIcon(item and item.icon or 11, x + 2 * s, y + 2 * s, 0, s * 1.25, s * 1.25)
  end
end

-- Draw a tile with its top-left corner at (x, y)
function sprites.drawTile(name, x, y)
  love.graphics.draw(sprites.tilesImage, sprites.tiles[name], x, y)
end

-- A building's painted picture ({ image, def }), loading it if needed, or nil.
-- Season pictures (name_spring, _autumn, _winter) of other seasons are let go
-- when a new season's picture loads, so only one season's set is in memory.
local SEASON_SUFFIX = { "_spring", "_autumn", "_winter" }
local loadedSeason
function sprites.building(name, season)
  local art = sprites.buildings and sprites.buildings[name]
  if not art then return nil end
  if season and season ~= loadedSeason then      -- a new season: let the old one's pictures go
    loadedSeason = season
    for other, a in pairs(sprites.buildings) do
      for _, suffix in ipairs(SEASON_SUFFIX) do
        if a.image and suffix ~= "_" .. season and other:sub(-#suffix) == suffix then
          a.image:release()
          a.image = nil
        end
      end
    end
  end
  if not art.image then
    art.image = love.graphics.newImage(PAINTED_DIR .. art.def.file)
    art.image:setFilter("linear", "linear")
  end
  return art
end

-- Keep only the small painted frames. The shared atlas stays untouched.
local paints = require("data.paints")
local outdoor = require("data.furniture_art").outdoor
local ids, cache = {}, {}
for id, target in pairs(paints.targets) do
  ids[target.pose] = id
  for _, pose in ipairs(target.also or {}) do ids[pose] = id end      -- more pictures that take the same colour
end

-- paintingName = the painting to colour, when it isn't the one called name (the
-- snowy shed: its door is in the same place, so it shares the mask)
local function make(name, tin, paintingName)
  local root = PAINTED_DIR
  local mask = love.image.newImageData(root..name.."_mask.png")
  local w,h = mask:getDimensions()
  local picture
  if outdoor[name] then
    local pose = outdoor[name]
    picture = love.image.newImageData(w,h)
    picture:paste(love.image.newImageData(root.."outdoor.png"),0,0,
      (pose.frames[1]-1)*w,(pose.row-1)*h,w,h)
  else
    picture = love.image.newImageData(root.."structures/"..(paintingName or name)..".png")
  end
  local colour = require("data.palette")[tin.shades[2]]
  local tint = require("src.recolour").mapper({"body"},{body=colour},mask,picture,{w,h})
  picture:mapPixel(function(x,y,r,g,b,a)
    local nr,ng,nb = tint(x,y,r,g,b,a)
    if nr then return nr,ng,nb,a end
    return r,g,b,a
  end)
  local image = love.graphics.newImage(picture)
  image:setFilter("linear", "linear")   -- smoothed like the other paintings
  return image
end

function sprites.yardPaint(name, paintingName)
  local id = ids[name]
  if not id then return end
  local tin = paints.tins[require("src.farm").colours[id]]
  if not tin then return end
  local key = paintingName or name
  local frames = cache[key]
  if not frames then frames = {}; cache[key] = frames end
  if not frames[tin] then frames[tin] = make(name, tin, paintingName) end
  return frames[tin]
end

-- The pieces of one place's shore painting (src/shore_painting.lua). Up to
-- 8 MB of picture memory, so only one place's are kept: asking for another
-- place's lets the last ones go.
local shoreFor, shoreImages
function sprites.shorePieces(name, list)
  if shoreFor == name then return shoreImages end
  for _, p in ipairs(shoreImages or {}) do p.image:release() end
  shoreFor, shoreImages = name, {}
  for i, p in ipairs(list) do
    local path = "assets/sprites/painted/" .. p.file
    if not love.filesystem.getInfo(path) then shoreImages = nil; return nil end
    local image = love.graphics.newImage(path)
    image:setFilter("linear", "linear")
    shoreImages[i] = { image = image, x = p.x, y = p.y }
  end
  return shoreImages
end

return sprites
