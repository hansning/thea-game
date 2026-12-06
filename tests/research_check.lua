-- tests/research_check.lua: checks the research files (research/*.lua) are
-- written correctly. Run from the repo folder with:  lua tests/research_check.lua
-- (luajit works too).
-- It checks the shape, not whether the facts are true.

package.path = "./?.lua;" .. package.path
local problems = 0
local function bad(msg) print("PROBLEM " .. msg); problems = problems + 1 end

local NEEDS = {
  crops = { "name", "latin", "sowing", "daysToHarvest", "season", "frost", "water", "harvest", "looks", "sources" },
  wildlife = { "name", "latin", "lengthCm", "weightKg", "active", "diet", "behaviour", "looks", "sources" },
  farm_animals = { "name", "heightCm", "weightKg", "feed", "housing", "temperament", "looks", "sources" },
  fish = { "name", "latin", "lengthCm", "weightKg", "waters", "seasons", "diet", "origin", "looks", "sources" },
  birds = { "name", "latin", "lengthCm", "weightG", "seasons", "active", "diet", "habitat", "looks", "sources" },
  insects = { "name", "latin", "lengthMm", "sizeOf", "role", "seasons", "active", "eats", "looks", "sources" },
  trees = { "name", "latin", "kind", "heightM", "soil", "shade", "wildlife", "looks", "sources" },
  mushrooms = { "name", "latin", "edible", "seasons", "grows", "sizeCm", "looks", "sources" },
}
local STATUS = { example = true, draft = true, checked = true, used = true }

local ids = {}
for file, fields in pairs(NEEDS) do
  local ok, list = pcall(require, "research." .. file)
  if not ok then bad(file .. ".lua doesn't load: " .. tostring(list))
  else
    for id, e in pairs(list) do
      if not id:match("^base%.[a-z_]+$") then bad(file .. ": ID " .. id .. " should look like base.name_like_this") end
      if ids[id] then bad(id .. " appears in both " .. ids[id] .. " and " .. file) end
      ids[id] = file
      if not STATUS[e.status] then bad(id .. ": status must be example, draft, checked or used") end
      for _, f in ipairs(fields) do
        -- perennials crop every year in their season, so they have no daysToHarvest
        local skip = (f == "daysToHarvest" and e.perennial ~= nil)
        if e[f] == nil and not skip then bad(id .. ": missing " .. f) end
      end
      if type(e.sources) ~= "table" or #e.sources == 0 then bad(id .. ": needs at least one source") end
      if e.status == "checked" then
        for _, s in ipairs(e.sources or {}) do
          if s:match("TODO") then bad(id .. ": checked, but a source still says TODO") end
        end
      end
    end
  end
end
print(problems == 0 and "Research files look fine" or (problems .. " problem(s)"))
os.exit(problems == 0 and 0 or 1)
