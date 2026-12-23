-- tests/mirror.lua: changing clothes at home (src/mirror.lua), piece by piece.
-- Run from the repo folder:  luajit tests/mirror.lua
package.path = "./?.lua;" .. package.path
love = { graphics = {}, filesystem = { getInfo = function() end }, math = { random = math.random } }
local wardrobe = require("src.wardrobe")
local mirror = require("src.mirror")
local shown, looked
wardrobe.dress = function(_, worn, look) shown, looked = worn, look end      -- (no pictures here: just note what's in the glass)

local state = { hero = "thea" }
local function press(...)
  for _, job in ipairs({ ... }) do mirror.update(state, { wasPressed = function(j) return j == job end }) end
end

wardrobe.reset()
assert(#mirror.clothes("thea", "top") == 1 and #mirror.clothes("thea", "shoes") == 2, "a new hero's own clothes")
for _, id in ipairs({ "base.jeans", "base.skirt", "base.overalls", "base.tee" }) do wardrobe.owned[id] = true end
assert(#mirror.clothes("thea", "bottom") == 3 and #mirror.clothes("theo", "bottom") == 2, "only what fits")

-- trying on changes the glass, not what's worn
mirror.open(state); press("down")
assert(shown.top == "base.tee" and wardrobe.worn.top == "base.shirt_sky")
press("back")
assert(shown.top == "base.shirt_sky" and not state.menu, "B leaves what was on")

-- a mix: the T-shirt, jeans, no apron
mirror.open(state); press("down", "confirm", "nextPage", "down", "confirm")
assert(state.menu, "A keeps the mirror open")
assert(wardrobe.worn.top == "base.tee" and wardrobe.worn.bottom == "base.jeans" and wardrobe.worn.shoes == "base.boots")
press("prevPage", "prevPage"); assert(mirror.tabs[state.mirror.tab].id == "hair")
-- haircuts: trying one on doesn't keep it, A does, and each hero has their own
press("down"); assert(looked.style == "base.style_low_ponytail" and wardrobe.look.style == "base.style_painted")
press("down", "confirm"); assert(wardrobe.look.style == "base.style_braid")
assert(wardrobe.styleOf(wardrobe.look, "thea").file == "braid" and not wardrobe.styleOf(wardrobe.look, "theo").file)
press("prevPage"); assert(mirror.tabs[state.mirror.tab].id == "extra")
press("confirm"); assert(not wardrobe.worn.extra, "the apron comes off")
press("confirm"); assert(wardrobe.worn.extra == "base.apron", "and goes back on")
-- one-piece clothes take the place of both; a bottom takes them off again
press("prevPage", "prevPage", "prevPage", "confirm")
assert(wardrobe.worn.full == "base.overalls" and not wardrobe.isOn("base.tee") and wardrobe.isOn("base.boots"))
press("prevPage", "confirm")
assert(not wardrobe.worn.full and wardrobe.isOn("base.tee"), "the top she had on comes back")
press("back")

-- every mix of layers for each hero has its pictures, poses and hands
local painted, art = require("data.painted"), require("data.clothes_art")
local function there(path) local f = io.open(path, "rb"); if f then f:close() end; return f ~= nil end
for _, hero in ipairs({ "thea", "theo" }) do
  for _, o in ipairs(wardrobe.clothesFor(hero)) do
    local name = hero .. "_" .. (o.hat or o.pin or (o.piece or o.sheet)[hero])
    assert(o.hat and painted.sheets["base.hats_shop"].poses[o.hat] or o.pin and painted.sheets["base.extras_shop"].poses[o.pin] or art[name], name .. " has no little picture")
    assert(there("assets/sprites/painted/" .. (o.hat and "hats/" or o.pin and "extras/" or o.piece and "clothes/" or "looks/") .. name .. ".png"), name)
    local list, hands = wardrobe.dressedIn(wardrobe.with(wardrobe.start, o.id), hero)
    assert(#list == (o.sheet and 1 or o.slot == "full" and 3 or o.slot == "extra" and 3 or (o.hat or o.pin) and 5 or 4), o.id)
    assert(painted.sheets["base.look_" .. hero .. "_" .. hands], o.id)
  end
end
-- every haircut has its pictures, its colour mask, and its own way under every hat
for _, hero in ipairs({ "thea", "theo" }) do
  for i, s in ipairs(wardrobe.stylesFor(hero)) do
    assert((i == 1) == not s.file)
    if s.file then
      local name = hero .. "_" .. s.file
      assert(there("assets/sprites/painted/hair/" .. name .. ".png") and there("assets/sprites/painted/hair/" .. name .. "_cut.png"), name)
      assert(there("assets/sprites/masks/hair/" .. name .. ".png"), name)
      for _, o in ipairs(wardrobe.clothesFor(hero, "hat")) do
        for _, e in ipairs(o.hat and { ".png", "_cut.png" } or {}) do
          assert(there("assets/sprites/painted/hats/" .. name .. "_" .. o.hat .. e), name .. o.hat)
        end
      end
    end
  end
end
-- clothes that only fit Thea: Leo shows what he arrived in instead
assert(wardrobe.dressedIn({ top = "base.tee", bottom = "base.skirt", shoes = "base.sandals" }, "theo")[2].id == "base.trousers")

-- a hat goes with anything, also clothes worn whole, and comes off again
local hatted = wardrobe.with(wardrobe.with(wardrobe.start, "base.hanfu"), "base.toque")
local list, hands = wardrobe.dressedIn(hatted, "theo")
assert(#list == 2 and list[2].hat == "toque" and hands == "hanfu")
assert(not wardrobe.with(hatted, "base.toque").hat)
assert(#wardrobe.dressedIn({ hat = "base.felt_hat" }, "thea") == 4)

-- glasses, a scarf and the apron all at once, and each comes off on its own
local all = wardrobe.start
for _, id in ipairs({ "base.green_scarf", "base.round_glasses", "base.earmuffs" }) do all = wardrobe.with(all, id) end
local order = {}
for i, o in ipairs((wardrobe.dressedIn(all, "thea"))) do order[i] = o.slot end
assert(table.concat(order, " ") == "shoes bottom top extra neck face hat", table.concat(order, " "))
assert(wardrobe.with(all, "base.bead_necklace").neck == "base.bead_necklace", "a necklace instead of the scarf")
all = wardrobe.with(all, "base.round_glasses")
assert(not all.face and all.extra == "base.apron" and all.neck == "base.green_scarf")
assert(#wardrobe.dressedIn(wardrobe.with(all, "base.hanfu"), "theo") == 3, "with clothes worn whole too")
assert(#wardrobe.clothesFor("theo", "extra") == 4 and #wardrobe.clothesFor("theo", "hat") == 8)
wardrobe.worn = all
for _, id in pairs(all) do wardrobe.owned[id] = true end
wardrobe.loadData(wardrobe.saveData())
assert(wardrobe.worn.neck == "base.green_scarf" and wardrobe.worn.hat == "base.earmuffs" and not wardrobe.worn.face, "saved")

-- saves from before clothes came in pieces
wardrobe.loadData({ worn = "base.pyjamas", owned = { "base.shirt_sky", "base.pyjamas", "base.winter_date", "gone" } })
assert(wardrobe.worn.top == "base.tee" and wardrobe.worn.bottom == "base.pyjama_bottoms" and wardrobe.worn.shoes == "base.slippers")
assert(not wardrobe.worn.extra and wardrobe.owned["base.apron"] and wardrobe.owned["base.wool_coat"])
wardrobe.loadData({ worn = "base.shirt_plum", owned = { "base.shirt_plum" } })
assert(wardrobe.worn.top == "base.shirt_plum" and wardrobe.worn.extra == "base.apron", "just as it looked")
-- and new ones come back as they were
wardrobe.worn = { top = "base.shirt_plum", bottom = "base.trousers", shoes = "base.bare_feet" }
wardrobe.loadData(wardrobe.saveData())
assert(wardrobe.worn.shoes == "base.bare_feet" and not wardrobe.worn.extra and wardrobe.worn.top == "base.shirt_plum")
-- the store: L / R jump from heading to heading
local menus = require("src.menus")
local shop, ctx = { menu = "shop", menuIndex = 3 }, { hero = "thea" }
local function shopPress(job)
  menus.update(shop, { wasPressed = function(j) return j == job end }, ctx)
  return menus.rows(shop, ctx)[shop.menuIndex]
end
assert(shopPress("nextPage").outfit.slot == "top"); assert(shopPress("nextPage").outfit.slot == "bottom")
shopPress("down"); assert(shopPress("prevPage").outfit.slot == "top")
shopPress("prevPage"); assert(shop.menuIndex == 1)
assert(shopPress("prevPage").outfit.id == "base.apron", "and round to the end: the accessories")

print("PASS clothes in pieces and the mirror at home")
