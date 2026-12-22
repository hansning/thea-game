-- Ask Lua itself how many more locals fit at chunk scope. Compiling without
-- running also catches syntax errors without needing LÖVE.
local file = assert(io.open("main.lua","r"))
local source = file:read("*a")
file:close()
local compile = loadstring or load
assert(compile(source, "@main.lua"))
local low, high = 0, 201
while high - low > 1 do
  local n = math.floor((low + high) / 2)
  local extra = string.rep("\nlocal spare", n)
  if compile(source .. extra, "@main.lua") then low = n else high = n end
end
local count = 200 - low
print("main.lua top-level locals", count, "spare", low)
assert(count <= 170, "main.lua needs more room for new features")
