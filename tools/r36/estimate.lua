-- tools/r36/estimate.lua: appended to a copy of main.lua by estimate.sh (never
-- loaded by the game itself). It puts Thea in one scene (R36_SCENE = farm,
-- map, town or house), lets the game run, and prints how long the game's own work
-- (update + draw, in Lua) takes per frame. Drawing calls are skipped, because
-- this cloud machine has no graphics chip and would paint the pixels with
-- its main processor, which the handheld doesn't do.
do
  local scene = os.getenv("R36_SCENE") or "farm"
  local g = love.graphics
  local calls = 0          -- drawing calls made (each costs the handheld some work too)
  local frame, total = 0, 0
  local WARM, COUNT = 120, 300
  for _, name in ipairs({ "draw", "polygon", "rectangle", "ellipse", "circle", "line", "print", "printf", "points", "arc" }) do
    local real = g[name]
    g[name] = function(a, ...)
      if frame > WARM then calls = calls + 1 end
      -- canvases still draw (cheap), everything else is skipped
      if name == "draw" and type(a) == "userdata" and a.typeOf and a:typeOf("Canvas") then return real(a, ...) end
    end
  end
  local origUpdate, origDraw = love.update, love.draw
  function love.update(dt)
    frame = frame + 1
    if frame == 3 then
      -- (past the title screen, which came after this tool: straight into the farm)
      if state.scene == "title" then state.scene, state.menu = "place", nil end
      require("src.day").hour = 12
      -- R36_PERF = a speed-test mode number (data/perf.lua), to see what one costs
      if os.getenv("R36_PERF") then require("data.perf").apply(tonumber(os.getenv("R36_PERF"))) end
      local player = require("src.player")
      local map = require("src.map")
      if scene == "map" then
        state.scene = "overworld"; require("src.overworld").enter("base.farm")
      elseif scene == "town" then
        player.x, player.y = map.villageEntryX + 24 * 12, map.villageEntryY
      elseif scene == "house" then
        -- inside the farmhouse, roof lifted off (src/liftoff.lua)
        player.x, player.y = map.entryX, map.entryY
      elseif scene == "store" then
        -- inside the general store, roof lifted off (data/interiors.lua)
        for _, d in ipairs(map.doors) do
          if d.region == (os.getenv("R36_ROOM") or "in_general_store") then player.x, player.y = d.inX, d.inY end
        end
      end
    end
    local s = love.timer.getTime()
    origUpdate(dt)
    if frame > WARM then total = total + love.timer.getTime() - s end
  end
  function love.draw()
    local s = love.timer.getTime()
    origDraw()
    if frame > WARM then total = total + love.timer.getTime() - s end
    if frame == WARM + COUNT then
      print(string.format("R36 %s %.3f %.1f", scene, total / COUNT * 1000, calls / COUNT))
      love.event.quit()
    end
  end
end
