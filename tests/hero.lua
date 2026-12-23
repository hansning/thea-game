-- The hero page: looks, names and saving them. Run: luajit tests/hero.lua
local input = require("src.input")
local applied = {}
-- (no pictures here: remember which sheets would be recoloured)
local sprites = require("src.sprites")
sprites.recolourPainted = function(id, fn) applied[id] = fn and "new" or "painted" end
sprites.heroMask = function() return nil end
local page = require("src.hero_page")
local wardrobe = require("src.wardrobe")
local looks, heroes = require("data.looks"), require("data.heroes")

local state, picked, left
local function press(...)
  for _, key in ipairs({ ... }) do
    input.keypressed(key)
    page.update(state, input, function(c) picked = c end, function() left = true end)
    input.endFrame()
  end
end
local function open(now) state, picked, left = {}, nil, nil; page.open(state, now) end

-- one press of A: Thea exactly as painted
open(); press("z")
assert(picked.hero == "thea" and picked.name == nil and picked.shirt == "base.shirt_sky")
assert(picked.look.skin == looks.skin[1].id and picked.look.hair == looks.hair[1].id)
assert(applied[heroes.thea.walk] == "painted")

-- Leo, second skin, last hair, second shirt
open(); press("down", "right", "down", "right", "down", "left", "down", "right", "down", "down", "z")
assert(picked.hero == "theo" and picked.name == nil)
assert(picked.look.skin == looks.skin[2].id and picked.look.hair == looks.hair[#looks.hair].id)
assert(picked.shirt == "base.shirt_sage")

-- type "Ab", and go to Done
open(); press("up", "z", "z", "right", "z")
assert(state.heroPage.name == "Ab", state.heroPage.name)
press("x"); assert(state.heroPage.name == "A")
press("up", "right", "right", "z")             -- wraps to the bottom row; Done is on the right
assert(not state.heroPage.typing, "Done closes the keys")
press("z"); assert(picked.name == "A")
-- rubbing out everything gives the default name back; B then leaves
open({ hero = "theo", name = "Bo" }); press("up", "z", "x", "x", "x", "down", "z")
assert(picked.hero == "theo" and picked.name == nil)
open(); press("x"); assert(left and not picked and not state.heroPage)
-- never longer than the limit
open(); press("up", "z"); for _ = 1, 15 do press("z") end
assert(#state.heroPage.name == 10)

assert(page.cleanName("  Mei-Lin ") == "Mei-Lin" and page.cleanName("{they}") == "they")
assert(page.cleanName("' -") == nil and page.cleanName(7) == nil and page.cleanName(nil) == nil)

-- saving: looks and shirt come back; older or strange saves get the painted look
wardrobe.reset("base.shirt_plum"); wardrobe.setLook({ skin = looks.skin[5].id, hair = "gone" })
local kept = wardrobe.saveData()
wardrobe.reset(); wardrobe.loadData(kept)
assert(wardrobe.worn == "base.shirt_plum" and wardrobe.owned["base.shirt_sky"])
assert(wardrobe.look.skin == looks.skin[5].id and wardrobe.look.hair == looks.hair[1].id)
-- buying a shirt doesn't touch skin or hair
assert(wardrobe.choose("base.shirt_rust", { money = 500 }, "thea") == "bought")
assert(wardrobe.look.skin == looks.skin[5].id)
wardrobe.loadData({ worn = "base.shirt_sky", owned = { "base.shirt_sky" } })
assert(wardrobe.look.skin == looks.skin[1].id)
wardrobe.loadData(nil)
assert(wardrobe.look.hair == looks.hair[1].id)
-- outfits with their own pictures (the qipao): Thea's only, and never a starting shirt
local coat = "base.qipao"
sprites.hasPainted = function() return true end
local function has(list) for _, o in ipairs(list) do if o.id == coat then return true end end end
assert(has(wardrobe.outfitsFor("thea")) and not has(wardrobe.outfitsFor("theo")) and not has(wardrobe.outfitsFor("thea", true)))
assert(wardrobe.choose(coat, { money = 10 }, "thea") == nil and wardrobe.worn ~= coat)
assert(wardrobe.choose(coat, { money = 500 }, "thea") == "bought")
assert(wardrobe.sheet("thea") == "base.look_thea_qipao" and wardrobe.sheet("theo") == nil)
wardrobe.loadData(wardrobe.saveData()); assert(wardrobe.worn == coat, "the coat is saved")
wardrobe.choose("base.shirt_sky", { money = 0 }, "thea"); assert(wardrobe.sheet("thea") == nil)
-- Change hero keeps the coat on, and changing to Leo puts a shirt on
open({ hero = "thea", shirt = coat }); press("z"); assert(picked.shirt == coat)
open({ hero = "thea", shirt = coat }); press("down", "right", "up", "z"); assert(picked.hero == "theo" and picked.shirt == "base.shirt_sky")
-- every walking picture has a hand to hold with, and every tool can be carried
for _, id in ipairs({ heroes.thea.walk, heroes.theo.walk, "base.look_thea_raincoat" }) do
  local def = require("data.painted").sheets[id]
  for name, pose in pairs(def.poses) do
    for _, col in ipairs(pose.frames) do assert(def.hands[pose.row][col], id .. " " .. name) end
  end
end
for _, tool in ipairs(require("data.tools")) do assert(require("data.held_tools")[tool.action].carry, tool.id) end
-- every job finds its pose, tool picture and hands in every outfit
local painted = require("data.painted")
for _, o in ipairs(wardrobe.outfits) do
  for _, id in pairs(o.sheet or {}) do
    local def = assert(painted.sheets[id], id)
    local file = assert(io.open("assets/sprites/painted/" .. def.file, "rb"), id .. " has no picture"); file:close()
    assert(def.lazy and painted.sheets["base.look_shop"].poses[id:gsub("^base%.look_", "")], id .. " has no shop picture")
    for name, pose in pairs(def.poses) do
      for _, col in ipairs(pose.frames) do assert(def.hands[pose.row][col], id .. " " .. name) end
    end
    for job, held in pairs(require("data.held_tools")) do
      for _, side in ipairs({ "front", "back" }) do
        assert(def.poses[held.pose .. "_" .. side] or def.poses["work_" .. side], job)
        for _, icon in ipairs(held.stages and { held.icon, held.stages[1], held.stages[2] } or { held.icon }) do
          assert(painted.sheets[held.sheet].poses[held.sides and icon .. "_" .. side or icon], job)
        end
      end
    end
  end
end
print("PASS hero page, names and saved looks")
