-- src/apothecary.lua: selling Farida the plants Thea has foraged
-- (data/apothecary.lua has the plants and prices).

local data = require("data.apothecary")
local bag = require("src.bag")
local day = require("src.day")
local market = require("src.market")

local apothecary = {
  day = 0,       -- the day she last bought something
  bought = 0,    -- how many plants she bought that day
}

-- How many more she'll take today
function apothecary.room()
  if apothecary.day ~= day.number then return data.perDay end
  return math.max(0, data.perDay - apothecary.bought)
end

-- The menu's rows: the plants she buys that Thea has with her
function apothecary.rows()
  local rows = {}
  for _, herb in ipairs(data.buys) do
    local have = bag.count(herb.item)
    if have > 0 then rows[#rows + 1] = { kind = "herb", herb = herb, have = have } end
  end
  return rows
end

-- Sell her one. Returns true, or false and why ("full" for today, or "none").
function apothecary.sell(herb)
  if apothecary.room() == 0 then return false, "full" end
  if not bag.take(herb.item) then return false, "none" end
  if apothecary.day ~= day.number then apothecary.day, apothecary.bought = day.number, 0 end
  apothecary.bought = apothecary.bought + 1
  market.money = market.money + herb.price
  return true
end

function apothecary.saveData() return { day = apothecary.day, bought = apothecary.bought } end
-- saved is nil for a new farm and for saves made before the apothecary opened
function apothecary.loadData(saved)
  apothecary.day, apothecary.bought = saved and saved.day or 0, saved and saved.bought or 0
end

return apothecary
