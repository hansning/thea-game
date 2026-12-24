local day, calendar = require("src.day"), require("data.calendar")
local list, crops = require("data.requests"), require("data.crops")
local farm, bag = require("src.farm"), require("src.bag")
local prices, market = require("data.market"), require("src.market")
local R = {}
local week = #calendar.weekdays
local function count(id)
  return id == "base.carrot" and farm.carrots or bag.count(id)
end

function R.eligible(r)
  local season = day.season()
  local id = "base."..r.item
  local held = count(id)
  if r.item == "egg" then
    for _,hen in ipairs(require("src.hens").flock or {}) do
      local breed = require("data.breeds").kinds[hen.breed]
      if breed.egg == id and (held >= r.n or breed.winter > 0 or
          (not season.frozen and not day.seasonOf(day.number+week).frozen)) then return true end
    end
    return false
  elseif r.item == "honey" then
    local bees = require("src.bees")
    return bees.hive ~= nil and held + math.floor(bees.honey or 0) >= r.n
  elseif r.item == "maple_syrup" then
    local part = day.dayOfSeason()
    return held >= r.n and ((season.key=="winter" and part>=calendar.partStart(7))
      or (season.key=="spring" and part<=calendar.partEnd(2)))
  end
  local crop = crops[id]
  if not crop then return true end
  if season.frozen then
    if r.item ~= "onion" and r.item ~= "squash" then return false end
    for _,b in ipairs(farm.cellar and farm.cellar.stock[id] or {}) do held=held+b.n end
    return held >= r.n
  end
  if crop.likes=="warm" and season.key~="summer" then return false end
  if crop.likes=="cool" and season.key=="summer" then return false end
  local days = math.min(2*week-1, calendar.daysPerSeason-day.dayOfSeason())
  return crop.growHours <= days*24*season.grow
end

local function pay(r)
  local id = "base."..r.item
  local p = prices.crops[id]
  local unit = p and p.sell/p.per or r.unit
  for _,m in ipairs(require("data.hardware").materials) do if m.id==id then unit=m.price end end
  return math.floor(unit*r.n*150+.5)/100
end

-- Rotate the first choice by season. Fall through to a simpler request
-- when the preferred crop or farm product isn't available.
local order = {
  spring={"kindling","ties","path","greens","carrots","eggs"},
  summer={"squash","honey","eggs","path","kindling","ties"},
  autumn={"greens","carrots","onions","honey","eggs","path"},
  winter={"onions","squash","eggs","path","maple","kindling"},
}

-- Materials are always sold in town. Spread the fallback choices across
-- the winter even on a new farm with no cellar, hens, hive or syrup.
local winterMaterials = {"path","ties","kindling"}
local byKey = {}
for _,r in ipairs(list) do byKey[r.key]=r end

function R.morning()
  local expired = R.current and day.number > R.current.untilDay
  if expired then R.current=nil end
  if not R.current and day.weekday()==1 then
    local w = math.floor((day.dayOfSeason()-1)/week)+1
    local preferred = order[day.season().key][w]
    -- after the first spring the notes take turns all the way down the list
    -- (7 at a time, so the same neighbour doesn't ask twice running)
    if not day.season().frozen and day.farmDay() > calendar.daysPerSeason then
      preferred = list[(math.floor(day.farmDay() / week) * 7) % #list + 1].key
    end
    if day.season().frozen and (not preferred or not R.eligible(byKey[preferred])) then
      preferred = winterMaterials[(w-1)%#winterMaterials+1]
    end
    local start = 0
    for i,r in ipairs(list) do if r.key==preferred then start=i-1 end end
    for i=0,#list-1 do
      local r=list[(start+i)%#list+1]
      if R.eligible(r) then
        R.current={key=r.key, untilDay=day.number+2*week-1, reward=pay(r)}
        break
      end
    end
  end
  if expired then return "The old note has come down. No worries, there'll be another time." end
end

function R.load(saved)
  R.current=saved or nil
  if saved==nil then R.morning() end
end

local function details()
  local c=R.current
  if c and day.number<=c.untilDay then
    for _,r in ipairs(list) do
      if r.key==c.key then return r, require("src.villagers").get("base."..r.who) end
    end
  end
end

function R.summary()
  local r,v=details()
  if not r then return end
  local c=R.current
  return r.n.." "..r.label.." for "..v.def.name.." by "..day.monthName(c.untilDay).." "..day.dayOfMonth(c.untilDay).." for "..prices.dollars(c.reward).."."
end

function R.board(game,state)
  local r,v=details()
  if not r then return game.say("I'll check again on Onesday.") end
  local c=R.current
  state.menu="letter"
  state.letter={title="Village notice",sender=v.def.name,
    text=game.heroName()..",\n"..r.note.."\n\n"..R.summary().."\nAnd one friendship point."}
  if not c.accepted then
    state.letter.choice="take it on"
    state.letter.confirm=function() c.accepted=true end
  end
end

function R.ask(game,state,v)
  local r,who=details()
  if not r or who~=v or not R.current.accepted then return end
  local id="base."..r.item
  if count(id)<r.n then return end
  local c=R.current
  state.menu="letter"
  state.letter={title="Hand it over?",sender=v.def.name,choice="give",text=R.summary().."\n\nI'll have "..(count(id)-r.n).." left.",
    confirm=function()
      if c~=R.current or not details() or count(id)<r.n then return end
      if r.item=="carrot" then farm.carrots=farm.carrots-r.n else bag.take(id,r.n) end
      market.money=market.money+c.reward
      v.friendship=v.friendship+1
      R.current=nil
      game.say(v.def.name..': "Thank you, '..game.heroName()..'!"  +'..prices.dollars(c.reward))
    end}
  return true
end
return R
