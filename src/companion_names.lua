-- Drafts live in the pause menu. Only a confirmed name goes on the animal.
local names = {}
local limit = 12
local rows = {"ABCDEFG", "HIJKLMN", "OPQRSTU", "VWXYZ'-", {"Space","Clear","Done"}}
local function length(text)
  local _,n = text:gsub("[^\128-\191]","")
  return n
end

-- Accept Latin letters (including French accents), digits and simple separators.
local function append(text,typed)
  for ch in typed:gmatch("[^\128-\191][\128-\191]*") do
    if length(text)>=limit then break end
    if ch:match("^[%w '-]$") or ch:match("^\195[\128-\150\152-\182\184-\191]$")
        or ch=="Œ" or ch=="œ" then
      if ch~=" " or (text~="" and text:sub(-1)~=" ") then text=text..ch end
    end
  end
  return text
end

function names.clean(value)
  if type(value)~="string" then return nil end
  local text=append("",value):gsub(" +$","")
  if text:find("[%w\128-\255]") then return text end
end

function names.open(state,pet)
  if pet and pet.tame then
    state.naming={pet=pet,text=pet.nickname or "",row=1,col=1}
  end
end

function names.type(draft,text)
  draft.text=append(draft.text,text)
end

local function key(d,row,col)
  if row==#rows then return rows[row][col] end
  local ch=rows[row]:sub(col,col)
  if d.text~="" and not d.text:find("[ '-]$") then return ch:lower() end
  return ch
end

function names.update(state,input)
  local d=state.naming
  local pressed=input.wasPressed
  if pressed("back") or pressed("pause") then state.naming=nil; return end
  local dy=pressed("up") and -1 or pressed("down") and 1 or 0
  local dx=pressed("left") and -1 or pressed("right") and 1 or 0
  local row=(d.row-1+dy)%#rows+1
  local width=#rows[row]
  d.col=(math.floor((d.col-0.5)*width/#rows[d.row])+dx)%width+1
  d.row=row
  local choice=pressed("confirm") and key(d,row,d.col)
  if pressed("nextPage") or pressed("nameDone") or choice=="Done" then
    d.pet.nickname=names.clean(d.text)
    state.naming=nil
  elseif pressed("prevPage") or pressed("nameErase") then
    d.text=d.text:gsub("[^\128-\191][\128-\191]*$","")
  elseif choice=="Clear" then
    d.text=""
  elseif choice then
    names.type(d,choice=="Space" and " " or choice)
  end
end

function names.draw(d)
  local hud=require("src.hud")
  local palette=require("data.palette")
  local g=love.graphics
  local function ink(colour) g.setColor(palette.get(colour)) end
  local function label(text,font,x,y,w,colour)
    ink(colour)
    g.setFont(font)
    g.printf(text,x,y-font:getHeight()/2,w,"center")
  end
  ink("cream")
  g.rectangle("fill",64,50,592,620,18)
  label("Name your "..d.pet.def.name:lower(),hud.headFont,64,103,592,"bark")
  ink("wheat_light")
  g.rectangle("fill",96,147,528,62,12)
  label(d.text=="" and d.pet.def.name or d.text,hud.font,100,178,426,d.text=="" and "driftwood" or "ink")
  label(length(d.text).."/"..limit,hud.smallFont,526,178,94,"bark")
  for r,row in ipairs(rows) do
    local w,y=532/#row,232+(r-1)*65
    for c=1,#row do
      local x=94+(c-1)*w
      local selected=r==d.row and c==d.col
      ink(selected and "barn_red" or "wheat_light")
      g.rectangle("fill",x+3,y,w-6,56,10)
      label(key(d,r,c),hud.font,x,y+28,w,selected and "cream" or "ink")
    end
  end
  label("A choose    L erase    R done    B cancel",hud.smallFont,64,587,592,"ink")
  label("Or type a name and press Enter",hud.smallFont,64,629,592,"bark")
end

return names
