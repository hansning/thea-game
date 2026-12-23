-- Runs one file from tests/ and quits. tools/run_tests.sh calls this once per test.
function love.load(args)
  local file = args[1]
  _G.arg = { [0] = file }
  _G.love = nil                    -- the tests expect plain Lua and fake the few parts they need
  local ok, err = xpcall(function() dofile(file) end, debug.traceback)
  if not ok then print("ERROR " .. tostring(err)) end
  io.stdout:flush()
  os.exit(ok and 0 or 1)
end
