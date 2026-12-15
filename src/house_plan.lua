-- src/house_plan.lua: turns a building plan made of parts (data/farmhouse.lua)
-- into the room layouts the rest of the game already understands: rows of
-- letters, one per tile, like the hand-drawn layouts in src/map.lua.
--
-- How a floor is built:
--   1. every tile starts as wall (W);
--   2. each room's tiles become its floor (H boards, j lino), so walls are
--      left only between rooms and round the outside;
--   3. doorways are gaps in those walls (boards);
--   4. the front door (E), the stairs (< up, > down) and the furniture go in.
-- No drawing here, and nothing from LÖVE: src/map.lua uses it while loading.

local plan = {}

-- One floor of a plan as a list of strings (rows of letters)
function plan.rows(floor)
  local grid = {}
  for y = 1, floor.h do
    grid[y] = {}
    for x = 1, floor.w do grid[y][x] = "W" end
  end
  local function set(x, y, ch)
    assert(grid[y] and grid[y][x], "house plan: " .. x .. ", " .. y .. " is outside the floor")
    grid[y][x] = ch
  end
  for _, room in ipairs(floor.rooms) do
    for y = room.y, room.y + room.h - 1 do
      for x = room.x, room.x + room.w - 1 do set(x, y, room.floor or "H") end
    end
  end
  for _, d in ipairs(floor.doorways or {}) do set(d[1], d[2], "H") end
  if floor.exit then set(floor.exit[1], floor.exit[2], "E") end
  if floor.stairs then set(floor.stairs[1], floor.stairs[2], "<") end
  if floor.flight then set(floor.flight[1], floor.flight[2], "`") end
  if floor.down then set(floor.down[1], floor.down[2], ">") end
  -- furniture, in a fixed order so the result never changes between runs
  local letters = {}
  for ch in pairs(floor.things or {}) do letters[#letters + 1] = ch end
  table.sort(letters)
  for _, ch in ipairs(letters) do
    for _, p in ipairs(floor.things[ch]) do set(p[1], p[2], ch) end
  end
  local rows = {}
  for y = 1, floor.h do rows[y] = table.concat(grid[y]) end
  return rows
end

return plan
