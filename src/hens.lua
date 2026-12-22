-- Only IDs, laying progress and the nest persist. Walking starts at the coop.
local breeds = require("data.breeds")
local hens = {}

function hens.loadData(d)
  d = d or {}
  hens.coop, hens.flock, hens.orders, hens.eggs = d.coop, d.flock or {}, d.orders or {}, d.eggs or {}
  hens.walk = {}
end
hens.loadData()

function hens.saveData()
  return {coop=hens.coop, flock=hens.flock, orders=hens.orders, eggs=hens.eggs}
end

function hens.place(col,row)
  hens.coop = col and {col=col,row=row} or nil
  hens.walk = {}
end

function hens.space()
  return breeds.capacity - #hens.flock - #hens.orders
end

function hens.order(id,market)
  if not hens.coop or not breeds.kinds[id] or hens.space()<=0 or market.money<breeds.price then return false end
  market.money = market.money - breeds.price
  table.insert(hens.orders,id)
  return true
end

function hens.newDay(season)
  if not hens.coop then return 0 end
  for _,hen in ipairs(hens.flock) do
    local breed = breeds.kinds[hen.breed]
    hen.progress = hen.progress + (season=="winter" and breed.winter or breed.rate)
    if hen.progress>=10 then
      hen.progress = hen.progress - 10
      hens.eggs[breed.egg] = (hens.eggs[breed.egg] or 0)+1
    end
  end
  local arrivals = #hens.orders
  for _,id in ipairs(hens.orders) do
    local n = #hens.flock+1
    hens.flock[n] = {id="hen_"..n, breed=id, progress=0}
  end
  hens.orders = {}
  return arrivals
end

function hens.ready()
  local n = 0
  for _,count in pairs(hens.eggs) do n = n+count end
  return n
end

function hens.collect(bag)
  if not hens.coop then return end
  for id,n in pairs(hens.eggs) do bag.add(id,n) end
  hens.eggs = {}
end

-- Try short steps around the coop. A wall or water sends her another way.
function hens.update(dt, night)
  if not hens.coop or night then
    if next(hens.walk) then hens.walk = {} end
    return
  end
  local map = require("src.map")
  local cx,cy = (hens.coop.col-0.5)*map.TILE,(hens.coop.row-0.5)*map.TILE
  for i=1,#hens.flock do
    local w = hens.walk[i]
    if not w then
      w = {x=cx,y=cy,angle=i*2.4,time=1.5+i*0.3,moving=true}
      hens.walk[i] = w
    end
    w.time = w.time-dt
    if w.time<=0 then
      w.moving = not w.moving
      w.time = 1+love.math.random()*2
      w.angle = w.angle+1+love.math.random()*3
    end
    if w.moving then
      local step = breeds.speed*dt
      local x,y = w.x+step*math.cos(w.angle),w.y+step*math.sin(w.angle)
      local c,r = map.tileOf(x,y)
      if (x-cx)^2+(y-cy)^2>breeds.radius^2 or map.isSolid(x,y)
          or map.regionAt(c,r)~="farm" or map.heightAt(c,r)<0 or map.letter(c,r)=="~" then
        w.angle,w.time = w.angle+math.pi,1
      else
        w.x,w.y = x,y
      end
    end
  end
end
return hens
