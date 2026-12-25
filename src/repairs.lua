-- src/repairs.lua: mending the broken things on the farm (data/repairs.lua):
-- what each takes, and what Thea is missing. The mending itself is
-- farm.apply({ type = "rebuild", id = ... }).

local list = require("data.repairs")
local bag = require("src.bag")
local items = require("data.items")
local map = require("src.map")
local stats = require("src.stats")
local farm = require("src.farm")
local day = require("src.day")

local repairs = {}

-- Its materials in words: "3 stone, 2 wood"
function repairs.costText(rep)
  local words = {}
  for _, c in ipairs(list.kinds[rep.kind].cost) do words[#words + 1] = c[2] .. " " .. items[c[1]].name:lower() end
  return table.concat(words, ", ")
end

-- Why Thea can't mend it yet (nil if she can), and whether it's a skill she's missing.
-- Which skill it is stays in the journal, on Dad's list and the skills page, so the
-- farm isn't covered in numbers (Hans, 2026-12-24).
function repairs.missing(rep)
  local kind = list.kinds[rep.kind]
  if not day.reached(kind.year) then return kind.notYet end
  if not stats.has(kind.skill) then
    return "I don't know how to mend this yet. It's one for my journal", true
  end
  for _, c in ipairs(kind.cost) do
    if bag.count(c[1]) < c[2] then return "To mend this I need " .. repairs.costText(rep) end
  end
end

function repairs.pay(rep)
  for _, c in ipairs(list.kinds[rep.kind].cost) do bag.take(c[1], c[2]) end
end

-- What A does when Thea faces something broken, or a piece of junk
-- (nil if there's neither). cost(action) = the energy a job takes.
function repairs.target(col, row, energy, cost)
  local rep = map.brokenAt(col, row)
  local plot = farm.plotAt(col, row)
  if rep and plot and (plot.crop or plot.blocked) then rep = nil end   -- (older saves: her crop or beehive is there)
  if rep then
    local kind = list.kinds[rep.kind]
    local why, unskilled = repairs.missing(rep)
    local t = { kind = "repair", repair = rep, col = col, row = row, done = kind.done }
    if not why and energy < cost("repair") then why = "I'm too tired. I need a rest in bed" end
    if why then t.label, t.note, t.look = "Look", not unskilled and why or nil, kind.look .. " " .. why .. "."
    else t.label, t.ready = "Mend (" .. repairs.costText(rep) .. ")", true end
    return t
  end
  local junk = farm.clutterAt(col, row)
  if not junk or plot.crop or plot.blocked then return nil end
  local t = { kind = "clutter", clutter = junk, col = col, row = row }
  local skill = junk.def.skill
  if skill and not stats.has(skill) then
    t.label, t.look = "Look", "Too heavy for me yet. I'll find a way. It's one for my journal."
  elseif energy < cost("clear") then t.note = "I'm too tired. I need a rest in bed"
  else t.label = junk.def.label end
  return t
end

-- How many of a kind are mended, out of how many
function repairs.count(kind)
  local done, all = 0, 0
  for _, rep in ipairs(list) do
    if rep.kind == kind then
      all = all + 1
      if map.isMended(rep.id) then done = done + 1 end
    end
  end
  return done, all
end

-- The ones of a kind still broken (not where an older save has a crop or a beehive)
function repairs.broken(kind)
  local out = {}
  for _, rep in ipairs(list) do
    if rep.kind == kind and not map.isMended(rep.id) then
      local plot = farm.plotAt(rep.tiles[1][1], map.regions.farm.first + rep.tiles[1][2] - 1)
      if not (plot and (plot.crop or plot.blocked)) then out[#out + 1] = rep end
    end
  end
  return out
end

-- A whole fence keeps the raccoon out some nights: more of them the more
-- gaps are mended. By the day number, not a random roll, so two players agree.
function repairs.fenceHolds(dayNumber)
  return (dayNumber * 61 + 17) % 100 < repairs.count("fence_gap") * list.kinds.fence_gap.keepsOut * 100
end

return repairs
