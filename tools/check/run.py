"""Runs one Lua file with the LuaJIT that comes inside LÖVE, without starting LÖVE.

Starting LÖVE itself makes an icon jump in the Dock for every check. This only borrows its Lua.
Used by tools/run_tests.sh:  python3 tools/check/run.py <love.app> tests/market.lua
"""
import ctypes
import os
import sys

app, script = sys.argv[1], sys.argv[2]
lua = ctypes.CDLL(os.path.join(app, "Contents/Frameworks/Lua.framework/Versions/A/Lua"))
lua.luaL_newstate.restype = ctypes.c_void_p
lua.lua_tolstring.restype = ctypes.c_char_p
lua.lua_tolstring.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_void_p]
lua.luaL_openlibs.argtypes = [ctypes.c_void_p]
lua.luaL_loadstring.argtypes = [ctypes.c_void_p, ctypes.c_char_p]
lua.lua_pcall.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_int, ctypes.c_int]

state = lua.luaL_newstate()
lua.luaL_openlibs(state)
code = """
arg = { [0] = "%s" }
local ok, err = xpcall(function() dofile(arg[0]) end, debug.traceback)
if not ok then print("ERROR " .. tostring(err)) end
io.stdout:flush()
os.exit(ok and 0 or 1)
""" % script
lua.luaL_loadstring(state, code.encode()) or lua.lua_pcall(state, 0, 0, 0)
print("ERROR", (lua.lua_tolstring(state, -1, None) or b"Lua stopped early").decode())
sys.exit(1)
