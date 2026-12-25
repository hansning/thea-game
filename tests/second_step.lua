-- The hero's other step (src/second_step.lua). Run: luajit tests/second_step.lua
local second = require("src.second_step")
local painted = require("data.painted")

-- every outfit walks and runs left, right, with a hand to hold a tool in each picture
for id, def in pairs(painted.sheets) do
  if id:match("^base%.look_") then
    local new = second.describe(def)
    assert(new.size[1] == 864 and new.size[2] == 400 and def.size[2] == 200, id)
    for row, side in ipairs({ "front", "back" }) do
      for name, want in pairs({ walk_ = "12,13,14,15", run_ = "3,2,11,10" }) do
        local pose, old = new.poses[name .. side], def.poses[name .. side]
        if old then
          assert(table.concat(pose.frames, ",") == want and pose.fps == old.fps and #old.frames == 2, id)
          for _, col in ipairs(pose.frames) do assert(new.hands[row][col], id) end
        end
      end
    end
  end
end
local quads = second.quads({ { 1 }, { 2 }, { "step front", "step back", "run front", "run back" },
  { 1, 2, 3, 4, 5, 6, 7, 8 } })
assert(quads[1][10] == "step front" and quads[2][10] == "step back" and quads[1][11] == "run front" and quads[2][11] == "run back")
assert(quads[1][12] == 1 and quads[1][15] == 4 and quads[2][12] == 5 and quads[2][15] == 8)

-- a pretend sheet: the step is a red block, the wind-up's legs are blue and stand apart
local function sheet(room)
  local px, w, h = {}, 864, 4 * (100 + room)
  local s = {}
  function s:getPixel(x, y)
    assert(x >= 0 and x < w and y >= 0 and y < h)
    local p = px[y * w + x]
    if p then return p[1], p[2], p[3], p[4] end
    return 0, 0, 0, 0
  end
  function s:setPixel(x, y, r, g, b, a)
    assert(x >= 0 and x < w and y >= (s.any and 0 or 2 * (100 + room)) and y < h)
     px[y * w + x] = { r, g, b, a } end
  function s:paste(from, toX, toY, x0, y0, pw, ph)
    for y = 0, ph - 1 do for x = 0, pw - 1 do self:setPixel(toX + x, toY + y, from:getPixel(x0 + x, y0 + y)) end end
  end
  local function fill(col, row, x0, y0, x1, y1, c)
    for y = y0, y1 do for x = x0, x1 do px[((row - 1) * (100 + room) + room + y) * w + (col - 1) * 96 + x] = c end end
  end
  for row = 1, 2 do
    fill(2, row, 40, 10 - room, 56, 95, { 1, 0, 0, 1 })
    fill(3, row, 40, 10 - room, 56, 95, { 1, 0, 0, 1 })
    fill(1, row, 40, 10 - room, 56, 60, { 1, 0, 0, 1 })    -- standing: a body and two legs
    fill(1, row, 38, 61, 45, 95, { 1, 0, 0, 1 })
    fill(1, row, 51, 61, 58, 95, { 1, 0, 0, 1 })
    fill(8, row, 40, 40, 57, 95, { 0, 0, 1, 1 })
    fill(2, row, 30, 50, 33, 64, { 0, 1, 0, 1 })           -- her hand, below the hips
    fill(4, row, 40, 40, 57, 60, { 0, 0, 1, 1 })
    fill(4, row, 30, 61, 40, 90, { 0, 0, 1, 1 })
    fill(4, row, 57, 61, 67, 95, { 0, 0, 1, 1 })           -- the right foot is lower
  end
  return s
end
for _, room in ipairs({ 0, 16 }) do
  local s = sheet(room)
  second.add(s, "thea", room)
  local function at(row, x, y) return s:getPixel((row - 1) * 96 + x, 2 * (100 + room) + room + y) end
  for row = 1, 2 do
    local r = at(row, 48, 30); assert(r == 1, "the step's body")
    local _, g = at(row, 31, 62); assert(g == 1, "her hand is still there")
    local _, _, b, a = at(row, 48, 80); assert(a == 0, "a gap between the legs")
    -- from the front the right foot is the lower one, from behind the left
    local _, _, _, left = at(row, 38, 94)
    local _, _, _, right = at(row, 58, 94)
    assert((right > 0.5) == (row == 1) and (left > 0.5) == (row == 2), "the leading foot")
  end
end
-- between steps one foot is off the ground, first the right one, then the left, and nothing is left behind
for _, room in ipairs({ 0, 16 }) do
  local s = sheet(room)
  second.add(s, "thea", room)
  second.swing(s, room)
  for view = 0, 1 do
    local function lowestOf(n, x0, x1)
      for y = 99, 60, -1 do
        for x = x0, x1 do
          local _, _, _, a = s:getPixel((view * 4 + n - 1) * 96 + x, 3 * (100 + room) + room + y)
          if a > 0.1 then return y end
        end
      end
    end
    assert(lowestOf(2, 36, 47) == 95 and lowestOf(2, 48, 60) == 87, "the right foot is up")
    assert(lowestOf(4, 36, 47) == 87 and lowestOf(4, 48, 60) == 95, "the left foot is up")
  end
end
-- a crack between cuff and boot is closed with the boot's colour, a real gap isn't
do
  local s = sheet(0)
  s.any = true
  for x = 40, 45 do for y = 80, 82 do s:setPixel(96 + x, y, 0, 0, 0, 0) end end
  for x = 50, 55 do for y = 76, 86 do s:setPixel(96 + x, y, 0, 0, 0, 0) end end
  second.closeAnkles(s, 0)
  local r, _, _, a = s:getPixel(96 + 42, 81); assert(r == 1 and a == 1, "closed")
  _, _, _, a = s:getPixel(96 + 52, 81); assert(a == 0, "left open")
end
print("second step: all good")
