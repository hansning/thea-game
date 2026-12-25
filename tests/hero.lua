-- The hero page: looks, names and saving them. Run: luajit tests/hero.lua
local input = require("src.input")
local worn
-- (no pictures here: remember which pieces would be laid over each other)
local sprites = require("src.sprites")
sprites.wear = function(look, layers) worn = layers; worn.look = look end
local page = require("src.hero_page")
local wardrobe = require("src.wardrobe")
-- the page shows its own two big pictures (src/tryon.lua), and never makes all the game's
require("src.tryon").show = function(...) worn = wardrobe.layers(...) end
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
assert(picked.hero == "thea" and picked.name == nil and picked.shirt == "base.hoodie")
assert(picked.look.skin == looks.skin[1].id and picked.look.hair == looks.hair[1].id)
assert(#worn == 3 and worn[2].file == "clothes/thea_bottom_jeans.png" and worn[3].file == "clothes/thea_top_hoodie.png")

-- Leo, second skin, last hair, second top
open(); press("down", "right", "down", "right", "down", "left", "down", "left", "down", "right", "down", "down", "z")
assert(picked.hero == "theo" and picked.name == nil)
assert(picked.look.skin == looks.skin[2].id and picked.look.hair == looks.hair[#looks.hair].id)
assert(picked.shirt == "base.jacket" and picked.look.style == "base.style_curls")
-- the haircut lies over the clothes, after the old hair is taken away; a hat fits it
assert(#worn == 5 and worn[4].cut and worn[5].file == "hair/theo_curls.png")
wardrobe.dress("theo", wardrobe.with(wardrobe.start, "base.toque"), picked.look)
assert(#worn == 8 and worn[7].file == "hats/theo_curls_toque_cut.png" and worn[8].tall)
wardrobe.dress("thea", wardrobe.with(wardrobe.start, "base.hmong"), { style = "base.style_bob" })
assert(#worn == 1, "a painted headdress keeps the painted hair")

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
wardrobe.reset(); wardrobe.owned["base.shirt_plum"], wardrobe.worn.top = true, "base.shirt_plum"; wardrobe.setLook({ skin = looks.skin[5].id, hair = "gone" })
local kept = wardrobe.saveData()
wardrobe.reset(); wardrobe.loadData(kept)
assert(wardrobe.worn.top == "base.shirt_plum" and wardrobe.owned["base.shirt_sky"])
assert(wardrobe.look.skin == looks.skin[5].id and wardrobe.look.hair == looks.hair[1].id)
-- buying a shirt doesn't touch skin or hair
assert(wardrobe.choose("base.shirt_rust", { money = 500 }, "thea") == "bought")
assert(wardrobe.look.skin == looks.skin[5].id)
wardrobe.loadData({ worn = "base.shirt_sky", owned = { "base.shirt_sky" } })
assert(wardrobe.look.skin == looks.skin[1].id)
wardrobe.loadData(nil)
assert(wardrobe.look.hair == looks.hair[1].id)
-- clothes worn whole (the qipao): Thea's only, and never a starting shirt
local coat = "base.qipao"
local function has(list) for _, o in ipairs(list) do if o.id == coat then return true end end end
assert(has(wardrobe.clothesFor("thea")) and not has(wardrobe.clothesFor("theo")) and not has(wardrobe.cityTops()))
assert(wardrobe.choose(coat, { money = 10 }, "thea") == nil and not wardrobe.isOn(coat))
assert(wardrobe.choose(coat, { money = 500 }, "thea") == "bought")
assert(#worn == 1 and worn.look == "base.look_thea_qipao" and worn[1].file == "looks/thea_qipao.png")
wardrobe.loadData(wardrobe.saveData()); assert(wardrobe.isOn(coat), "the qipao is saved")
wardrobe.choose("base.shirt_sky", { money = 0 }, "thea"); assert(#worn == 4 and not wardrobe.isOn(coat))
-- Change hero keeps the top on, and a top that doesn't fit becomes a shirt
open({ hero = "theo", shirt = "base.summer_shirt" }); press("z"); assert(picked.shirt == "base.summer_shirt")
open({ hero = "theo", shirt = "base.summer_shirt" }); press("down", "right", "up", "z"); assert(picked.hero == "thea" and picked.shirt == "base.shirt_sky")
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
  for hero in pairs(o.sheet or o.hands and o.piece or {}) do
    local id = "base.look_" .. hero .. "_" .. (o.hands or o.sheet[hero])
    local def = assert(painted.sheets[id], id)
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
