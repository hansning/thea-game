local villagers = require("src.villagers")
local days = require("data.calendar").daysPerSeason
local total = 0
for id, def in pairs(require("data.villagers").people) do
  local v = { def = def, friendship = 0, chats = 0 }
  local seen = {}
  for day = 1, days do
    local line = villagers.talk(v, day)
    if day == 1 and not def.townsfolk then
      assert(line == def.lines[1][1], id)
    else
      seen[line] = true
    end
  end
  local count = 0
  for _, group in ipairs(def.firstSpring) do
    for _, line in ipairs(def.townsfolk and {group} or group) do
      assert(seen[line], id .. " missed " .. line)
      count = count + 1
    end
  end
  assert(count == 6 and v.friendship == (def.townsfolk and 0 or days), id)
  total = total + count
  for _, day in ipairs({days + 1, 4 * days + 1}) do
    local pool = def.townsfolk and def.lines or def.lines[3]
    local expected = pool[v.chats % #pool + 1]
    assert(villagers.talk(v, day) == expected, id)
  end
end
print("PASS first spring lines", total)
