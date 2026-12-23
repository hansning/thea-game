local day = require("src.day")
local farming = require("data.farming")
local crops = require("data.crops")

-- The general store carries every crop year-round, including any seeds in the bag.
local notes = { ids = {}, labels = {"Plenty of time", "Plant it soon", "Too late this year", "Wait for spring"} }
for id in pairs(crops) do table.insert(notes.ids, id) end
table.sort(notes.ids, function(a,b) return crops[a].row < crops[b].row end)

-- Crops keep growing when the season turns, so look ahead to the frosts, not only to the end of
-- this season: hardy crops have until winter, tender ones until autumn, when a frosty night may come.
-- Answers how much a crop in a raked bed outdoors can still grow, watered once a day. The
-- last morning is kept for picking.
local function growthLeft(def)
  local speed = farming.seasonFit[def.likes or "cool"]
  local total, n = 0, day.number
  while true do
    local season = day.seasonOf(n + 1)
    if season.frozen or (def.frost == "tender" and season.key == "autumn") then return total end
    local today = day.seasonOf(n)
    total = total + farming.wetTime * farming.soils.bed.growth * today.grow * speed[today.key]
    n = n + 1
  end
end

function notes.group(id)
  if day.season().frozen then return 4 end
  local need, left = crops[id].growTime, growthLeft(crops[id])
  if need > left then return 3 end
  -- Plenty means there's room for another whole growing cycle.
  return need * 2 <= left and 1 or 2
end

function notes.lines()
  if day.season().frozen then return {"The ground's frozen solid. I'll plant again in spring."} end
  local groups = {{}, {}, {}}
  for _,id in ipairs(notes.ids) do
    table.insert(groups[notes.group(id)], crops[id].name:lower())
  end
  local words = {"I've got plenty of time for ", "I'd better soon plant ", "It's too late this year for "}
  local lines = {}
  for i,names in ipairs(groups) do
    if #names > 0 then table.insert(lines, words[i] .. table.concat(names, ", ") .. ".") end
  end
  return lines
end
return notes
