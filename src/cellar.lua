-- A single outdoor cellar. Only crops in the bag are available to other systems.
local bag = require("src.bag")
local crops = require("data.crops")
local day = require("src.day")
local fresh = require("src.freshness")
local capacity = require("data.farming").cellarCapacity
local cellar = {}

function cellar.size(c)
  local n = 0
  for _, list in pairs(c.stock) do
    for _, b in ipairs(list) do n = n + b.n end
  end
  return n
end

local function carried(farm, id)
  return id == "base.carrot" and farm.carrots or bag.count(id)
end

function cellar.can(farm, p, a)
  local c = farm.cellar
  if a.type == "setCellar" then
    return not c and bag.built["base.cellar"] and not p.blocked and not p.crop and not p.vineOf
      and not p.trellis and not farm.standingOn(p) and not farm.underCover(p)
      and not farm.isWater(p) and not require("src.map").isSolid(p.x, p.y)
  end
  if not c or c.col ~= p.col or c.row ~= p.row then return false end
  if a.type == "moveCellar" then return cellar.size(c) == 0 and not c.family end   -- (Mum's is dug in)
  if not crops[a.crop] then return false end
  if a.type == "store" then return cellar.size(c) < capacity and carried(farm, a.crop) > 0 end
  return #(c.stock[a.crop] or {}) > 0
end

function cellar.apply(farm, p, a)
  if a.type == "setCellar" then
    farm.cellar = { col=p.col, row=p.row, stock={} }
    p.blocked = true
  elseif a.type == "moveCellar" then
    farm.cellar, p.blocked = nil, nil
  else
    local id, stock = a.crop, farm.cellar.stock
    fresh.sync(id, carried(farm, id), day.number)
    stock[id] = stock[id] or {}
    local storing = a.type == "store"
    local from, to = fresh.batches[id], stock[id]
    if not storing then from, to = to, from end
    local b = fresh.split(from, 1)[1]
    fresh.insert(to, b.day, b.n, b.cold)
    if id == "base.carrot" then farm.carrots = farm.carrots + (storing and -1 or 1)
    elseif storing then bag.take(id, 1)
    else bag.add(id, 1) end
  end
end

function cellar.rows(farm, ids)
  local c, rows = farm.cellar, {}
  local function row(kind, id, list, n)
    if n == 0 then return end
    local b = list[1]
    local label = fresh.label(id, b.day, day.number, b.cold)
    table.insert(rows, { kind=kind, crop=id, label=crops[id].name.." x"..n.." ("..label..")" })
  end
  for _, id in ipairs(ids) do
    local list, n = c.stock[id] or {}, 0
    for _, b in ipairs(list) do n = n + b.n end
    row("withdraw", id, list, n)
  end
  if cellar.size(c) < capacity then
    for _, id in ipairs(ids) do row("store", id, fresh.batches[id], carried(farm,id)) end
  end
  return rows
end

return cellar
