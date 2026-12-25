-- tools/r36/walk.lua: added to a copy of main.lua by walk.sh (never loaded by the
-- game itself). Thea is slid up and down the farm (or the map) at her walking
-- speed while each frame's work is timed. Shapes and pictures aren't really
-- drawn. The game's clock runs 15.7 times slower within a frame, as on the
-- handheld (calibration.txt), so work with a time limit behaves as it does there.
do
  require("data.testing").quickStart = true     -- (straight onto the planted testing farm: the start screen, PR 271)
  local jitOff = os.getenv("NOJIT"); if jitOff then jit.off(); jit.flush() end
  local where = os.getenv("WHERE") or "farm"
  local skip = os.getenv("SKIP") ~= "0"
  local step = tonumber(os.getenv("STEP") or "1.3")
  local rowGap = tonumber(os.getenv("GAP") or "8")
  local g = love.graphics
  local clock, realTime = 0, love.timer.getTime
  local frameAt = realTime(); love.timer.getTime = function() return 1000 + clock + (realTime() - frameAt) * 15.7 end
  local traces, aborts, flushes, mc = 0, 0, 0, 0
  if os.getenv("OPT") then require("jit.opt").start(unpack((function() local t={} for w in os.getenv("OPT"):gmatch("%S+") do t[#t+1]=w end return t end)())) end
  jit.attach(function(what) if what == "stop" then traces = traces + 1 elseif what == "abort" then aborts = aborts + 1 elseif what == "flush" then flushes = flushes + 1 end end, "trace")
  local calls = 0
  if skip then
    for _, name in ipairs({ "draw", "polygon", "rectangle", "ellipse", "circle", "line", "print", "printf", "points", "arc" }) do
      local real = g[name]; g[name] = function() calls = calls + 1 end
    end
  end
  local frame, um, ups = 0, 0
  local origUpdate, origDraw = love.update, love.draw
  local out = io.open(os.getenv("OUT") or "/tmp/walk.csv", "w")
  out:write("frame,x,y,up,draw,calls,dc,cs,kb,traces,aborts,flushes,texmb,lap,busy\n")
  local player, map = require("src.player"), require("src.map")
  local ow = require("src.overworld")
  local t0 = realTime()
  local lap, laps, y0 = 1, tonumber(os.getenv('LAPS') or '1')
  local px, py, dir, x0, x1, y1
  love.window.setVSync(0)
  tot = {}
  if os.getenv('PROF') then
    require('jit.profile').start('fi1', function(th, n, vm) if prof and #prof < 400 then prof[#prof+1] = require('jit.profile').dumpstack(th, 'F;', 40) end end)
  end
  local realQuit = love.event.quit
  love.event.quit = function(...)
    if os.getenv('PROF') then
    require('jit.profile').stop()
    local l = {}; for f, c in pairs(tot) do l[#l+1] = {c, f} end; table.sort(l, function(a,b) return a[1] > b[1] end)
    print('slow frames', slowN, 'samples', nS); for i = 1, math.min(45, #l) do print(l[i][1], l[i][2]) end end
    return realQuit(...) end
  function love.update(dt)
    dt = 1/35; clock = clock + dt; frameAt = realTime()
    frame = frame + 1
    if frame == 3 then
      if state.scene == "title" then state.scene, state.menu = "place", nil end
      if where == "map" then
        state.scene = "overworld"; ow.enter("base.farm")
        local real = ow.update; ow.update = function(dt) local x, y = ow.x, ow.y; real(dt, 0, 0); ow.arrived = nil end
        local W, H = tonumber(os.getenv('WIDE') or 22), tonumber(os.getenv('TALL') or 18)
        local ox, oy = unpack((function() local t = {} for w in (os.getenv("AT") or "0,0"):gmatch("[-%d]+") do t[#t+1] = tonumber(w) end return t end)())
        x0, x1, y1 = ow.x + (ox-W)*24, ow.x + (ox+W)*24, ow.y + (oy+H)*24
        px, py = x0, ow.y + (oy-H)*24
      else
        local r = map.regions[where == "farm" and "farm" or where]
        x0, x1 = 3*24, ((r.cols or map.farmCols) - 3)*24
        px, py, y1 = x0, (r.first + 3)*24, (r.last - 3)*24
      end
      dir, y0 = 1, py
    end
    if frame > 60 then
      if os.getenv('STAND') then px, py = os.getenv('STAND'):match('(%d+),(%d+)'); px, py = px*24, py*24; if frame > 3000 then out:close(); love.event.quit(); return end else px = px + dir*step end
      if px > x1 or px < x0 then dir = -dir; py = py + rowGap*24; px = math.max(x0, math.min(x1, px)) end
      if py > y1 and lap < laps then lap, px, py, dir = lap + 1, x0, y0, 1 end
      if py > y1 or realTime() - t0 > 75 then out:close(); love.event.quit(); return end
    end
    if px then
      require("src.day").hour = 12
      if where == "map" then ow.x, ow.y = px, py else player.x, player.y = px, py end
    end
    local s = realTime(); origUpdate(dt); um = (realTime()-s)*1000
    if state.menu then state.menu = nil end
  end
  function love.draw()
    calls = 0
    prof = {}; local s = realTime(); origDraw(); local d = (realTime()-s)*1000
    if os.getenv('PROF') and frame > 60 and d > tonumber(os.getenv('PROF')) then slowN = (slowN or 0) + 1; for _, st in ipairs(prof) do local seen = {}; for f in st:gmatch('[^;]+') do if not seen[f] then seen[f] = true; tot[f] = (tot[f] or 0) + 1 end end; nS = (nS or 0) + 1 end end
    if frame > tonumber(os.getenv("FROM") or 60) and io.type(out) == 'file' then
      local st = g.getStats()
      out:write(string.format("%d,%d,%d,%.2f,%.2f,%d,%d,%d,%d,%d,%d,%d,%.1f,%d,%s\n", frame, px, py, um, d, calls, st.drawcalls, st.canvasswitches, collectgarbage("count"), traces, aborts, flushes, st.texturememory/1048576, lap, (tostring(where == "map" and ow.busy or require("src.world_draw").busy or "")):gsub(",", ";")))
    end
  end
end
