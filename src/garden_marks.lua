-- Tiny palette marks. Stamp them once at load time, keeping one draw per
-- visible vegetable even in a full garden. Never change the source files.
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

function marks.load(sprites,path)
  marks.overlays = {}
  local sheet = sprites.painted["base.crops"]
  local source = sheet and love.image.newImageData(path..sheet.def.file)
  for index,id in ipairs({"garden.help","garden.weeds","garden.both"}) do
    local helped, weeds = index~=2, index~=1
    local icon = love.image.newImageData(48,48)
    decorate(icon,0,0,2,helped,weeds)
    marks.overlays[id] = love.graphics.newImage(icon)
    if source then
      local w,h = source:getDimensions()
      local copy = love.image.newImageData(w,h)
      copy:paste(source,0,0,0,0,w,h)
      for y=0,h-48,48 do
        for stage=1,3 do decorate(copy,(stage-1)*48,y,stage,helped,weeds) end
      end
      local image = love.graphics.newImage(copy)
      image:setFilter("linear","linear")
      sprites.painted[id] = {image=image,quads=sheet.quads,def=sheet.def}
    end
  end
end
return marks
