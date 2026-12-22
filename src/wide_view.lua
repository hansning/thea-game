-- src/wide_view.lua: stepping back for a wider view of the farm, town or
-- woods, and coming close again (the "zoom" job: L2; Hans, 2026-12-14).
-- Only the picture changes: walking and the rules stay the same.

local wide = {
  on = false,      -- has the player asked for the wide view?
}

-- How big things are drawn when stepped right back (1 = normal). The ground
-- pictures (world_draw.lua's 7x7 squares) just cover the widest phone at 0.7,
-- so don't go lower without more of them.
local ZOOM = 0.7
local TIME = 0.35    -- seconds to step back
local amount = 0     -- 0 = close, 1 = stepped right back

function wide.toggle() wide.on = not wide.on end

-- closeUp = true: something needs a close look (a roof lifted off)
function wide.update(dt, closeUp)
  local target = wide.on and not closeUp and 1 or 0
  local step = dt / TIME
  amount = math.max(amount - step, math.min(amount + step, target))
end

-- What to multiply the normal size by, with a smooth start and stop
function wide.zoom()
  return 1 + (ZOOM - 1) * amount * amount * (3 - 2 * amount)
end

return wide
