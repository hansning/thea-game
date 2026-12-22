local guide = require("src.field_guide")
local count = 0
local function check(id, text)
  assert(text and text ~= "", id)
  local _, n = text:gsub("[.!?]", "")
  assert(n >= 2 and n <= 3, id)
  count = count + 1
end
for _, entry in ipairs(guide.garden()) do check(entry.id, entry.lines[1]) end
for _, entry in ipairs(guide.plants()) do check(entry.id, entry.lines[1]) end
for id, def in pairs(require("data.animals")) do
  if id ~= "base.rescue_raccoon" then check(id, def.guide) end
end
for id, def in pairs(require("data.insects")) do check(id, def.caught) end
assert(loadfile("src/journal.lua"))
print("PASS journal entries", count)
