-- tests/wide_view.lua: the wider view (L2). Run: luajit tests/wide_view.lua
package.path = "./?.lua;" .. package.path
love = { keyboard = { isDown = function() return false end }, joystick = { getJoysticks = function() return {} end } }
local input, wide = require("src.input"), require("src.wide_view")

-- a slow squeeze of L2 is one press, until it's let go
local presses = 0
for _, v in ipairs({ 0.2, 0.6, 0.9, 1, 0.45, 0.8, 0.1, 0.7 }) do
  input.gamepadaxis("triggerleft", v)
  if input.wasPressed("zoom") then presses = presses + 1 end
  input.endFrame()
end
assert(presses == 2, "two squeezes, got " .. presses)
input.gamepadaxis("leftx", 1)                 -- the walking stick isn't a button
assert(not input.wasPressed("zoom"))

local function run(seconds, closeUp) for _ = 1, seconds * 60 do wide.update(1 / 60, closeUp) end end
assert(wide.zoom() == 1)
wide.toggle(); wide.update(1 / 60)
assert(wide.zoom() < 1 and wide.zoom() > 0.9, "it eases, it doesn't jump")
run(1); assert(math.abs(wide.zoom() - 0.7) < 1e-9)
run(1, true); assert(wide.zoom() == 1, "close up under a lifted roof")
run(1); assert(wide.zoom() < 0.71, "and back out afterwards")
wide.toggle(); run(1); assert(wide.zoom() == 1)
print("PASS wider view and L2")
