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
-- white, see-through at its edges, tinted with a palette colour when drawn.
-- Made once here, so it costs nothing to load.
sprites.MIST_W, sprites.MIST_H = 64, 32
function sprites.makeMist()
  local W, H = sprites.MIST_W, sprites.MIST_H
  local data = love.image.newImageData(W, H)
  for y = 0, H - 1 do
    for x = 0, W - 1 do
      local dx, dy = (x + 0.5) / W * 2 - 1, (y + 0.5) / H * 2 - 1
      local d = math.sqrt(dx * dx + dy * dy)            -- 0 in the middle, 1 at the rim
      local a = math.max(0, 1 - d)
      data:setPixel(x, y, 1, 1, 1, a * a)               -- fades out softly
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
  sprites.broomImage = love.graphics.newImage("assets/sprites/broom.png")
  sprites.wellImage = love.graphics.newImage("assets/sprites/well.png")
  sprites.toolsImage = love.graphics.newImage("assets/sprites/tools.png")
  sprites.houseImage = love.graphics.newImage("assets/sprites/house.png")
  sprites.houseIsoImage = love.graphics.newImage("assets/sprites/house_iso.png")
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
  -- scrabling's isometric ground tiles (a free pack; see CREDITS.md)
  sprites.isoTilesImage = love.graphics.newImage("assets/thirdparty/scrabling/tiles/isometric_tiles.png")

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
end

-- Draw a tile with its top-left corner at (x, y)
function sprites.drawTile(name, x, y)
  love.graphics.draw(sprites.tilesImage, sprites.tiles[name], x, y)
end

return sprites
