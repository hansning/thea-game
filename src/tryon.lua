-- src/tryon.lua: the big picture of the hero in the mirror (src/mirror.lua) and on
-- "Who is coming home?" (src/hero_page.lua).
--
-- Dressing the hero for the game lays the clothes over each other in all 18 poses
-- (wardrobe.dress), which takes the handheld a second or more. While choosing, only two
-- poses show: standing, from the front and from behind. So here only those are dressed, at
-- twice the size so they're sharp (tools/make_tryon_art.py makes the pieces). Finished pieces
-- are kept until the page closes: a new shirt means making one piece, not everything.
-- The game's own pictures are only made once, when they're done choosing.
local wardrobe = require("src.wardrobe")
local painted = require("data.painted")
local art = require("data.tryon_art")
local heroes = require("data.heroes")

local tryon = {}

local BIG = 2                    -- how much bigger than the game's pictures (BIG in tools/make_tryon_art.py)
local FW, FH = 96, 100           -- one of the game's pictures (FRAME in tools/pack_hero_looks.py)
local HAT_ROOM = 16              -- more room above, for hats (as in sprites.wear)
local ROW = (FH + HAT_ROOM) * BIG
local KEEP = 30                  -- pieces kept at once: a few MB of video memory at most
local ART, MASKS = "assets/sprites/painted/tryon/", "assets/sprites/masks/tryon/"

local want, shown                -- what to show { hero, worn, look }, and what's on the canvas now
local canvas, pieces, count, clock = nil, {}, 0, 0

-- Show the hero in this. Costs nothing by itself: the picture is made when it's next drawn.
function tryon.show(heroId, worn, look) want = { heroId, worn, look } end
function tryon.showing() return want ~= nil end

-- One piece in its colours, ready to draw
local function pieceFor(layer)
  local file = art[layer.file]
  if not file then return nil end                      -- (tests/mirror.lua makes sure they're all there)
  local with = layer.with or {}
  local key = table.concat({ layer.file, layer.outfit and layer.outfit.id or "", with.skinId or "", with.hairId or "" }, " ")
  clock = clock + 1
  if not pieces[key] then
    if count >= KEEP then                              -- let go of the one not used for longest
      local oldest
      for k, p in pairs(pieces) do if not oldest or p.used < pieces[oldest].used then oldest = k end end
      pieces[oldest].image:release()
      pieces[oldest], count = nil, count - 1
    end
    local data = love.image.newImageData(ART .. layer.file)
    if not layer.cut then
      local marks = {}
      for i = 5, #file do marks[#marks + 1] = file[i] end
      wardrobe.colour(data, layer, marks, MASKS .. layer.file)
    end
    local image = love.graphics.newImage(data)
    image:setFilter("linear", "linear")
    local w, h = image:getDimensions()
    pieces[key], count = { image = image, x = file[1], y = file[2],
      rows = { love.graphics.newQuad(0, 0, w, h / 2, w, h), love.graphics.newQuad(0, h / 2, w, h / 2, w, h) } }, count + 1
  end
  pieces[key].used = clock
  return pieces[key]
end

-- Lay the pieces over each other: the front above, the back below
local function dress()
  shown = want
  local layers = wardrobe.layers(want[1], want[2], want[3])
  local ready = {}
  for i, layer in ipairs(layers) do ready[i] = pieceFor(layer) end
  canvas = canvas or love.graphics.newCanvas(FW * BIG, ROW * 2, { dpiscale = 1 })
  love.graphics.push("all")
  love.graphics.reset()
  love.graphics.setCanvas(canvas)
  love.graphics.clear(0, 0, 0, 0)
  for i, layer in ipairs(layers) do
    local piece = ready[i]
    if layer.cut then love.graphics.setBlendMode("multiply", "premultiplied") end
    for row = 1, piece and 2 or 0 do
      local spot = layer.spots and layer.spots[row][1] or { 0, 0 }       -- (hair and hats go where this outfit's head is)
      local down = layer.tall and 0 or HAT_ROOM
      love.graphics.draw(piece.image, piece.rows[row], spot[1] * BIG + piece.x, (row - 1) * ROW + (down + spot[2]) * BIG + piece.y)
    end
    love.graphics.setBlendMode("alpha")
  end
  love.graphics.pop()
end

local quads
-- Draw the hero standing at (x, y), seen from the front or from behind. scale is as in sprites.drawPainted.
function tryon.draw(back, x, y, scale)
  if not want then return end
  if shown ~= want then dress() end
  quads = quads or { love.graphics.newQuad(0, 0, FW * BIG, ROW, FW * BIG, ROW * 2),
                     love.graphics.newQuad(0, ROW, FW * BIG, ROW, FW * BIG, ROW * 2) }
  local anchor = painted.sheets["base.look_thea_everyday"].anchor        -- (the same for every outfit)
  local tall = heroes[want[1]].size / heroes.thea.size                    -- (Leo is a bit taller)
  local s = painted.scale * scale * tall / BIG
  -- (on a canvas, colours are already multiplied by how see-through they are)
  love.graphics.setBlendMode("alpha", "premultiplied")
  love.graphics.setColor(1, 1, 1)
  love.graphics.draw(canvas, quads[back and 2 or 1], math.floor(x), math.floor(y), 0, s, s, anchor[1] * BIG, (anchor[2] + HAT_ROOM) * BIG)
  love.graphics.setBlendMode("alpha")
end

-- The page has closed: give the memory back
function tryon.close()
  for _, p in pairs(pieces) do p.image:release() end
  if canvas then canvas:release() end
  canvas, pieces, count, want, shown = nil, {}, 0, nil, nil
end

return tryon
