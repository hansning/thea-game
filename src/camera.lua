-- src/camera.lua: keeps Thea in the middle of the screen as she walks,
-- without ever showing past the edge of the map.

local camera = { x = 0, y = 0 }

function camera.follow(targetX, targetY, viewW, viewH, mapW, mapH)
  local x = targetX - viewW / 2
  local y = targetY - 20 - viewH / 2      -- aim at her middle, not her feet
  camera.x = math.floor(math.max(0, math.min(x, mapW - viewW)) + 0.5)
  camera.y = math.floor(math.max(0, math.min(y, mapH - viewH)) + 0.5)
end

return camera
