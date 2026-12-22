-- Tiny marks on a crop, in palette colours: a ladybug (a good neighbour is
-- helping) and tufts of weeds. Drawn once, when the game starts.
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

local function decorate(data,x,y,stage,helped,weeds)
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
  local data = love.image.newImageData(144, 144)
  local quads, poses = {}, {}
  for row, kind in ipairs(kinds) do
    quads[row] = {}
    for stage = 1, 3 do
      local x, y = (stage - 1) * 48, (row - 1) * 48
      decorate(data, x, y, stage, kind ~= "weeds", kind ~= "help")
      quads[row][stage] = love.graphics.newQuad(x, y, 48, 48, 144, 144)
      poses[kind .. "/" .. stage] = { row = row, frames = { stage } }
    end
  end
  local image = love.graphics.newImage(data)
  image:setFilter("linear", "linear")
  sprites.painted["garden.marks"] = { image = image, quads = quads, data = data,
    def = { frame = { 48, 48 }, anchor = { 24, 46 }, poses = poses } }
end
return marks
