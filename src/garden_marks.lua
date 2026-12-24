-- Tiny marks on a crop: a ladybug (a good neighbour is helping), weeds (both from Hans's
-- Gemini painting, small_things.png) and a seed ribbon in palette colours. Put together
-- once, when the game starts. Without the painting, the ladybug and weeds are little patterns.
local palette = require("data.palette")
local marks = {}

local bug = {
  "...kk...",
  "..kkkk..",
  ".krrrrk.",
  "krcrkrrk",
  "kkrkkrrk",
  "krrkrrrk",
  ".krkrkk.",
  "..kkkk..",
}
local ribbon = {
  "kkk.....kkk",
  "kcckkkkkcck",
  "kcrrcccrrck",
  "krrrcccrrrk",
  "kkkkrrrkkkk",
  "...kckck...",
  "..kck.kck..",
  "..kk...kk..",
}
local tuft = {
  ".....s.....",
  "..s..g...s.",
  "..g..g..g..",
  "...g.g..g.s",
  "s..glg.g.g.",
  ".gg.lglgg..",
  "..gglllg.gg",
  "....lllgg..",
}
local colours = {k="ink",r="apple",c="cream",s="sprout",g="grass",l="leaf_dark"}
local function stamp(data,pattern,x,y)
  for row,line in ipairs(pattern) do
    for col=1,#line do
      local colour = colours[line:sub(col,col)]
      if colour then data:setPixel(x+col-1,y+row-1,palette.get(colour)) end
    end
  end
end

-- Lay one of the four small things (48x32 cells) on the sheet, see-through edges and all.
-- x, y = where its cell's top-left corner goes; left, top, right, bottom = the mark's own
-- square, so nothing spills into the next one.
local small
local function lay(data, cell, x, y, left, top, right, bottom)
  for row = 0, 31 do
    for col = 0, 47 do
      local px, py = x + col, y + row
      local r, g, b, a = small:getPixel((cell - 1) * 48 + col, row)
      if a > 0 and px >= left and px < right and py >= top and py < bottom then
        local r0, g0, b0, a0 = data:getPixel(px, py)
        local all = a + a0 * (1 - a)
        local function mix(new, old) return (new * a + old * a0 * (1 - a)) / all end
        data:setPixel(px, py, mix(r, r0), mix(g, g0), mix(b, b0), all)
      end
    end
  end
end

local function decorate(data,x,y,stage,helped,weeds)
  if small then
    if weeds then
      lay(data, 3, x - 12, y + 16, x, y, x + 48, y + 48)
      lay(data, 3, x + 13, y + 13, x, y, x + 48, y + 48)
    end
    if helped then lay(data, 4, x + 8, y + 8 - stage * 6, x, y, x + 48, y + 48) end
    return
  end
  if weeds then
    stamp(data,tuft,x+1,y+32)
    stamp(data,tuft,x+7,y+39)
    stamp(data,tuft,x+35,y+35)
    stamp(data,tuft,x+37,y+29)
  end
  if helped then stamp(data,bug,x+28,y+28-stage*6) end
end

-- One little sheet: a row for each mark, a column for each crop picture. It
-- goes into the shared picture with the crops (data/painted.lua "shared"), so
-- a marked crop is still drawn in the same group as its neighbours.
local kinds = { "help", "weeds", "both" }
function marks.load(sprites)
  -- One small overlay. Keep the shared crop sheet and its frame offsets intact.
  local slug=love.image.newImageData(48,48)
  stamp(slug,{"..........k.k","..........kkk","....kkkkkkcck","..kkccccccclk","kkllllllllllk",".kkkkkkkkkkk."},17,29)
  local picture=love.graphics.newImage(slug)
  picture:setFilter("linear","linear")
  sprites.painted["garden.slug"]={image=picture,quads={{love.graphics.newQuad(0,0,48,48,48,48)}},
    def={frame={48,48},anchor={24,46},poses={slug={row=1,frames={1}}}}}
  local data = love.image.newImageData(144, 192)
  local file = "assets/sprites/painted/small_things.png"
  small = love.filesystem.getInfo(file) and love.image.newImageData(file) or nil
  local quads, poses = {}, {}
  for row, kind in ipairs(kinds) do
    quads[row] = {}
    for stage = 1, 3 do
      local x, y = (stage - 1) * 48, (row - 1) * 48
      -- Weeds alone are identical at every stage. Their two duplicate
      -- frames hold pests instead, keeping the shared atlas the same size.
      if kind ~= "weeds" or stage == 1 then
        decorate(data, x, y, stage, kind ~= "weeds", kind ~= "help")
      end
      quads[row][stage] = love.graphics.newQuad(x, y, 48, 48, 144, 192)
      poses[kind .. "/" .. stage] = { row = row, frames = { kind == "weeds" and 1 or stage } }
    end
  end
  stamp(data, {"..kk..kk...", ".ksgkksgkk.", "kssggsggsck", "kgglgglgggk", ".kk.kk.kkk."}, 48+18, 48+30)
  poses.caterpillar = {row=2, frames={2}}
  for _, point in ipairs({{18,20},{25,23},{20,28}}) do
    stamp(data, {".k.", "ksk", "klk", ".k."}, 96+point[1], 48+point[2])
  end
  poses.aphids = {row=2, frames={3}}
  -- Ribbons only go on mature crops. Share one overlay with the ladybug.
  -- (the ribbon and the trellis are Gemini paintings too, when they're there)
  local file = "assets/sprites/painted/garden_things.png"
  local things = love.filesystem.getInfo(file) and love.image.newImageData(file)
  quads[4] = {}
  for col=1,3 do
    local x = (col-1)*48
    quads[4][col] = love.graphics.newQuad(x,144,48,48,144,192)
    if col <= 2 then
      if things then data:paste(things, x, 144, 48, 0, 48, 48) else stamp(data,ribbon,x+8,144+12) end
      if col == 2 then
        if small then lay(data, 4, x+8, 144-10, x, 144, x+48, 192) else stamp(data,bug,x+28,144+10) end
      end
      poses[col == 1 and "seed/3" or "seedHelp/3"] = {row=4,frames={col}}
    end
  end
  -- The third cell next to the two ribbon poses was unused. A pair of
  -- stakes with three sloping rails, behind the plant in its own batch.
  local function wood(x,y,colour)
    data:setPixel(96+x,144+y,palette.get(colour))
  end
  for _,x in ipairs({10,34}) do
    for y=3,34 do
      wood(x,y+math.floor(x/3),"fence_dark")
      wood(x+1,y+math.floor(x/3),"fence_light")
    end
  end
  for _,y in ipairs({6,14,22}) do
    for x=7,38 do
      local h = y+math.floor(x/3)
      wood(x,h,"fence_light")
      wood(x,h+1,"fence")
      wood(x,h+2,"fence_dark")
    end
  end
  poses.trellis = {row=4,frames={3}}
  -- Gemini's painted trellis (tools/pack_farm_spring.py) goes over the drawn one
  if things then data:paste(things, 96, 144, 0, 0, 48, 48) end
  local image = love.graphics.newImage(data)
  image:setFilter("linear", "linear")
  sprites.painted["garden.marks"] = { image = image, quads = quads, data = data,
    def = { frame = { 48, 48 }, anchor = { 24, 46 }, poses = poses } }
end
return marks
