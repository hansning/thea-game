-- tests/fish_shadows.lua: the fish under the farm's lake (src/fish_shadows.lua).
-- Run from the repo folder with: luajit tests/fish_shadows.lua
package.path = "./?.lua;" .. package.path
local fish, map, data = require("src.fish_shadows"), require("src.map"), require("data.fish")
local function check(ok, msg) print((ok and "PASS " or "FAIL ") .. msg) if not ok then os.exit(1) end end
local top = map.regions.farm.first - 1
local far = { x = 0, y = 0 }
local wet = true
for _ = 1, 600 do
  fish.update(0.1, "farm", far)
  for _, f in ipairs(fish.list) do
    if map.letter(math.floor(f.x / 24) + 1, math.floor(f.y / 24) + 1) ~= "~" then wet = false end
  end
end
check(wet, "they stay in the water all the way round")
-- from the dock's first plank most can be seen, and they aren't frightened off
local plank = { x = 26.5 * 24, y = (top + 86.5) * 24 }
local calm = 0
for _ = 1, 100 do fish.update(0.1, "farm", plank) end
for i = 1, 5 do if fish.list[i].show == 1 then calm = calm + 1 end end
check(calm >= 4, "from the dock she can watch them")
local f = fish.list[1]
local close = { x = f.x - 10, y = f.y }
fish.update(0.1, "farm", close)
check(f.gone ~= nil, "one darts off when she's right beside it")
for _ = 1, 10 do fish.update(0.1, "farm", close) end
check(f.show == 0, "and is gone")
for _ = 1, 100 do fish.update(0.1, "farm", far) end
check(f.show == 1 and not f.gone, "then it drifts back")
