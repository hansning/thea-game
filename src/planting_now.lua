local day = require("src.day")
local farm = require("src.farm")
local calendar = require("data.calendar")
local farming = require("data.farming")
local crops = require("data.crops")

-- The general store carries every crop year-round, including any seeds in the bag.
local notes = { ids = {}, labels = {"Plenty of time", "Plant it soon", "Too late this season"} }
for id in pairs(crops) do table.insert(notes.ids, id) end
table.sort(notes.ids, function(a,b) return crops[a].row < crops[b].row end)

function notes.group(id)
  local hours = farm.hoursLeft({soil="bed", crop=id, growth=0}, day.season().grow)
  -- Allow one watering per day and leave the last morning for picking.
  local available = (calendar.daysPerSeason - day.dayOfSeason()) * farming.wetHours
  if not hours or hours > available then return 3 end
  -- Plenty means there's room for another whole growing cycle.
  return hours * 2 <= available and 1 or 2
end

function notes.lines()
  local groups = {{}, {}, {}}
  for _,id in ipairs(notes.ids) do
    table.insert(groups[notes.group(id)], crops[id].name:lower())
  end
  local words = {"I've got plenty of time for ", "I'd better plant these soon — ", "It's too late this season for "}
  local lines = {}
  for i,names in ipairs(groups) do
    if #names > 0 then table.insert(lines, words[i] .. table.concat(names, ", ") .. ".") end
  end
  return lines
end
return notes
