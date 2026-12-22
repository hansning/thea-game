-- Run with luajit tests/companion_trial.lua from the repo root.
local input = require("src.input")
local pause = require("src.pause")
local trial = require("src.companion_trial")
local function play(press, a, b, left, right, down)
  local state = { menu = "trial", trial = trial.new() }
  local function tick(button, count)
    if button then press(button) end
    for _ = 1, count or 1 do
      pause.update(state, input, {}, 0.05)
      input.endFrame()
    end
  end
  local s = state.trial
  tick(a); tick(a); tick(a)
  assert(s.outcome == "Befriended")
  tick(a); tick(down)
  assert(s.outcome == "Scared off")
  tick(a); tick(left); tick(a)
  assert(s.phase == "fight" and not s.outcome)
  tick(left); tick(nil, 35)
  assert(not s.fox and s.wild == 6)
  tick(left); tick(right); tick(nil, 55)
  assert(s.hearts == 3 and not s.guard)
  for i = 1, 60 do if s.strike <= 0.35 then break end tick() end
  tick(b); tick(nil, 10)
  assert(s.hearts == 3)
  tick(nil, 120)
  assert(s.phase == "tired" and s.wild == 1)
  tick(a)
  assert(s.outcome == "Caught")
  tick(a); tick(left); tick(nil, 150); tick(right)
  assert(s.outcome == "Knocked out")
  tick(a); tick(left); tick(left); tick(nil, 170)
  assert(s.phase == "recalled" and s.hearts == 3 and not s.outcome)
  tick(left)
  while s.strike >= 0.85 do tick() end
  tick(b, 20)
  assert(s.hearts == 3 and s.message == "Clean dodge!")
  tick(left)
  assert(s.phase == "recalled")
  tick(b)
  assert(not state.trial and state.menu == "pause")

end
play(input.keypressed, "z", "x", "left", "right", "down")
play(input.gamepadpressed, "a", "b", "dpleft", "dpright", "dpdown")
print("Companion trial passed on keyboard and gamepad mappings")
