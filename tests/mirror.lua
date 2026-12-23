-- tests/mirror.lua: changing clothes at home (src/mirror.lua).
-- Run from the repo folder:  luajit tests/mirror.lua
package.path = "./?.lua;" .. package.path
love = { graphics = {}, filesystem = { getInfo = function() end }, math = { random = math.random } }
local wardrobe = require("src.wardrobe")
local mirror = require("src.mirror")
local dressed
wardrobe.dress = function(_, id) dressed = id end      -- (no pictures here: just note what was put on)

local function press(state, job)
  mirror.update(state, { wasPressed = function(j) return j == job end })
end

local state = { hero = "thea" }
wardrobe.reset()
assert(#mirror.clothes("thea") == 1, "a new hero owns one shirt")
wardrobe.owned["base.overalls"], wardrobe.owned["base.qipao"] = true, true
assert(#mirror.clothes("thea") == 3 and #mirror.clothes("theo") == 2, "only owned clothes that fit")

mirror.open(state)
press(state, "down")
assert(dressed == "base.overalls" and wardrobe.worn == "base.shirt_sky", "the glass only tries it on")
press(state, "back")
assert(dressed == "base.shirt_sky" and not state.menu, "B leaves them in what they wore")

mirror.open(state); press(state, "up"); press(state, "confirm")
assert(wardrobe.worn == "base.qipao" and dressed == "base.qipao" and not state.menu, "A keeps it on")
mirror.open(state)
assert(mirror.clothes("thea")[state.mirror.row].id == "base.qipao", "opens on what's worn")
print("PASS the mirror at home")
