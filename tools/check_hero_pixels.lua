-- In a disposable game copy use this file as main.lua and export the pre-job-9
-- src/wardrobe.lua as old_wardrobe.lua beside it. Run that copy with LÖVE.
-- Compare every RGBA byte on both heroes' walk and work sheets and the raincoat.
function love.errorhandler(msg) print(msg,debug.traceback());os.exit(1) end
function love.load()
  local sprites = require("src.sprites")
  local defs = require("data.painted").sheets
  local old,new = require("old_wardrobe"),require("src.wardrobe")
  local count, total = 0,0
  local function capture(version,hero,outfit)
    local result={}
    sprites.recolourPainted=function(id,fn)
      local data=love.image.newImageData("assets/sprites/painted/"..defs[id].file)
      if fn then data:mapPixel(fn) end
      result[id]=data:getString()
    end
    version.dress(hero,outfit,{skin="base.skin_tan",hair="base.hair_red"})
    return result
  end
  for id,def in pairs(defs) do sprites.painted[id]={def=def} end
  for _,hero in ipairs({"thea","theo"}) do
    for _,outfit in ipairs({"base.shirt_sage","base.raincoat_yellow"}) do
      local before,after=capture(old,hero,outfit),capture(new,hero,outfit)
      for id,pixels in pairs(before) do
        assert(pixels==after[id],id)
        count,total=count+1,total+#pixels/4
      end
    end
  end
  assert(count==9)
  print("PASS hero RGBA",count,total)
  love.event.quit()
end
