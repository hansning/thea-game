-- tests/furniture.lua: every painted shelf and counter a room asks for exists,
-- and the town's floors run under their furniture. Run: luajit tests/furniture.lua
package.path = "./?.lua;" .. package.path
local art = require("data.furniture_art")
local interiors = require("data.interiors")
local furniture = require("src.furniture")

for _, room in ipairs(interiors.rooms) do
  for _, kind in ipairs(room.shelves or {}) do
    assert(art.furniture["shelf_" .. kind], room.region .. " asks for shelves of " .. kind)
  end
  assert(not room.counter or art.furniture[room.counter], room.region .. " asks for " .. tostring(room.counter))
end
for _, sheet in pairs(art) do
  for name, p in pairs(sheet) do assert(p.row and p.frames[1] and p.sides > 0, name) end
end
assert(furniture.floorUnder("T", "in_cafe") == "H", "planks under a café table")
assert(furniture.floorUnder(":", "in_town_greenhouse") == "s", "stone under the greenhouse beds")
assert(furniture.floorUnder("T", "house") == nil, "the farmhouse keeps its own floors")
assert(furniture.floorUnder("H", "in_cafe") == nil, "a floor is left as it is")
-- without the pictures, world_draw's plain boxes are used
assert(furniture.draw("T", 1, 1, 0, 0, "in_cafe") == false)
print("PASS painted furniture: shelves, counters and floors")
