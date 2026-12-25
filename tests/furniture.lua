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
-- every picture named by number, ID or row is on its sheet
local painted = require("data.painted")
local icons = {}
for _, id in ipairs({ "tool_icons", "dad_tools", "craft_icons", "push_tools", "goods_icons", "coop", "bakery_icons", "bag_icons" }) do
  for pose in pairs(painted.sheets["base." .. id].poses) do icons[pose] = true end
end
for n, pose in pairs(painted.toolIcons) do assert(icons[pose], "no icon picture for " .. n) end
for id in pairs(require("data.seedlings").kinds) do
  assert(painted.sheets["base.seedling_pots"].poses[id], "no pot for " .. id)
end
for id, crop in pairs(require("data.crops")) do
  for _, picture in ipairs(crop.flower or {}) do
    assert(painted.sheets[picture[1]].poses[picture[2]], id .. " has no picture " .. picture[2])
  end
end
for id in pairs(painted.sheets["base.produce"].poses) do
  assert(require("data.crops")[id], "picked vegetable with no crop: " .. id)
end
for id, breed in pairs(require("data.breeds").kinds) do assert(breed.row, id .. " needs a row") end
for id, bug in pairs(require("data.insects")) do assert(bug.row, id .. " needs a row") end
-- without the pictures, world_draw's plain boxes are used
assert(furniture.draw("T", 1, 1, 0, 0, "in_cafe") == false)
print("PASS painted furniture: shelves, counters and floors")
