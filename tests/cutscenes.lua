-- tests/cutscenes.lua: every scene in data/cutscenes.lua can be played
-- (run: luajit tests/cutscenes.lua from the project folder)
package.path = "./?.lua;" .. package.path
local scenes = require("data.cutscenes")

local KINDS = {}
for kind in ([[black card look fadeIn fadeOut pan follow place walk face say wait animal run gone
  picture pictureOff tell chapter music]]):gmatch("%S+") do KINDS[kind] = true end

for name, steps in pairs(scenes) do
  local showing = false                       -- a painting is up
  local dark = false                          -- and the screen is black
  for i, step in ipairs(steps) do
    local where = name .. " step " .. i .. " (" .. tostring(step[1]) .. ")"
    assert(KINDS[step[1]], where .. ": no such step")
    if step[1] == "black" or step[1] == "fadeOut" then dark = true end
    if step[1] == "fadeIn" then dark = false end
    if step[1] == "picture" then
      assert(dark, where .. ": change paintings while it's dark, so loading one never shows")
      local f = assert(io.open("assets/scenes/" .. step[2] .. ".jpg", "rb"), where .. ": no such painting")
      assert(f:seek("end") < 400 * 1024, where .. ": keep a painting under 400 KB")
      f:close()
      showing = true
    elseif step[1] == "music" then
      assert(io.open("assets/sounds/" .. step[2] .. ".ogg", "rb"), where .. ": no such music"):close()
    elseif step[1] == "pictureOff" then showing = false
    elseif step[1] == "tell" then
      assert(showing, where .. ": the storyteller speaks over a painting")
      assert(#step[2] <= 90, where .. ": too long to read in one go")
    elseif step[1] == "chapter" then
      assert(not showing and steps[i + 1][1] == "black", where .. ": a chapter starts clean, on a dark screen")
    end
  end
  assert(not showing, name .. ": a painting is left up")
end
print("cutscenes: all good")
