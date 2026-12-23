-- tests/shore_painting.lua: each painted shore still fits its place's map.
-- Run: luajit tests/shore_painting.lua
package.path = "./?.lua;" .. package.path
local places = require("data.places").places
local function check(ok, what) if not ok then print("FAIL " .. what); os.exit(1) end end
local seen = 0
for id, place in pairs(places) do
  if place.shorePainting then
    seen = seen + 1
    local sum = 0
    for _, row in ipairs(place.ground) do
      for i = 1, #row do sum = (sum * 31 + row:byte(i)) % 1000003 end
    end
    local names = { place.shorePainting }
    if place.shoreWinter then names[2] = place.shorePainting .. "_winter" end
    for _, name in ipairs(names) do
      local data = require("data.shore_" .. name)
      check(data.letters == sum, id .. "'s map changed: run python3 tools/paint_shore.py for " .. name)
      check(#data.foam > 0, name .. " has no foam")
      for _, p in ipairs(data.pieces) do
        local f = io.open("assets/sprites/painted/" .. p.file, "rb")
        check(f, p.file .. " is missing"); f:close()
      end
    end
  end
end
check(seen > 0, "no painted shores found")
print("PASS painted shores")
