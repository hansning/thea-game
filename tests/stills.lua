-- tests/stills.lua: checks src/stills.lua (still things drawn in groups).
-- Run from the game folder:  luajit tests/stills.lua
-- A pretend love.graphics counts the drawing calls.
package.path = "./?.lua;" .. package.path
local drawn, shift = {}, 0
local function newBatch()
  local b = { n = 0 }
  function b:clear() self.n = 0 end
  function b:getCount() return self.n end
  function b:setColor() end
  function b:add(_, x) self.n = self.n + 1; self[self.n] = x end
  function b:setDrawRange(first, n) self.first, self.count = first, n end
  function b:release() self.gone = true end
  return b
end
local none = function() end
love = { graphics = {
  push = none, pop = none, origin = function() shift = 0 end, setColor = none,
  getColor = function() return 1, 1, 1, 1 end,
  transformPoint = function(x, y) return x + shift, y end,
  newSpriteBatch = newBatch,
  draw = function(what, _, x)
    if type(what) == "table" and what.n then
      for i = what.first, what.first + what.count - 1 do drawn[#drawn + 1] = what[i] end
      drawn.calls = drawn.calls + 1
    else drawn[#drawn + 1] = x; drawn.calls = drawn.calls + 1 end
  end,
} }
local stills = require("src.stills")

local function thing(sheet, x, extra)
  return { still = true, draw = function()
    if extra then extra() end
    stills.sprite(sheet, "quad", x, 0)
  end }
end
local function show(list, near)
  drawn = { calls = 0 }
  stills.draw(list, 1, #list, near or function() return false end, none)
  return table.concat(drawn, ","), drawn.calls
end
local function check(ok, what) if not ok then error("FAILED: " .. what, 2) end end

-- neighbours from one sheet go together, in the same order
local list = { thing("a", 1), thing("a", 2), thing("b", 3), thing("a", 4) }
check(stills.build(list), "built in one go")
local order, calls = show(list)
check(order == "1,2,3,4" and calls == 3, "order kept, 3 calls: " .. order .. " in " .. calls)

-- something that sways is drawn the ordinary way, in its place
list = { thing("a", 1), thing("a", 2, function() if stills.listening then stills.refuse() end end), thing("a", 3) }
stills.build(list)
order, calls = show(list)
check(order == "1,2,3" and calls == 3, "a refused thing keeps its place")

-- a tall thing Thea is behind is drawn on its own (see-through)
list = { thing("a", 1), thing("a", 2, function() if stills.listening then stills.tall(0, 0, 9, 1, 1) end end), thing("a", 3) }
stills.build(list)
order, calls = show(list, function() return true end)
check(order == "1,2,3" and calls == 3, "a see-through thing is on its own")
order, calls = show(list)
check(order == "1,2,3" and calls == 1, "and in the group again when she's gone")

-- a big list is made a few at a time
list = {}
for i = 1, 5 do list[i] = thing("a", i) end
check(not stills.build(list, 2) and not stills.build(list, 2) and stills.build(list, 2), "made in three goes")
check(show(list) == "1,2,3,4,5", "nothing lost between the goes")

-- the area map's way: each thing's drawing function runs once, however often
-- the list is put together again
local runs, batches = 0, {}
list = { thing("a", 1, function() runs = runs + 1 end), thing("a", 2) }
stills.group(list, batches)
stills.group({ list[2] }, batches)
stills.group(list, batches)
order, calls = show(list)
check(order == "1,2" and calls == 1 and runs == 1, "kept things are only worked out once: " .. order .. ", " .. runs)
print("All still-things checks passed.")
